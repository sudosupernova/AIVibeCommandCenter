import SwiftUI

// MARK: - Dashboard View

struct DashboardView: View {
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @ObservedObject var resourceMonitor = ResourceMonitor.shared
    @State private var showingNewProjectSheet = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                dashboardHeader

                // Stats Overview
                statsOverview

                // Active Projects
                activeProjectsSection

                // Agent Activity
                agentActivitySection

                // Recent Activity Feed
                activityFeedSection
            }
            .padding()
        }
        .background(Color(NSColor.windowBackgroundColor))
        .sheet(isPresented: $showingNewProjectSheet) {
            NewProjectSheet(isPresented: $showingNewProjectSheet)
        }
    }

    // MARK: - Header

    private var dashboardHeader: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("Dashboard")
                    .font(.largeTitle)
                    .fontWeight(.bold)

                Text("AI Software Factory Overview")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: { showingNewProjectSheet = true }) {
                Label("New Project", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
    }

    // MARK: - Stats Overview

    private var statsOverview: some View {
        HStack(spacing: 16) {
            StatCard(
                title: "Total Projects",
                value: "\(orchestrator.totalProjectCount)",
                icon: "folder.fill",
                color: .purple
            )

            StatCard(
                title: "Active",
                value: "\(orchestrator.activeProjectCount)",
                icon: "play.circle.fill",
                color: .green
            )

            StatCard(
                title: "Queued",
                value: "\(orchestrator.queuedProjectCount)",
                icon: "clock.fill",
                color: .orange
            )

            StatCard(
                title: "Running Agents",
                value: "\(orchestrator.runningAgentCount)",
                icon: "person.3.fill",
                color: .blue
            )
        }
    }

    // MARK: - Active Projects Section

    private var activeProjectsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Active Projects")
                    .font(.headline)

                Spacer()

                if !activeProjects.isEmpty {
                    Text("\(activeProjects.count) running")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            if activeProjects.isEmpty {
                EmptyStateView(
                    icon: "folder.badge.plus",
                    title: "No Active Projects",
                    message: "Create a new project to get started"
                )
            } else {
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 280, maximum: 400), spacing: 16)
                ], spacing: 16) {
                    ForEach(activeProjects) { project in
                        ActiveProjectCard(project: project)
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Agent Activity Section

    private var agentActivitySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Agent Status")
                    .font(.headline)

                Spacer()

                Circle()
                    .fill(orchestrator.runningAgentCount > 0 ? Color.green : Color.gray)
                    .frame(width: 8, height: 8)

                Text(orchestrator.runningAgentCount > 0 ? "Active" : "Idle")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            HStack(spacing: 16) {
                ForEach(AgentType.allCases, id: \.self) { agentType in
                    AgentStatusCard(
                        agentType: agentType,
                        activeSessions: orchestrator.activeSessions.filter { $0.agentType == agentType }
                    )
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Activity Feed Section

    private var activityFeedSection: some View {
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

            if orchestrator.recentActivities.isEmpty {
                Text("No recent activity")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                VStack(spacing: 0) {
                    ForEach(orchestrator.recentActivities.prefix(10)) { activity in
                        ActivityRow(activity: activity)

                        if activity.id != orchestrator.recentActivities.prefix(10).last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }

    // MARK: - Computed Properties

    private var activeProjects: [Project] {
        orchestrator.projects.filter { $0.status == .active }
    }
}

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)

                Spacer()
            }

            Text(value)
                .font(.system(size: 32, weight: .bold, design: .rounded))

            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}

// MARK: - Active Project Card

struct ActiveProjectCard: View {
    let project: Project
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: project.projectType.icon)
                    .font(.title2)
                    .foregroundColor(.purple)

                VStack(alignment: .leading, spacing: 2) {
                    Text(project.name)
                        .font(.headline)
                        .lineLimit(1)

                    Text(project.projectType.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: project.status)
            }

            // Progress
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Progress")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Spacer()

                    Text("\(Int(project.progress * 100))%")
                        .font(.caption)
                        .fontWeight(.medium)
                }

                ProgressView(value: project.progress)
                    .tint(.purple)
            }

            // Active Agents
            if !project.activeAgents.isEmpty {
                HStack(spacing: 8) {
                    ForEach(project.activeAgents) { agent in
                        HStack(spacing: 4) {
                            Image(systemName: agent.agentType.icon)
                                .font(.caption)
                            Text(agent.agentType.shortName)
                                .font(.caption)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(agentColor(agent.agentType).opacity(0.2))
                        )
                        .foregroundColor(agentColor(agent.agentType))
                    }
                }
            }

            // Actions
            HStack {
                Button(action: { Task { await orchestrator.pauseProject(project.id) } }) {
                    Image(systemName: "pause.fill")
                }
                .buttonStyle(.plain)
                .foregroundColor(.orange)

                Spacer()

                if let duration = project.formattedDuration {
                    Text(duration)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.textBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.purple.opacity(0.3), lineWidth: 1)
        )
    }

    private func agentColor(_ type: AgentType) -> Color {
        switch type.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

// MARK: - Status Badge

struct StatusBadge: View {
    let status: ProjectStatus

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)

            Text(status.displayName)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(
            Capsule()
                .fill(statusColor.opacity(0.2))
        )
        .foregroundColor(statusColor)
    }

    private var statusColor: Color {
        switch status {
        case .queued: return .gray
        case .active: return .blue
        case .paused: return .orange
        case .completed: return .green
        case .failed: return .red
        }
    }
}

