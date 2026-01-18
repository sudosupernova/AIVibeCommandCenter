import Foundation
import AppKit

enum TerminalLaunchError: Error, LocalizedError {
    case ghosttyNotFound
    case launchFailed(String)
    case scriptError(String)

    var errorDescription: String? {
        switch self {
        case .ghosttyNotFound:
            return "Ghostty terminal not found. Please install Ghostty."
        case .launchFailed(let message):
            return "Failed to launch terminal: \(message)"
        case .scriptError(let message):
            return "AppleScript error: \(message)"
        }
    }
}

class TerminalLauncher: ObservableObject {
    @Published var lastLaunchedCommand: String?
    @Published var lastLaunchTime: Date?
    @Published var isLaunching: Bool = false
    @Published var lastError: String?

    private let ghosttyBundleID = "com.mitchellh.ghostty"

    // MARK: - Public Methods

    func launchInGhostty(command: String) async throws {
        await MainActor.run {
            isLaunching = true
            lastError = nil
        }

        defer {
            Task { @MainActor in
                isLaunching = false
            }
        }

        // Try different launch strategies
        do {
            try await launchViaAppleScript(command: command)
            await MainActor.run {
                lastLaunchedCommand = command
                lastLaunchTime = Date()
            }
        } catch {
            await MainActor.run {
                lastError = error.localizedDescription
            }
            throw error
        }
    }

    // MARK: - Launch Strategies

    private func launchViaAppleScript(command: String) async throws {
        let script: String

        if command.isEmpty {
            // Just open Ghostty
            script = """
            tell application "Ghostty"
                activate
            end tell
            """
        } else {
            // Open Ghostty and run command
            // Ghostty supports opening with a command via the CLI or we can use
            // a workaround by creating a new window and typing the command
            script = """
            tell application "Ghostty"
                activate
            end tell

            delay 0.5

            tell application "System Events"
                tell process "Ghostty"
                    keystroke "n" using command down
                    delay 0.3
                    keystroke "\(escapeForAppleScript(command))"
                    keystroke return
                end tell
            end tell
            """
        }

        try await runAppleScript(script)
    }

    private func runAppleScript(_ script: String) async throws {
        return try await withCheckedThrowingContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                var error: NSDictionary?
                if let scriptObject = NSAppleScript(source: script) {
                    scriptObject.executeAndReturnError(&error)
                    if let error = error {
                        let message = error[NSAppleScript.errorMessage] as? String ?? "Unknown error"
                        continuation.resume(throwing: TerminalLaunchError.scriptError(message))
                    } else {
                        continuation.resume(returning: ())
                    }
                } else {
                    continuation.resume(throwing: TerminalLaunchError.scriptError("Failed to create AppleScript"))
                }
            }
        }
    }

    private func escapeForAppleScript(_ string: String) -> String {
        return string
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
    }

    // MARK: - Utility

    func isGhosttyInstalled() -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: ghosttyBundleID) != nil
    }
}
