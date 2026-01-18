import SwiftUI

struct CommandsView: View {
    @StateObject private var terminalLauncher = TerminalLauncher()
    @State private var commands = Command.defaultCommands
    @State private var launchingCommandID: UUID?

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Command Grid
                commandGrid
                    .padding(.top, 24)

                Spacer(minLength: 20)

                // Status Panel
                StatusView(
                    lastCommand: terminalLauncher.lastLaunchedCommand,
                    lastLaunchTime: terminalLauncher.lastLaunchTime,
                    isLaunching: terminalLauncher.isLaunching,
                    error: terminalLauncher.lastError,
                    isGhosttyInstalled: terminalLauncher.isGhosttyInstalled()
                )
                .frame(maxWidth: 500)
                .padding(.horizontal)
            }
            .padding(.bottom, 24)
        }
    }

    // MARK: - Command Grid
    private var commandGrid: some View {
        LazyVGrid(
            columns: [
                GridItem(.adaptive(minimum: 180, maximum: 220), spacing: 20)
            ],
            spacing: 20
        ) {
            ForEach(commands) { command in
                CommandButton(
                    command: command,
                    isLaunching: launchingCommandID == command.id
                ) {
                    launchCommand(command)
                }
            }
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Actions
    private func launchCommand(_ command: Command) {
        guard !terminalLauncher.isLaunching else { return }

        launchingCommandID = command.id

        Task {
            do {
                try await terminalLauncher.launchInGhostty(command: command.command)
            } catch {
                print("Launch error: \(error)")
            }
            launchingCommandID = nil
        }
    }
}
