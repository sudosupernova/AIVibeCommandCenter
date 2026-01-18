import Foundation
import AppKit

// MARK: - Terminal Session

struct TerminalSession: Identifiable, Hashable {
    let id: UUID
    var projectId: UUID?
    var agentType: AgentType?
    var command: String
    var title: String
    var status: TerminalSessionStatus
    var windowId: Int?
    var processId: Int32?
    var startedAt: Date
    var endedAt: Date?
    var outputBuffer: [String]
    var lastOutputAt: Date?

    init(
        id: UUID = UUID(),
        projectId: UUID? = nil,
        agentType: AgentType? = nil,
        command: String,
        title: String? = nil,
        status: TerminalSessionStatus = .starting,
        windowId: Int? = nil,
        processId: Int32? = nil
    ) {
        self.id = id
        self.projectId = projectId
        self.agentType = agentType
        self.command = command
        self.title = title ?? "Terminal"
        self.status = status
        self.windowId = windowId
        self.processId = processId
        self.startedAt = Date()
        self.outputBuffer = []
    }

    mutating func appendOutput(_ line: String) {
        outputBuffer.append(line)
        lastOutputAt = Date()
        // Keep buffer limited
        if outputBuffer.count > 1000 {
            outputBuffer.removeFirst(outputBuffer.count - 1000)
        }
    }

    var recentOutput: String {
        outputBuffer.suffix(50).joined(separator: "\n")
    }

    var isActive: Bool {
        status == .running || status == .starting
    }

    static func == (lhs: TerminalSession, rhs: TerminalSession) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}

enum TerminalSessionStatus: String, Codable {
    case starting = "starting"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
    case terminated = "terminated"

    var displayName: String {
        rawValue.capitalized
    }

    var icon: String {
        switch self {
        case .starting: return "hourglass"
        case .running: return "play.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        case .terminated: return "stop.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .starting: return "orange"
        case .running: return "green"
        case .completed: return "blue"
        case .failed: return "red"
        case .terminated: return "gray"
        }
    }
}

// MARK: - Terminal Manager

@MainActor
class TerminalManager: ObservableObject {
    static let shared = TerminalManager()

    @Published var sessions: [TerminalSession] = []
    @Published var activeSessionId: UUID?
    @Published var isGhosttyInstalled: Bool = false

    private let maxConcurrentSessions = 20
    private var sessionTimers: [UUID: Timer] = [:]

    private init() {
        checkGhosttyInstallation()
    }

    // MARK: - Ghostty Detection

    func checkGhosttyInstallation() {
        let workspace = NSWorkspace.shared
        let bundleId = "com.mitchellh.ghostty"
        if let url = workspace.urlForApplication(withBundleIdentifier: bundleId) {
            isGhosttyInstalled = true
            print("Ghostty found at: \(url.path)")
        } else {
            isGhosttyInstalled = false
            print("Ghostty not found")
        }
    }

    // MARK: - Session Management

    func createSession(
        command: String,
        title: String? = nil,
        projectId: UUID? = nil,
        agentType: AgentType? = nil
    ) async throws -> TerminalSession {
        guard sessions.count < maxConcurrentSessions else {
            throw TerminalManagerError.tooManySessions
        }

        let session = TerminalSession(
            projectId: projectId,
            agentType: agentType,
            command: command,
            title: title ?? generateTitle(for: agentType)
        )

        sessions.append(session)

        // Launch in Ghostty
        try await launchInGhostty(session: session)

        return session
    }

    func terminateSession(_ sessionId: UUID) async {
        guard let index = sessions.firstIndex(where: { $0.id == sessionId }) else { return }

        var session = sessions[index]

        // Send Ctrl+C to terminate
        if let windowId = session.windowId {
            await sendKeystroke(windowId: windowId, key: "c", modifiers: ["control"])
        }

        session.status = .terminated
        session.endedAt = Date()
        sessions[index] = session

        // Clear timer
        sessionTimers[sessionId]?.invalidate()
        sessionTimers.removeValue(forKey: sessionId)
    }

    func terminateAllSessions() async {
        for session in sessions where session.isActive {
            await terminateSession(session.id)
        }
    }

    func getSession(_ id: UUID) -> TerminalSession? {
        sessions.first { $0.id == id }
    }

    func sessionsForProject(_ projectId: UUID) -> [TerminalSession] {
        sessions.filter { $0.projectId == projectId }
    }

    func activeSessions() -> [TerminalSession] {
        sessions.filter { $0.isActive }
    }

    // MARK: - Ghostty Integration

    private func launchInGhostty(session: TerminalSession) async throws {
        guard isGhosttyInstalled else {
            throw TerminalManagerError.ghosttyNotInstalled
        }

        let escapedCommand = session.command
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")

        // AppleScript to launch Ghostty with command
        let script = """
        tell application "Ghostty"
            activate
            delay 0.3
            tell application "System Events"
                tell process "Ghostty"
                    keystroke "n" using command down
                    delay 0.3
                    keystroke "\(escapedCommand)"
                    keystroke return
                end tell
            end tell
        end tell
        """

        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
            if let error = error {
                throw TerminalManagerError.scriptError(error.description)
            }
        }

