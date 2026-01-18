import SwiftUI

// MARK: - Activity Log View

struct ActivityLogView: View {
    @ObservedObject var database = DatabaseService.shared
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    @State private var searchText = ""
    @State private var selectedAgentType: AgentType?
    @State private var selectedProject: Project?
    @State private var dateRange: DateRange = .all
    @State private var sortOrder: SortOrder = .newest

    enum DateRange: String, CaseIterable {
        case all = "All Time"
        case today = "Today"
        case week = "This Week"
        case month = "This Month"

        var startDate: Date? {
            let calendar = Calendar.current
            switch self {
            case .all: return nil
            case .today: return calendar.startOfDay(for: Date())
            case .week: return calendar.date(byAdding: .day, value: -7, to: Date())
            case .month: return calendar.date(byAdding: .month, value: -1, to: Date())
            }
        }
    }

    enum SortOrder: String, CaseIterable {
        case newest = "Newest First"
        case oldest = "Oldest First"
    }

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbar

            Divider()

            // Content
            HSplitView {
                // Activity List
                activityList
                    .frame(minWidth: 400)

                // Detail Panel
                if let activity = selectedActivity {
                    ActivityDetailPanel(activity: activity)
                        .frame(minWidth: 300, maxWidth: 400)
                } else {
                    noSelectionView
                        .frame(minWidth: 300, maxWidth: 400)
                }
            }
        }
    }

    @State private var selectedActivity: AgentActivity?

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 16) {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search activities...", text: $searchText)
                    .textFieldStyle(.plain)

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .frame(maxWidth: 300)

            Spacer()

            // Filters
            Picker("Agent", selection: $selectedAgentType) {
                Text("All Agents").tag(nil as AgentType?)
                Divider()
                ForEach(AgentType.allCases, id: \.self) { type in
                    Label(type.displayName, systemImage: type.icon)
                        .tag(type as AgentType?)
                }
            }
            .frame(width: 150)

            Picker("Project", selection: $selectedProject) {
                Text("All Projects").tag(nil as Project?)
                Divider()
                ForEach(orchestrator.projects) { project in
                    Text(project.name).tag(project as Project?)
                }
            }
            .frame(width: 150)

            Picker("Date", selection: $dateRange) {
                ForEach(DateRange.allCases, id: \.self) { range in
                    Text(range.rawValue).tag(range)
                }
            }
            .frame(width: 120)

            Picker("Sort", selection: $sortOrder) {
                ForEach(SortOrder.allCases, id: \.self) { order in
                    Text(order.rawValue).tag(order)
                }
            }
            .frame(width: 130)

            // Actions
            Button(action: exportActivities) {
                Image(systemName: "square.and.arrow.up")
            }
            .help("Export Activities")

            Button(action: refreshActivities) {
                Image(systemName: "arrow.clockwise")
            }
            .help("Refresh")
        }
        .padding()
    }

    // MARK: - Activity List

    private var activityList: some View {
        List(selection: $selectedActivity) {
            ForEach(groupedActivities, id: \.0) { item in
                activitySection(date: item.0, activities: item.1)
            }
        }
        .listStyle(.inset)
    }

    @ViewBuilder
    private func activitySection(date: Date, activities: [AgentActivity]) -> some View {
        Section(header: Text(formatSectionDate(date))) {
            ForEach(activities) { activity in
                LogActivityRow(activity: activity, isSelected: selectedActivity?.id == activity.id)
                    .tag(activity)
            }
        }
    }

    // MARK: - No Selection View

    private var noSelectionView: some View {
        VStack(spacing: 12) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text("Select an Activity")
                .font(.headline)

            Text("Choose an activity from the list to view details")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(NSColor.controlBackgroundColor))
    }

    // MARK: - Data

    private var filteredActivities: [AgentActivity] {
        var activities = database.recentActivities

        // Filter by search text
        if !searchText.isEmpty {
            activities = activities.filter {
                $0.action.localizedCaseInsensitiveContains(searchText) ||
                ($0.details?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        // Filter by agent type
        if let agentType = selectedAgentType {
            activities = activities.filter { $0.agentType == agentType }
        }

        // Filter by project
        if let project = selectedProject {
            activities = activities.filter { $0.projectId == project.id }
        }

        // Filter by date range
        if let startDate = dateRange.startDate {
            activities = activities.filter { $0.timestamp >= startDate }
        }

        // Sort
        switch sortOrder {
        case .newest:
            activities.sort { $0.timestamp > $1.timestamp }
        case .oldest:
            activities.sort { $0.timestamp < $1.timestamp }
        }

        return activities
    }

    private var groupedActivities: [(Date, [AgentActivity])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: filteredActivities) { activity in
            calendar.startOfDay(for: activity.timestamp)
        }

        return grouped.sorted { $0.key > $1.key }
    }

    private func formatSectionDate(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInYesterday(date) {
            return "Yesterday"
        } else {
            return date.formatted(date: .abbreviated, time: .omitted)
        }
    }

    // MARK: - Actions

    private func exportActivities() {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "activities-\(Date().formatted(date: .numeric, time: .omitted)).json"

        panel.begin { response in
            if response == .OK, let url = panel.url {
                do {
                    let data = try JSONEncoder().encode(filteredActivities)
                    try data.write(to: url)
                } catch {
                    print("Export failed: \(error)")
                }
            }
        }
    }

    private func refreshActivities() {
        database.loadRecentActivities()
    }
}

// MARK: - Log Activity Row

struct LogActivityRow: View {
    let activity: AgentActivity
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            // Agent Icon
            ZStack {
                Circle()
                    .fill(agentColor.opacity(0.2))
                    .frame(width: 32, height: 32)

                Image(systemName: activity.agentType.icon)
                    .font(.system(size: 14))
                    .foregroundColor(agentColor)
            }

            // Content
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(activity.action)
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Spacer()

                    Text(activity.timestamp.formatted(date: .omitted, time: .shortened))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                if let details = activity.details {
                    Text(details)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(2)
                }

                HStack(spacing: 8) {
                    Label(activity.agentType.shortName, systemImage: activity.agentType.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)

                    Text("•")
                        .foregroundColor(.secondary)

                    Label("Project", systemImage: "folder")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    private var agentColor: Color {
        switch activity.agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

// MARK: - Activity Detail Panel

struct ActivityDetailPanel: View {
    let activity: AgentActivity
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: activity.agentType.icon)
                            .font(.title2)
                            .foregroundColor(agentColor)

                        Text(activity.agentType.displayName)
                            .font(.headline)
                    }

                    Text(activity.action)
                        .font(.title3)
                        .fontWeight(.semibold)
                }

                Divider()

                // Details
                VStack(alignment: .leading, spacing: 12) {
                    DetailRow(label: "Timestamp", value: activity.timestamp.formatted(date: .abbreviated, time: .standard))

                    DetailRow(label: "Agent Type", value: activity.agentType.displayName)

                    if let project = orchestrator.projects.first(where: { $0.id == activity.projectId }) {
                        DetailRow(label: "Project", value: project.name)
                    }

                    if let details = activity.details {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Details")
                                .font(.caption)
                                .foregroundColor(.secondary)

                            Text(details)
                                .font(.system(size: 12, design: .monospaced))
                                .textSelection(.enabled)
                                .padding(8)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 6)
                                        .fill(Color(NSColor.textBackgroundColor))
                                )
                        }
                    }
                }

                Divider()

                // Actions
                HStack {
                    Button(action: copyToClipboard) {
                        Label("Copy", systemImage: "doc.on.doc")
                    }
                    .buttonStyle(.bordered)

                    Spacer()
                }

                Spacer()
            }
            .padding()
        }
        .background(Color(NSColor.controlBackgroundColor))
    }

    private var agentColor: Color {
        switch activity.agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }

    private func copyToClipboard() {
        var text = """
        Activity: \(activity.action)
        Agent: \(activity.agentType.displayName)
        Time: \(activity.timestamp.formatted())
        """

        if let details = activity.details {
            text += "\nDetails: \(details)"
        }

        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}

