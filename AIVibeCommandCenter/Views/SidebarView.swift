import SwiftUI

// MARK: - Navigation Item

enum NavigationItem: String, CaseIterable, Identifiable {
    case dashboard = "Dashboard"
    case projects = "Projects"
    case agents = "Agents"
    case organization = "Organization"
    case notes = "Notes"
    case commands = "Commands"
    case homebrew = "Homebrew"
    case browser = "Browser"
    case settings = "Settings"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .dashboard: return "square.grid.2x2.fill"
        case .projects: return "folder.fill"
        case .agents: return "person.3.fill"
        case .organization: return "building.2.fill"
        case .notes: return "note.text"
        case .commands: return "terminal.fill"
        case .homebrew: return "shippingbox.fill"
        case .browser: return "globe.badge.chevron.backward"
        case .settings: return "gearshape.fill"
        }
    }

    var color: Color {
        switch self {
        case .dashboard: return .blue
        case .projects: return .purple
        case .agents: return .orange
        case .organization: return .cyan
        case .notes: return .green
        case .commands: return .indigo
        case .homebrew: return .brown
        case .browser: return .teal
        case .settings: return .gray
        }
    }
}

// MARK: - Sidebar View

struct SidebarView: View {
    @Binding var selectedItem: NavigationItem
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    var body: some View {
        VStack(spacing: 0) {
            // Header
            sidebarHeader

            Divider()

            // Navigation Items
            ScrollView {
                VStack(spacing: 4) {
                    // Main Navigation
                    ForEach([NavigationItem.dashboard, .projects, .agents, .organization, .notes]) { item in
                        NavigationItemRow(
                            item: item,
                            isSelected: selectedItem == item,
                            badge: badgeCount(for: item)
                        ) {
                            selectedItem = item
                        }
                    }

                    Divider()
                        .padding(.vertical, 8)

                    // Tools Section
                    sectionHeader("Tools")

                    ForEach([NavigationItem.commands, .homebrew, .browser]) { item in
                        NavigationItemRow(
                            item: item,
                            isSelected: selectedItem == item
                        ) {
                            selectedItem = item
                        }
                    }

                    Divider()
                        .padding(.vertical, 8)

                    // Quick Stats
                    quickStats
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            }

            Spacer()

            Divider()

            // Footer
            sidebarFooter
        }
        .frame(minWidth: 200, idealWidth: 220, maxWidth: 260)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Header

    private var sidebarHeader: some View {
        HStack {
            Image(systemName: "building.2.fill")
                .font(.title2)
                .foregroundColor(.blue)

            VStack(alignment: .leading, spacing: 2) {
                Text("AI Factory")
                    .font(.headline)
                    .fontWeight(.semibold)

                Text("Software Factory")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()
        }
        .padding()
    }

    // MARK: - Section Header

    private func sectionHeader(_ title: String) -> some View {
        HStack {
            Text(title.uppercased())
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
            Spacer()
        }
        .padding(.horizontal, 8)
        .padding(.top, 4)
    }

    // MARK: - Quick Stats

    private var quickStats: some View {
        VStack(spacing: 8) {
            sectionHeader("Status")

            HStack {
                StatBadge(
                    icon: "play.circle.fill",
                    value: "\(orchestrator.activeProjectCount)",
                    label: "Active",
                    color: .green
                )

                StatBadge(
                    icon: "clock.fill",
                    value: "\(orchestrator.queuedProjectCount)",
                    label: "Queued",
                    color: .orange
                )
            }

            HStack {
                StatBadge(
                    icon: "person.fill",
                    value: "\(orchestrator.runningAgentCount)",
                    label: "Agents",
                    color: .blue
                )

                StatBadge(
                    icon: "checkmark.circle.fill",
                    value: "\(orchestrator.completedProjectCount)",
                    label: "Done",
                    color: .gray
                )
            }
        }
    }

    // MARK: - Footer

    private var sidebarFooter: some View {
        HStack {
            NavigationItemRow(
                item: .settings,
                isSelected: selectedItem == .settings
            ) {
                selectedItem = .settings
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Badge Count

    private func badgeCount(for item: NavigationItem) -> Int? {
        switch item {
        case .projects:
            let active = orchestrator.activeProjectCount
            return active > 0 ? active : nil
        case .agents:
            let running = orchestrator.runningAgentCount
            return running > 0 ? running : nil
        default:
            return nil
        }
    }
}

// MARK: - Navigation Item Row

struct NavigationItemRow: View {
    let item: NavigationItem
    var isSelected: Bool = false
    var badge: Int? = nil
    let action: () -> Void

    @State private var isHovered: Bool = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: item.icon)
                    .font(.system(size: 16))
                    .foregroundColor(isSelected ? .white : item.color)
                    .frame(width: 24)

                Text(item.rawValue)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                    .foregroundColor(isSelected ? .white : .primary)

                Spacer()

                if let badge = badge {
                    Text("\(badge)")
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundColor(isSelected ? item.color : .white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(isSelected ? Color.white : item.color)
                        )
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(backgroundColor)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private var backgroundColor: Color {
        if isSelected {
            return item.color
        } else if isHovered {
            return Color(NSColor.controlBackgroundColor).opacity(0.8)
        } else {
            return Color.clear
        }
    }
}

// MARK: - Stat Badge

struct StatBadge: View {
    let icon: String
    let value: String
    let label: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundColor(color)

            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 14, weight: .semibold, design: .rounded))

                Text(label)
                    .font(.system(size: 9))
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}