// MARK: - Agent Status Card

struct AgentStatusCard: View {
    let agentType: AgentType
    let activeSessions: [AgentSession]

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: agentType.icon)
                .font(.title2)
                .foregroundColor(agentColor)

            Text(agentType.shortName)
                .font(.caption)
                .fontWeight(.medium)

            if !activeSessions.isEmpty {
                Text("\(activeSessions.count)")
                    .font(.caption2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Capsule().fill(agentColor))
            } else {
                Text("Idle")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(NSColor.textBackgroundColor))
        )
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

// MARK: - Activity Row

struct ActivityRow: View {
    let activity: AgentActivity

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: activity.agentType.icon)
                .font(.subheadline)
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
        .padding(.vertical, 8)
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

// MARK: - Empty State View

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundColor(.secondary)

            Text(title)
                .font(.headline)

            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }
}

// MARK: - New Project Sheet

struct NewProjectSheet: View {
    @Binding var isPresented: Bool
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    @State private var name: String = ""
    @State private var description: String = ""
    @State private var projectType: ProjectType = .web
    @State private var priority: ProjectPriority = .normal
    @State private var requirements: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("New Project")
                    .font(.headline)

                Spacer()

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Form
            Form {
                Section("Project Details") {
                    TextField("Project Name", text: $name)

                    TextField("Description", text: $description, axis: .vertical)
                        .lineLimit(2...4)

                    Picker("Type", selection: $projectType) {
                        ForEach(ProjectType.allCases, id: \.self) { type in
                            Label(type.displayName, systemImage: type.icon)
                                .tag(type)
                        }
                    }

                    Picker("Priority", selection: $priority) {
                        ForEach(ProjectPriority.allCases, id: \.self) { priority in
                            Text(priority.displayName).tag(priority)
                        }
                    }
                }

                Section("Requirements (Optional)") {
                    TextEditor(text: $requirements)
                        .font(.system(.body, design: .monospaced))
                        .frame(minHeight: 100)
                }
            }
            .formStyle(.grouped)

            Divider()

            // Actions
            HStack {
                Button("Cancel") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)

                Spacer()

                Button("Create Project") {
                    createProject()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(name.isEmpty)
            }
            .padding()
        }
        .frame(width: 500, height: 500)
    }

    private func createProject() {
        Task {
            _ = await orchestrator.createProject(
                name: name,
                description: description,
                type: projectType,
                priority: priority,
                requirements: requirements.isEmpty ? nil : requirements
            )
            isPresented = false
        }
    }
}