// MARK: - Detail Row

struct DetailRow: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.subheadline)
        }
    }
}

// MARK: - Activity Statistics View

struct ActivityStatisticsView: View {
    @ObservedObject var database = DatabaseService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Activity Statistics")
                .font(.headline)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                ActivityStatCard(
                    title: "Total Activities",
                    value: "\(database.recentActivities.count)",
                    icon: "list.bullet",
                    color: .blue
                )

                ActivityStatCard(
                    title: "Today",
                    value: "\(activitiesToday)",
                    icon: "calendar",
                    color: .green
                )

                ActivityStatCard(
                    title: "Most Active Agent",
                    value: mostActiveAgent?.shortName ?? "-",
                    icon: mostActiveAgent?.icon ?? "cpu",
                    color: .purple
                )

                ActivityStatCard(
                    title: "Success Rate",
                    value: String(format: "%.1f%%", successRate * 100),
                    icon: "checkmark.circle",
                    color: .green
                )
            }

            // Agent breakdown
            Text("Activity by Agent")
                .font(.subheadline)
                .fontWeight(.medium)
                .padding(.top, 8)

            ForEach(AgentType.allCases, id: \.self) { agentType in
                AgentActivityBar(
                    agentType: agentType,
                    count: activityCount(for: agentType),
                    total: database.recentActivities.count
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    private var activitiesToday: Int {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        return database.recentActivities.filter { $0.timestamp >= today }.count
    }

    private var mostActiveAgent: AgentType? {
        let counts = Dictionary(grouping: database.recentActivities) { $0.agentType }
            .mapValues { $0.count }

        return counts.max(by: { $0.value < $1.value })?.key
    }

    private var successRate: Double {
        let completed = database.recentActivities.filter {
            $0.action.lowercased().contains("completed") ||
            $0.action.lowercased().contains("success")
        }.count

        let failed = database.recentActivities.filter {
            $0.action.lowercased().contains("failed") ||
            $0.action.lowercased().contains("error")
        }.count

        let total = completed + failed
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }

    private func activityCount(for agentType: AgentType) -> Int {
        database.recentActivities.filter { $0.agentType == agentType }.count
    }
}

// MARK: - Activity Stat Card

struct ActivityStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .foregroundColor(color)

                Spacer()
            }

            Text(value)
                .font(.title2)
                .fontWeight(.semibold)

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.textBackgroundColor))
        )
    }
}

