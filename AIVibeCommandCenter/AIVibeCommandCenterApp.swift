import SwiftUI

@main
struct AIVibeCommandCenterApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.automatic)
        .defaultSize(width: 700, height: 600)
        .commands {
            CommandGroup(replacing: .newItem) { }
        }
    }
}
