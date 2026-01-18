import SwiftUI

// MARK: - Agent Detail View

struct AgentDetailView: View {
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @ObservedObject var executor = AgentExecutor.shared
    @ObservedObject var registry = AgentRegistry.shared
    @ObservedObject var database = DatabaseService.shared

    @State private var selectedAgentType: AgentType?
    @State private var showingAgentConfig = false

    var body: some View {
        NavigationSplitView {
            // Agent List Sidebar
            List(selection: $selectedAgentType) {
                Section("Agents") {
                    ForEach(AgentType.allCases, id: \.self) { agentType in
                        AgentListRow(
                            agentType: agentType,
                            activeCount: activeCount(for: agentType),
                            isSelected: selectedAgentType == agentType
                        )
                        .tag(agentType)
                    }
                }

                Section("Statistics") {
                    StatRow(label: "Total Active", value: "\(executor.activeCount)")
                    StatRow(label: "Pending", value: "\(executor.pendingCount)")
                    StatRow(label: "Completed", value: "\(executor.completedCount)")
                    StatRow(label: "Success Rate", value: String(format: "%.1f%%", executor.successRate * 100))
                }
            }
            .listStyle(.sidebar)
            .frame(minWidth: 200)
            .navigationTitle("Agents")
        } detail: {
            if let agentType = selectedAgentType {
                AgentDetailContent(agentType: agentType)
            } else {
                AgentOverviewView()
            }
        }
    }

    private func activeCount(for agentType: AgentType) -> Int {
        executor.activeExecutions.values.filter { $0.agentType == agentType }.count
    }
}

// MARK: - Agent List Row

struct AgentListRow: View {
    let agentType: AgentType
    let activeCount: Int
    let isSelected: Bool

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(agentColor.opacity(0.2))
                    .frame(width: 32, height: 32)

                Image(systemName: agentType.icon)
                    .foregroundColor(agentColor)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(agentType.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text(agentType.shortName)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if activeCount > 0 {
                Text("\(activeCount)")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(agentColor))
            }
        }
        .padding(.vertical, 4)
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

// MARK: - Stat Row

struct StatRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .foregroundColor(.secondary)
            Spacer()
            Text(value)
                .fontWeight(.medium)
        }
        .font(.caption)
    }
}

// MARK: - Agent Overview View

struct AgentOverviewView: View {
    @ObservedObject var executor = AgentExecutor.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                VStack(spacing: 8) {
                    Image(systemName: "cpu")
                        .font(.system(size: 48))
                        .foregroundColor(.blue)

                    Text("Agent Overview")
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text("Select an agent type to view details")
                        .foregroundColor(.secondary)
                }
                .padding(.top, 40)

                // Quick Stats
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 16) {
                    ForEach(AgentType.allCases, id: \.self) { agentType in
                        AgentQuickStatCard(agentType: agentType)
                    }
                }
                .padding()

                // Recent Activity
                RecentAgentActivitySection()

                Spacer()
            }
        }
    }
}

// MARK: - Agent Quick Stat Card

