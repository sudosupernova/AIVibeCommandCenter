import Foundation
import AppKit

// MARK: - Browser Command

enum BrowserCommand: String, CaseIterable {
    case open = "open"
    case click = "click"
    case type = "type"
    case snapshot = "snapshot"
    case screenshot = "screenshot"
    case pdf = "pdf"
    case back = "back"
    case forward = "forward"
    case reload = "reload"
    case scroll = "scroll"
    case fill = "fill"
    case select = "select"
    case check = "check"
    case uncheck = "uncheck"
    case hover = "hover"
    case close = "close"

    var displayName: String {
        switch self {
        case .open: return "Open URL"
        case .click: return "Click Element"
        case .type: return "Type Text"
        case .snapshot: return "Accessibility Snapshot"
        case .screenshot: return "Take Screenshot"
        case .pdf: return "Export PDF"
        case .back: return "Go Back"
        case .forward: return "Go Forward"
        case .reload: return "Reload Page"
        case .scroll: return "Scroll"
        case .fill: return "Fill Input"
        case .select: return "Select Option"
        case .check: return "Check Box"
        case .uncheck: return "Uncheck Box"
        case .hover: return "Hover Element"
        case .close: return "Close Tab"
        }
    }

    var icon: String {
        switch self {
        case .open: return "globe"
        case .click: return "cursorarrow.click"
        case .type: return "keyboard"
        case .snapshot: return "list.bullet.rectangle"
        case .screenshot: return "camera.viewfinder"
        case .pdf: return "doc.richtext"
        case .back: return "chevron.backward"
        case .forward: return "chevron.forward"
        case .reload: return "arrow.clockwise"
        case .scroll: return "scroll"
        case .fill: return "rectangle.and.pencil.and.ellipsis"
        case .select: return "checklist"
        case .check: return "checkmark.square"
        case .uncheck: return "square"
        case .hover: return "hand.point.up"
        case .close: return "xmark"
        }
    }

    var description: String {
        switch self {
        case .open: return "Navigate to a URL"
        case .click: return "Click on an element by selector"
        case .type: return "Type text (with keyboard events)"
        case .snapshot: return "Get accessibility tree for AI"
        case .screenshot: return "Capture page screenshot"
        case .pdf: return "Export page as PDF"
        case .back: return "Navigate back in history"
        case .forward: return "Navigate forward in history"
        case .reload: return "Reload current page"
        case .scroll: return "Scroll page or element"
        case .fill: return "Fill an input field"
        case .select: return "Select dropdown option"
        case .check: return "Check a checkbox"
        case .uncheck: return "Uncheck a checkbox"
        case .hover: return "Hover over element"
        case .close: return "Close current tab"
        }
    }
}

// MARK: - Browser Task

struct BrowserTask: Identifiable, Codable {
    let id: UUID
    var name: String
    var steps: [BrowserStep]
    var createdAt: Date
    var lastRunAt: Date?
    var status: BrowserTaskStatus

    init(
        id: UUID = UUID(),
        name: String,
        steps: [BrowserStep] = [],
        createdAt: Date = Date(),
        lastRunAt: Date? = nil,
        status: BrowserTaskStatus = .idle
    ) {
        self.id = id
        self.name = name
        self.steps = steps
        self.createdAt = createdAt
        self.lastRunAt = lastRunAt
        self.status = status
    }
}

enum BrowserTaskStatus: String, Codable {
    case idle = "idle"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
}

struct BrowserStep: Identifiable, Codable {
    let id: UUID
    var command: String
    var arguments: [String]
    var description: String
    var status: BrowserStepStatus

    init(
        id: UUID = UUID(),
        command: String,
        arguments: [String] = [],
        description: String = "",
        status: BrowserStepStatus = .pending
    ) {
        self.id = id
        self.command = command
        self.arguments = arguments
        self.description = description
        self.status = status
    }
}

enum BrowserStepStatus: String, Codable {
    case pending = "pending"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
}