// MARK: - Agent Activity Bar

struct AgentActivityBar: View {
    let agentType: AgentType
    let count: Int
    let total: Int

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: agentType.icon)
                .foregroundColor(agentColor)
                .frame(width: 20)

            Text(agentType.shortName)
                .font(.caption)
                .frame(width: 60, alignment: .leading)

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color(NSColor.separatorColor))
                        .frame(height: 8)

                    RoundedRectangle(cornerRadius: 4)
                        .fill(agentColor)
                        .frame(width: max(0, geometry.size.width * percentage), height: 8)
                }
            }
            .frame(height: 8)

            Text("\(count)")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }

    private var percentage: Double {
        guard total > 0 else { return 0 }
        return Double(count) / Double(total)
    }

    private var agentColor: Color {
        switch agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

// MARK: - Live Activity Feed

struct LiveActivityFeed: View {
    @ObservedObject var database = DatabaseService.shared
    let maxItems: Int

    init(maxItems: Int = 10) {
        self.maxItems = maxItems
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Circle()
                    .fill(.green)
                    .frame(width: 8, height: 8)

                Text("Live Activity")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Spacer()
            }

            if database.recentActivities.isEmpty {
                Text("No recent activity")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(database.recentActivities.prefix(maxItems)) { activity in
                    LiveActivityItem(activity: activity)
                }
            }
        }
    }
}

// MARK: - Live Activity Item

struct LiveActivityItem: View {
    let activity: AgentActivity

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: activity.agentType.icon)
                .font(.caption)
                .foregroundColor(agentColor)
                .frame(width: 16)

            Text(activity.action)
                .font(.caption)
                .lineLimit(1)

            Spacer()

            Text(activity.timestamp.formatted(.relative(presentation: .named)))
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 2)
    }

    private var agentColor: Color {
        switch activity.agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

// MARK: - Preview

#Preview {
    ActivityLogView()
        .frame(width: 1000, height: 700)
}