        // Update session status
        if let index = sessions.firstIndex(where: { $0.id == session.id }) {
            sessions[index].status = .running
        }
    }

    private func sendKeystroke(windowId: Int, key: String, modifiers: [String] = []) async {
        var modifierStr = ""
        if modifiers.contains("command") { modifierStr += " using command down" }
        if modifiers.contains("control") { modifierStr += " using control down" }
        if modifiers.contains("shift") { modifierStr += " using shift down" }

        let script = """
        tell application "System Events"
            tell process "Ghostty"
                keystroke "\(key)"\(modifierStr)
            end tell
        end tell
        """

        var error: NSDictionary?
        if let appleScript = NSAppleScript(source: script) {
            appleScript.executeAndReturnError(&error)
        }
    }

    // MARK: - Helpers

    private func generateTitle(for agentType: AgentType?) -> String {
        if let agentType = agentType {
            return "\(agentType.displayName) - \(Date().formatted(date: .omitted, time: .shortened))"
        }
        return "Terminal - \(Date().formatted(date: .omitted, time: .shortened))"
    }

    // MARK: - Session Statistics

    var activeSessionCount: Int {
        sessions.filter { $0.isActive }.count
    }

    var completedSessionCount: Int {
        sessions.filter { $0.status == .completed }.count
    }

    var failedSessionCount: Int {
        sessions.filter { $0.status == .failed }.count
    }

    func cleanupOldSessions(olderThan hours: Int = 24) {
        let cutoff = Date().addingTimeInterval(-Double(hours * 3600))
        sessions.removeAll { session in
            !session.isActive && (session.endedAt ?? session.startedAt) < cutoff
        }
    }
}

// MARK: - Errors

enum TerminalManagerError: Error, LocalizedError {
    case ghosttyNotInstalled
    case tooManySessions
    case sessionNotFound
    case scriptError(String)
    case launchFailed(String)

    var errorDescription: String? {
        switch self {
        case .ghosttyNotInstalled:
            return "Ghostty terminal is not installed"
        case .tooManySessions:
            return "Maximum number of terminal sessions reached"
        case .sessionNotFound:
            return "Terminal session not found"
        case .scriptError(let msg):
            return "AppleScript error: \(msg)"
        case .launchFailed(let msg):
            return "Failed to launch terminal: \(msg)"
        }
    }
}

// MARK: - Terminal Command Builder

struct TerminalCommandBuilder {
    var workingDirectory: String?
    var environment: [String: String] = [:]
    var command: String

    init(command: String) {
        self.command = command
    }

    func withDirectory(_ dir: String) -> TerminalCommandBuilder {
        var builder = self
        builder.workingDirectory = dir
        return builder
    }

    func withEnvironment(_ key: String, _ value: String) -> TerminalCommandBuilder {
        var builder = self
        builder.environment[key] = value
        return builder
    }

    func build() -> String {
        var parts: [String] = []

        // Add environment variables
        for (key, value) in environment {
            parts.append("export \(key)=\"\(value)\"")
        }

        // Add cd if working directory specified
        if let dir = workingDirectory {
            parts.append("cd \"\(dir)\"")
        }

        // Add the main command
        parts.append(command)

        return parts.joined(separator: " && ")
    }
}

// MARK: - Claude Command Builder

struct ClaudeCommandBuilder {
    var prompt: String
    var dangerouslySkipPermissions: Bool = true
    var resume: Bool = false
    var continueSession: Bool = false
    var model: String?
    var maxIterations: Int?
    var workingDirectory: String?

    init(prompt: String) {
        self.prompt = prompt
    }

    func withDangerousMode(_ enabled: Bool) -> ClaudeCommandBuilder {
        var builder = self
        builder.dangerouslySkipPermissions = enabled
        return builder
    }

    func withResume(_ enabled: Bool) -> ClaudeCommandBuilder {
        var builder = self
        builder.resume = enabled
        return builder
    }

    func withModel(_ model: String) -> ClaudeCommandBuilder {
        var builder = self
        builder.model = model
        return builder
    }

    func withMaxIterations(_ count: Int) -> ClaudeCommandBuilder {
        var builder = self
        builder.maxIterations = count
        return builder
    }

    func withWorkingDirectory(_ dir: String) -> ClaudeCommandBuilder {
        var builder = self
        builder.workingDirectory = dir
        return builder
    }

    func build() -> String {
        var parts: [String] = []

        if let dir = workingDirectory {
            parts.append("cd \"\(dir)\"")
        }

        var claudeCmd = "claude"

        if dangerouslySkipPermissions {
            claudeCmd += " --dangerously-skip-permissions"
        }

        if resume {
            claudeCmd += " --resume"
        } else if continueSession {
            claudeCmd += " --continue"
        }

        if let model = model {
            claudeCmd += " --model \(model)"
        }

        // Add the prompt
        let escapedPrompt = prompt
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        claudeCmd += " \"\(escapedPrompt)\""

        parts.append(claudeCmd)

        return parts.joined(separator: " && ")
    }
}