// MARK: - Browser Error

enum BrowserError: Error, LocalizedError {
    case notInstalled
    case commandFailed(String)
    case sessionError(String)
    case timeout

    var errorDescription: String? {
        switch self {
        case .notInstalled:
            return "agent-browser is not installed. Run: npm install -g @anthropic/agent-browser"
        case .commandFailed(let message):
            return "Browser command failed: \(message)"
        case .sessionError(let message):
            return "Session error: \(message)"
        case .timeout:
            return "Browser operation timed out"
        }
    }
}

// MARK: - Browser Service

@MainActor
class BrowserService: ObservableObject {
    static let shared = BrowserService()

    @Published var isInstalled: Bool = false
    @Published var isRunning: Bool = false
    @Published var currentSession: String = "default"
    @Published var lastOutput: String = ""
    @Published var lastError: String?
    @Published var lastScreenshot: NSImage?
    @Published var accessibilitySnapshot: String = ""
    @Published var tasks: [BrowserTask] = []
    @Published var commandHistory: [CommandHistoryItem] = []

    private var agentBrowserPath: String?

    struct CommandHistoryItem: Identifiable {
        let id = UUID()
        let command: String
        let timestamp: Date
        let success: Bool
        let output: String
    }

    private init() {
        Task {
            await checkInstallation()
        }
    }

    // MARK: - Installation Check

    func checkInstallation() async {
        // Check for agent-browser in common locations
        let paths = [
            "/usr/local/bin/agent-browser",
            "/opt/homebrew/bin/agent-browser",
            "\(NSHomeDirectory())/.npm-global/bin/agent-browser",
            "\(NSHomeDirectory())/node_modules/.bin/agent-browser"
        ]

        for path in paths {
            if FileManager.default.fileExists(atPath: path) {
                agentBrowserPath = path
                isInstalled = true
                return
            }
        }

        // Try to find via `which`
        do {
            let output = try await runCommand("which", arguments: ["agent-browser"])
            if !output.isEmpty {
                agentBrowserPath = output.trimmingCharacters(in: .whitespacesAndNewlines)
                isInstalled = true
                return
            }
        } catch {
            // Not found
        }

        isInstalled = false
    }

    // MARK: - Browser Commands

    func open(url: String) async throws -> String {
        try await execute(command: .open, arguments: [url])
    }

    func click(selector: String) async throws -> String {
        try await execute(command: .click, arguments: [selector])
    }

    func type(text: String) async throws -> String {
        try await execute(command: .type, arguments: [text])
    }

    func fill(selector: String, value: String) async throws -> String {
        try await execute(command: .fill, arguments: [selector, value])
    }

    func snapshot(interactive: Bool = false) async throws -> String {
        var args: [String] = []
        if interactive {
            args.append("--interactive")
        }
        let result = try await execute(command: .snapshot, arguments: args)
        accessibilitySnapshot = result
        return result
    }

    func screenshot(path: String? = nil, fullPage: Bool = false) async throws -> String {
        var args: [String] = []
        if let path = path {
            args.append(path)
        }
        if fullPage {
            args.append("--full-page")
        }
        return try await execute(command: .screenshot, arguments: args)
    }

    func back() async throws -> String {
        try await execute(command: .back, arguments: [])
    }

    func forward() async throws -> String {
        try await execute(command: .forward, arguments: [])
    }

    func reload() async throws -> String {
        try await execute(command: .reload, arguments: [])
    }

    func scroll(direction: String = "down", amount: Int = 500) async throws -> String {
        try await execute(command: .scroll, arguments: [direction, String(amount)])
    }

    func close() async throws -> String {
        try await execute(command: .close, arguments: [])
    }

    // MARK: - Command Execution

