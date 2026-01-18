import SwiftUI

// MARK: - Project List View

struct ProjectListView: View {
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @State private var searchText: String = ""
    @State private var filterStatus: ProjectStatus? = nil
    @State private var sortOrder: ProjectSortOrder = .updatedAt
    @State private var showingNewProjectSheet = false
    @State private var selectedProject: Project? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbar

            Divider()

            // Content
            if filteredProjects.isEmpty {
                emptyState
            } else {
                projectList
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
        .sheet(isPresented: $showingNewProjectSheet) {
            NewProjectSheet(isPresented: $showingNewProjectSheet)
        }
        .sheet(item: $selectedProject) { project in
            ProjectDetailSheet(project: project, isPresented: Binding(
                get: { selectedProject != nil },
                set: { if !$0 { selectedProject = nil } }
            ))
        }
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 16) {
            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search projects...", text: $searchText)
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

            // Filter
            Picker("Status", selection: $filterStatus) {
                Text("All").tag(ProjectStatus?.none)
                Divider()
                ForEach(ProjectStatus.allCases, id: \.self) { status in
                    Label(status.displayName, systemImage: status.icon)
                        .tag(ProjectStatus?.some(status))
                }
            }
            .pickerStyle(.menu)
            .frame(width: 120)

            // Sort
            Picker("Sort", selection: $sortOrder) {
                ForEach(ProjectSortOrder.allCases, id: \.self) { order in
                    Text(order.displayName).tag(order)
                }
            }
            .pickerStyle(.menu)
            .frame(width: 140)

            Spacer()

            // Project count
            Text("\(filteredProjects.count) projects")
                .font(.caption)
                .foregroundColor(.secondary)

            // New Project Button
            Button(action: { showingNewProjectSheet = true }) {
                Label("New Project", systemImage: "plus")
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }

    // MARK: - Project List

    private var projectList: some View {
        ScrollView {
            LazyVGrid(columns: [
                GridItem(.adaptive(minimum: 320, maximum: 450), spacing: 16)
            ], spacing: 16) {
                ForEach(filteredProjects) { project in
                    ProjectCard(project: project)
                        .onTapGesture {
                            selectedProject = project
                        }
                }
            }
            .padding()
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "folder.badge.questionmark")
                .font(.system(size: 64))
                .foregroundColor(.secondary)

            Text("No Projects Found")
                .font(.title2)
                .fontWeight(.semibold)

            if searchText.isEmpty && filterStatus == nil {
                Text("Create your first project to get started")
                    .foregroundColor(.secondary)

                Button(action: { showingNewProjectSheet = true }) {
                    Label("Create Project", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            } else {
                Text("Try adjusting your search or filters")
                    .foregroundColor(.secondary)

                Button("Clear Filters") {
                    searchText = ""
                    filterStatus = nil
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }

    // MARK: - Filtering & Sorting

    private var filteredProjects: [Project] {
        var projects = orchestrator.projects

        // Apply status filter
        if let status = filterStatus {
            projects = projects.filter { $0.status == status }
        }

        // Apply search filter
        if !searchText.isEmpty {
            let query = searchText.lowercased()
            projects = projects.filter { project in
                project.name.lowercased().contains(query) ||
                project.description.lowercased().contains(query) ||
                project.tags.contains { $0.lowercased().contains(query) }
            }
        }

        // Apply sort
        return projects.sorted(by: sortOrder.comparator)
    }
}

// MARK: - Sort Order

enum ProjectSortOrder: String, CaseIterable {
    case updatedAt = "Recently Updated"
    case createdAt = "Recently Created"
    case name = "Name"
    case priority = "Priority"
    case status = "Status"

    var displayName: String { rawValue }

    var comparator: (Project, Project) -> Bool {
        switch self {
        case .updatedAt:
            return { $0.updatedAt > $1.updatedAt }
        case .createdAt:
            return { $0.createdAt > $1.createdAt }
        case .name:
            return { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .priority:
            return { $0.priority > $1.priority }
        case .status:
            return { $0.status.rawValue < $1.status.rawValue }
        }
    }
}

// MARK: - Project Card

struct ProjectCard: View {
    let project: Project
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: project.projectType.icon)
                    .font(.title2)
                    .foregroundColor(typeColor)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(typeColor.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(project.name)
                        .font(.headline)
                        .lineLimit(1)

                    HStack(spacing: 4) {
                        Text(project.projectType.displayName)
                            .font(.caption)
                            .foregroundColor(.secondary)

                        Text("•")
                            .foregroundColor(.secondary)

                        Text(project.createdAt.formatted(.relative(presentation: .named)))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }

                Spacer()

                StatusBadge(status: project.status)
            }

            // Description
            if !project.description.isEmpty {
                Text(project.description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }

            // Progress Bar
            if project.status == .active {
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
                        .tint(typeColor)
                }
            }

            // Tags
            if !project.tags.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(project.tags, id: \.self) { tag in
                            Text(tag)
                                .font(.caption2)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(
                                    Capsule()
                                        .fill(Color(NSColor.controlBackgroundColor))
                                )
                        }
                    }
                }
            }

            // Active Agents
            if !project.activeAgents.isEmpty {
                HStack(spacing: 8) {
                    Text("Active Agents:")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    ForEach(project.activeAgents) { agent in
                        HStack(spacing: 4) {
                            Image(systemName: agent.agentType.icon)
                                .font(.caption2)
                            Text(agent.agentType.shortName)
                                .font(.caption2)
                        }
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(agentColor(agent.agentType).opacity(0.2))
                        )
                        .foregroundColor(agentColor(agent.agentType))
                    }
                }
            }

            Divider()

            // Actions
            HStack {
                priorityIndicator

                Spacer()

                actionButtons
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.textBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isHovered ? typeColor.opacity(0.5) : Color.clear, lineWidth: 2)
        )
        .shadow(color: .black.opacity(isHovered ? 0.1 : 0.05), radius: isHovered ? 8 : 4)
        .scaleEffect(isHovered ? 1.01 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    // MARK: - Priority Indicator

    private var priorityIndicator: some View {
        HStack(spacing: 4) {
            Image(systemName: project.priority.icon)
                .font(.caption)
            Text(project.priority.displayName)
                .font(.caption)
        }
        .foregroundColor(priorityColor)
    }

    // MARK: - Action Buttons

    private var actionButtons: some View {
        HStack(spacing: 8) {
            switch project.status {
            case .queued:
                Button(action: { Task { await orchestrator.startProject(project.id) } }) {
                    Label("Start", systemImage: "play.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .tint(.green)

            case .active:
                Button(action: { Task { await orchestrator.pauseProject(project.id) } }) {
                    Image(systemName: "pause.fill")
                }
                .buttonStyle(.bordered)
                .tint(.orange)

                Button(action: { Task { await orchestrator.completeProject(project.id) } }) {
                    Image(systemName: "checkmark")
                }
                .buttonStyle(.bordered)
                .tint(.green)

            case .paused:
                Button(action: { Task { await orchestrator.resumeProject(project.id) } }) {
                    Label("Resume", systemImage: "play.fill")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                .tint(.blue)

            case .completed, .failed:
                Button(action: { Task { await orchestrator.startProject(project.id) } }) {
                    Label("Restart", systemImage: "arrow.clockwise")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
            }

            Menu {
                Button(action: {}) {
                    Label("View Details", systemImage: "info.circle")
                }
                Button(action: {}) {
                    Label("Open Folder", systemImage: "folder")
                }
                Divider()
                Button(role: .destructive, action: { Task { await orchestrator.deleteProject(project.id) } }) {
                    Label("Delete", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
            }
            .menuStyle(.borderlessButton)
            .frame(width: 24)
        }
    }

    // MARK: - Colors

    private var typeColor: Color {
        switch project.projectType {
        case .web: return .blue
        case .mobile: return .green
        case .cli: return .orange
        case .api: return .purple
        case .library: return .indigo
        case .fullStack: return .pink
        case .other: return .gray
        }
    }

    private var priorityColor: Color {
        switch project.priority {
        case .low: return .gray
        case .normal: return .blue
        case .high: return .orange
        case .urgent: return .red
        }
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

// MARK: - Project Detail Sheet

struct ProjectDetailSheet: View {
    let project: Project
    @Binding var isPresented: Bool
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @State private var editedName: String = ""
    @State private var editedDescription: String = ""

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Image(systemName: project.projectType.icon)
                    .font(.title)
                    .foregroundColor(.purple)

                VStack(alignment: .leading) {
                    Text(project.name)
                        .font(.title2)
                        .fontWeight(.bold)

                    Text(project.projectType.displayName)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                StatusBadge(status: project.status)

                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding()

            Divider()

            // Content
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    // Description
                    if !project.description.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Description")
                                .font(.headline)

                            Text(project.description)
                                .foregroundColor(.secondary)
                        }
                    }

                    // Requirements
                    if let requirements = project.requirements, !requirements.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Requirements")
                                .font(.headline)

                            Text(requirements)
                                .font(.system(.body, design: .monospaced))
                                .padding()
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(NSColor.controlBackgroundColor))
                                )
                        }
                    }

                    // Progress
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Progress")
                            .font(.headline)

                        HStack {
                            ProgressView(value: project.progress)
                                .frame(height: 8)

                            Text("\(Int(project.progress * 100))%")
                                .font(.subheadline)
                                .fontWeight(.medium)
                        }
                    }

                    // Agents
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Assigned Agents")
                            .font(.headline)

                        if project.agents.isEmpty {
                            Text("No agents assigned")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(project.agents) { agent in
                                HStack {
                                    Image(systemName: agent.agentType.icon)
                                        .foregroundColor(agentColor(agent.agentType))

                                    Text(agent.agentType.displayName)

                                    Spacer()

                                    Text(agent.status.rawValue.capitalized)
                                        .font(.caption)
                                        .foregroundColor(.secondary)

                                    if agent.status == .running {
                                        Text("\(agent.iterationCount)/\(agent.maxIterations)")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                .padding(.vertical, 4)
                            }
                        }
                    }

                    // Metadata
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Details")
                            .font(.headline)

                        Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 8) {
                            GridRow {
                                Text("Created")
                                    .foregroundColor(.secondary)
                                Text(project.createdAt.formatted())
                            }

                            GridRow {
                                Text("Updated")
                                    .foregroundColor(.secondary)
                                Text(project.updatedAt.formatted())
                            }

                            if let started = project.startedAt {
                                GridRow {
                                    Text("Started")
                                        .foregroundColor(.secondary)
                                    Text(started.formatted())
                                }
                            }

                            if let completed = project.completedAt {
                                GridRow {
                                    Text("Completed")
                                        .foregroundColor(.secondary)
                                    Text(completed.formatted())
                                }
                            }

                            if let duration = project.formattedDuration {
                                GridRow {
                                    Text("Duration")
                                        .foregroundColor(.secondary)
                                    Text(duration)
                                }
                            }

                            if let workDir = project.workingDirectory {
                                GridRow {
                                    Text("Directory")
                                        .foregroundColor(.secondary)
                                    Text(workDir)
                                        .font(.system(.body, design: .monospaced))
                                }
                            }
                        }
                    }
                }
                .padding()
            }

            Divider()

            // Actions
            HStack {
                Button(role: .destructive, action: {
                    Task {
                        await orchestrator.deleteProject(project.id)
                        isPresented = false
                    }
                }) {
                    Label("Delete Project", systemImage: "trash")
                }

                Spacer()

                Button("Close") {
                    isPresented = false
                }
                .keyboardShortcut(.cancelAction)
            }
            .padding()
        }
        .frame(width: 600, height: 600)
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