struct AgentQuickStatCard: View {
    let agentType: AgentType
    @ObservedObject var executor = AgentExecutor.shared

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: agentType.icon)
                    .font(.title2)
                    .foregroundColor(agentColor)

                Spacer()

                if activeCount > 0 {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(agentType.shortName)
                    .font(.headline)

                HStack {
                    Text("\(activeCount) active")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("•")
                        .foregroundColor(.secondary)

                    Text("\(completedCount) done")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(agentColor.opacity(0.3), lineWidth: 1)
        )
    }

    private var activeCount: Int {
        executor.activeExecutions.values.filter { $0.agentType == agentType }.count
    }

    private var completedCount: Int {
        executor.completedResults.filter { $0.agentType == agentType }.count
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

// MARK: - Recent Agent Activity Section

struct RecentAgentActivitySection: View {
    @ObservedObject var database = DatabaseService.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Recent Activity")
                    .font(.headline)

                Spacer()

                Button("View All") {
                    // Navigate to full activity log
                }
                .buttonStyle(.plain)
                .foregroundColor(.blue)
            }
            .padding(.horizontal)

            if database.recentActivities.isEmpty {
                Text("No recent activity")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(database.recentActivities.prefix(10)) { activity in
                    AgentActivityRow(activity: activity)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .padding(.horizontal)
    }
}

// MARK: - Agent Activity Row

struct AgentActivityRow: View {
    let activity: AgentActivity

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: activity.agentType.icon)
                .foregroundColor(agentColor)
                .frame(width: 24)

            VStack(alignment: .leading, spacing: 2) {
                Text(activity.action)
                    .font(.subheadline)

                if let details = activity.details {
                    Text(details)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            Text(activity.timestamp.formatted(.relative(presentation: .named)))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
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

// MARK: - Agent Detail Content

struct AgentDetailContent: View {
    let agentType: AgentType

    @ObservedObject var executor = AgentExecutor.shared
    @ObservedObject var database = DatabaseService.shared
    @State private var showingSystemPrompt = false

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Header
                agentHeader

                // Active Executions
                if !activeExecutions.isEmpty {
                    activeExecutionsSection
                }

                // Pending Queue
                if !pendingRequests.isEmpty {
                    pendingRequestsSection
                }

                // Completed History
                completedHistorySection

                // Agent Configuration
                agentConfigSection

                Spacer()
            }
            .padding()
        }
        .navigationTitle(agentType.displayName)
        .sheet(isPresented: $showingSystemPrompt) {
            SystemPromptSheet(agentType: agentType, isPresented: $showingSystemPrompt)
        }
    }

    // MARK: - Header

    private var agentHeader: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(agentColor.opacity(0.2))
                    .frame(width: 64, height: 64)

                Image(systemName: agentType.icon)
                    .font(.system(size: 28))
                    .foregroundColor(agentColor)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(agentType.displayName)
                    .font(.title2)
                    .fontWeight(.semibold)

                Text(agentDescription)
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                HStack(spacing: 16) {
                    Label("\(activeExecutions.count) active", systemImage: "play.circle")
                    Label("\(pendingRequests.count) pending", systemImage: "clock")
                    Label("\(completedResults.count) completed", systemImage: "checkmark.circle")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            VStack(spacing: 8) {
                Button(action: { showingSystemPrompt = true }) {
                    Label("System Prompt", systemImage: "doc.text")
                }
                .buttonStyle(.bordered)

                Button(action: {}) {
                    Label("Configure", systemImage: "gearshape")
                }
                .buttonStyle(.bordered)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Active Executions Section

    private var activeExecutionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Active Executions")
                .font(.headline)

            ForEach(activeExecutions) { result in
                ActiveExecutionCard(result: result)
            }
        }
    }

    // MARK: - Pending Requests Section

    private var pendingRequestsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Pending Queue")
                .font(.headline)

            ForEach(pendingRequests) { request in
                PendingRequestCard(request: request)
            }
        }
    }

    // MARK: - Completed History Section

    private var completedHistorySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Completed")
                    .font(.headline)

                Spacer()

                Text("\(completedResults.count) executions")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if completedResults.isEmpty {
                Text("No completed executions")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                ForEach(completedResults.prefix(10)) { result in
                    CompletedResultCard(result: result)
                }

                if completedResults.count > 10 {
                    Button("View All (\(completedResults.count))") {
                        // Navigate to full history
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Agent Config Section

    private var agentConfigSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Configuration")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                ConfigItem(label: "Default Max Iterations", value: "\(agentType.defaultMaxIterations)")
                ConfigItem(label: "Execution Mode", value: "Hybrid")
                ConfigItem(label: "Auto-retry", value: "Enabled")
                ConfigItem(label: "Timeout", value: "30 min")
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Computed Properties

    private var activeExecutions: [AgentExecutionResult] {
        executor.activeExecutions.values.filter { $0.agentType == agentType }
    }

    private var pendingRequests: [AgentExecutionRequest] {
        executor.pendingRequests.filter { $0.agentType == agentType }
    }

    private var completedResults: [AgentExecutionResult] {
        executor.completedResults.filter { $0.agentType == agentType }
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

    private var agentDescription: String {
        switch agentType {
        case .lead: return "Orchestrates projects and coordinates other agents"
        case .qa: return "Tests code and ensures quality"
        case .security: return "Audits for vulnerabilities and security issues"
        case .devops: return "Manages CI/CD and deployment"
        case .documentation: return "Generates documentation and guides"
        }
    }
}

// MARK: - Config Item

struct ConfigItem: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)

            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.textBackgroundColor))
        )
    }
}

// MARK: - Active Execution Card

struct ActiveExecutionCard: View {
    let result: AgentExecutionResult
    @ObservedObject var executor = AgentExecutor.shared
    @ObservedObject var terminalManager = TerminalManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Project Task")
                        .font(.subheadline)
                        .fontWeight(.medium)

                    Text("Started \(result.startedAt.formatted(.relative(presentation: .named)))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                ProgressView()
                    .scaleEffect(0.8)

                Button(action: {
                    executor.cancel(result.requestId)
                }) {
                    Image(systemName: "stop.fill")
                        .foregroundColor(.red)
                }
                .buttonStyle(.plain)
            }

