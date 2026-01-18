import SwiftUI

enum AppTab: String, CaseIterable {
    case commands = "Commands"
    case homebrew = "Homebrew"

    var icon: String {
        switch self {
        case .commands:
            return "terminal.fill"
        case .homebrew:
            return "mug.fill"
        }
    }
}

struct ContentView: View {
    @State private var selectedTab: AppTab = .commands

    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
                .padding()
                .background(Color(nsColor: .windowBackgroundColor))

            Divider()

            // Tab Content
            tabContentView
        }
        .frame(minWidth: 600, minHeight: 500)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Header View
    private var headerView: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Image(systemName: "cpu.fill")
                        .font(.title2)
                        .foregroundColor(.accentColor)

                    Text("AI Vibe Command Center")
                        .font(.title2)
                        .fontWeight(.bold)
                }

                Text("Launch AI coding workflows with a single click")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Tab Picker
            Picker("Tab", selection: $selectedTab) {
                ForEach(AppTab.allCases, id: \.self) { tab in
                    Label(tab.rawValue, systemImage: tab.icon)
                        .tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 220)
        }
    }

    // MARK: - Tab Content
    @ViewBuilder
    private var tabContentView: some View {
        switch selectedTab {
        case .commands:
            CommandsView()
        case .homebrew:
            HomebrewPackagesView()
        }
    }
}
