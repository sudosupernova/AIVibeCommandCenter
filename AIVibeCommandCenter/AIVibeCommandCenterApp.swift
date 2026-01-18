import SwiftUI

@main
struct AIVibeCommandCenterApp: App {
    @StateObject private var orchestrator = AgentOrchestrator.shared
    @StateObject private var database = DatabaseService.shared

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(orchestrator)
        }
        .windowStyle(.automatic)
        .defaultSize(width: 1200, height: 800)
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Project") {
                    // Will be handled by the view
                }
                .keyboardShortcut("n", modifiers: [.command])
            }

            CommandGroup(after: .appInfo) {
                Divider()
                Button("Check for Updates...") {
                    // Future: Update checking
                }
            }
        }
    }
}