            // Terminal output preview
            if let sessionId = result.terminalSessionId,
               let session = terminalManager.getSession(sessionId) {
                Text(session.recentOutput.suffix(200))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(4)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color(NSColor.textBackgroundColor))
                    )
            }

            HStack {
                Label("Iteration \(result.iterationsUsed)", systemImage: "repeat")
                Spacer()
                if let sessionId = result.terminalSessionId {
                    Button("View Terminal") {
                        // Focus terminal
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .font(.caption)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.green.opacity(0.5), lineWidth: 1)
        )
    }
}

// MARK: - Pending Request Card

struct PendingRequestCard: View {
    let request: AgentExecutionRequest
    @ObservedObject var executor = AgentExecutor.shared

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "clock")
                .foregroundColor(.orange)

            VStack(alignment: .leading, spacing: 2) {
                Text(request.goal.prefix(60) + (request.goal.count > 60 ? "..." : ""))
                    .font(.subheadline)

                Text("Priority: \(request.priority.rawValue)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: {
                executor.cancel(request.id)
            }) {
                Image(systemName: "xmark")
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}

// MARK: - Completed Result Card

struct CompletedResultCard: View {
    let result: AgentExecutionResult

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: result.isSuccess ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(result.isSuccess ? .green : .red)

            VStack(alignment: .leading, spacing: 2) {
                Text(result.isSuccess ? "Completed successfully" : "Failed")
                    .font(.subheadline)

                HStack(spacing: 8) {
                    if let duration = result.duration {
                        Text(formatDuration(duration))
                    }

                    Text("•")

                    Text("\(result.iterationsUsed) iterations")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            }

            Spacer()

            if let completedAt = result.completedAt {
                Text(completedAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 8)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }
}

// MARK: - System Prompt Sheet

struct SystemPromptSheet: View {
    let agentType: AgentType
    @Binding var isPresented: Bool

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("\(agentType.displayName) System Prompt")
                        .font(.headline)

                    Text("This prompt defines the agent's behavior and capabilities")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Content
            ScrollView {
                Text(agentType.systemPrompt)
                    .font(.system(size: 12, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
            }

            Divider()

            // Actions
            HStack {
                Button("Copy to Clipboard") {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(agentType.systemPrompt, forType: .string)
                }
                .buttonStyle(.bordered)

                Spacer()

                Button("Close") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding()
        }
        .frame(width: 700, height: 500)
    }
}

// MARK: - Agent Metrics View

struct AgentMetricsView: View {
    let agentType: AgentType
    @ObservedObject var executor = AgentExecutor.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Performance Metrics")
                .font(.headline)

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible()),
                GridItem(.flexible())
            ], spacing: 12) {
                MetricCard(
                    title: "Success Rate",
                    value: String(format: "%.1f%%", successRate * 100),
                    icon: "checkmark.circle",
                    color: .green
                )

                MetricCard(
                    title: "Avg Duration",
                    value: formatDuration(averageDuration),
                    icon: "clock",
                    color: .blue
                )

                MetricCard(
                    title: "Total Runs",
                    value: "\(totalRuns)",
                    icon: "number",
                    color: .purple
                )

                MetricCard(
                    title: "Avg Iterations",
                    value: String(format: "%.1f", averageIterations),
                    icon: "repeat",
                    color: .orange
                )
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    private var results: [AgentExecutionResult] {
        executor.completedResults.filter { $0.agentType == agentType }
    }

    private var successRate: Double {
        guard !results.isEmpty else { return 0 }
        let successes = results.filter { $0.isSuccess }.count
        return Double(successes) / Double(results.count)
    }

    private var averageDuration: TimeInterval {
        let durations = results.compactMap { $0.duration }
        guard !durations.isEmpty else { return 0 }
        return durations.reduce(0, +) / Double(durations.count)
    }

    private var totalRuns: Int {
        results.count
    }

    private var averageIterations: Double {
        guard !results.isEmpty else { return 0 }
        let total = results.reduce(0) { $0 + $1.iterationsUsed }
        return Double(total) / Double(results.count)
    }

    private func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        let seconds = Int(duration) % 60
        if minutes > 0 {
            return "\(minutes)m \(seconds)s"
        }
        return "\(seconds)s"
    }
}

// MARK: - Metric Card

struct MetricCard: View {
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

// MARK: - Preview

#Preview {
    AgentDetailView()
        .frame(width: 1000, height: 700)
}
