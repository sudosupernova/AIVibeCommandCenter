import Foundation

struct Command: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let icon: String          // SF Symbol name
    let description: String
    let command: String       // Shell command to execute

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }

    static func == (lhs: Command, rhs: Command) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Default Commands
extension Command {
    static let defaultCommands: [Command] = [
        Command(
            name: "Claude Dangerous Mode",
            icon: "bolt.fill",
            description: "Launch Claude with --dangerously-skip-permissions flag",
            command: "claude --dangerously-skip-permissions"
        ),
        Command(
            name: "Claude Chat",
            icon: "message.fill",
            description: "Launch Claude in standard chat mode",
            command: "claude"
        ),
        Command(
            name: "Claude Resume",
            icon: "arrow.clockwise",
            description: "Resume the last Claude session",
            command: "claude --resume"
        ),
        Command(
            name: "Custom Command",
            icon: "terminal.fill",
            description: "Open a new Ghostty terminal",
            command: ""
        )
    ]
}