    func execute(command: BrowserCommand, arguments: [String]) async throws -> String {
        guard isInstalled, let path = agentBrowserPath else {
            throw BrowserError.notInstalled
        }

        isRunning = true
        lastError = nil

        defer {
            isRunning = false
        }

        var allArgs = [command.rawValue] + arguments
        allArgs.append("--session")
        allArgs.append(currentSession)

        do {
            let output = try await runCommand(path, arguments: allArgs)
            lastOutput = output

            let historyItem = CommandHistoryItem(
                command: "\(command.rawValue) \(arguments.joined(separator: " "))",
                timestamp: Date(),
                success: true,
                output: output
            )
            commandHistory.insert(historyItem, at: 0)
            if commandHistory.count > 50 {
                commandHistory.removeLast()
            }

            return output
        } catch {
            let errorMessage = error.localizedDescription
            lastError = errorMessage

            let historyItem = CommandHistoryItem(
                command: "\(command.rawValue) \(arguments.joined(separator: " "))",
                timestamp: Date(),
                success: false,
                output: errorMessage
            )
            commandHistory.insert(historyItem, at: 0)

            throw BrowserError.commandFailed(errorMessage)
        }
    }

    func executeRaw(command: String) async throws -> String {
        guard isInstalled, let path = agentBrowserPath else {
            throw BrowserError.notInstalled
        }

        isRunning = true
        lastError = nil

        defer {
            isRunning = false
        }

        let components = command.components(separatedBy: " ")
        var args = Array(components)
        args.append("--session")
        args.append(currentSession)

        do {
            let output = try await runCommand(path, arguments: args)
            lastOutput = output

            let historyItem = CommandHistoryItem(
                command: command,
                timestamp: Date(),
                success: true,
                output: output
            )
            commandHistory.insert(historyItem, at: 0)

            return output
        } catch {
            let errorMessage = error.localizedDescription
            lastError = errorMessage
            throw BrowserError.commandFailed(errorMessage)
        }
    }

    // MARK: - Task Management

    func createTask(name: String, steps: [BrowserStep]) -> BrowserTask {
        let task = BrowserTask(name: name, steps: steps)
        tasks.append(task)
        return task
    }

    func runTask(_ taskId: UUID) async throws {
        guard let index = tasks.firstIndex(where: { $0.id == taskId }) else { return }

        tasks[index].status = .running
        tasks[index].lastRunAt = Date()

        for stepIndex in tasks[index].steps.indices {
            tasks[index].steps[stepIndex].status = .running

            do {
                let step = tasks[index].steps[stepIndex]
                _ = try await executeRaw(command: "\(step.command) \(step.arguments.joined(separator: " "))")
                tasks[index].steps[stepIndex].status = .completed
            } catch {
                tasks[index].steps[stepIndex].status = .failed
                tasks[index].status = .failed
                throw error
            }
        }

        tasks[index].status = .completed
    }

    // MARK: - Helper

    private func runCommand(_ command: String, arguments: [String]) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                let pipe = Pipe()

                process.executableURL = URL(fileURLWithPath: command)
                process.arguments = arguments
                process.standardOutput = pipe
                process.standardError = pipe

                do {
                    try process.run()
                    process.waitUntilExit()

                    let data = pipe.fileHandleForReading.readDataToEndOfFile()
                    let output = String(data: data, encoding: .utf8) ?? ""

                    if process.terminationStatus == 0 {
                        continuation.resume(returning: output)
                    } else {
                        continuation.resume(throwing: BrowserError.commandFailed(output))
                    }
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }
}

// MARK: - Quick Actions

extension BrowserService {
    static let quickActions: [(name: String, icon: String, commands: [String])] = [
        ("Google Search", "magnifyingglass", ["open https://google.com", "fill [name=q] {query}", "click [name=btnK]"]),
        ("Take Full Screenshot", "camera.viewfinder", ["screenshot --full-page"]),
        ("Get Page Structure", "list.bullet.rectangle", ["snapshot --interactive"]),
        ("Login Flow", "person.badge.key", ["open {url}", "fill #email {email}", "fill #password {password}", "click [type=submit]"]),
        ("Scrape Table Data", "tablecells", ["snapshot", "click table", "screenshot"])
    ]
}
