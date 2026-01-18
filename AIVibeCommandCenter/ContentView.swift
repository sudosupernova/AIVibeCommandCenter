import SwiftUI

struct ContentView: View {
    @State private var selectedNavItem: NavigationItem = .dashboard
    @StateObject private var orchestrator = AgentOrchestrator.shared
    @StateObject private var resourceMonitor = ResourceMonitor.shared

    var body: some View {
        NavigationSplitView {
            SidebarView(selectedItem: $selectedNavItem)
        } detail: {
            detailView
        }
        .frame(minWidth: 900, minHeight: 600)
        .task {
            // Start monitoring resources
            resourceMonitor.startMonitoring()
        }
    }

    // MARK: - Detail View

    @ViewBuilder
    private var detailView: some View {
        switch selectedNavItem {
        case .dashboard:
            DashboardView()

        case .projects:
            ProjectListView()

        case .agents:
            AgentsView()

        case .organization:
            OrgChartView()

        case .notes:
            NotesView()

        case .commands:
            CommandsView()

        case .homebrew:
            HomebrewPackagesView()

        case .browser:
            BrowserAutomationView()

        case .settings:
            SettingsView()
        }
    }
}

// MARK: - Agents View (Placeholder)

struct AgentsView: View {
    @ObservedObject var agentRegistry = AgentRegistry.shared
    @ObservedObject var orchestrator = AgentOrchestrator.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Agents")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("Manage your AI agent workforce")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }

                    Spacer()
                }
                .padding(.horizontal)

                // Agent Grid
                LazyVGrid(columns: [
                    GridItem(.adaptive(minimum: 280, maximum: 350), spacing: 16)
                ], spacing: 16) {
                    ForEach(agentRegistry.agents) { agent in
                        AgentCard(agent: agent)
                    }
                }
                .padding(.horizontal)

                // Active Sessions
                if !orchestrator.activeSessions.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Active Sessions")
                            .font(.headline)
                            .padding(.horizontal)

                        ForEach(orchestrator.activeSessions) { session in
                            SessionRow(session: session)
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
            .padding(.vertical)
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct AgentCard: View {
    let agent: Agent
    @State private var isHovered = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                Image(systemName: agent.icon)
                    .font(.title)
                    .foregroundColor(agentColor)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(agentColor.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(agent.displayName)
                        .font(.headline)

                    Text(agent.executionMode.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Circle()
                    .fill(agent.isActive ? Color.green : Color.gray)
                    .frame(width: 10, height: 10)
            }

            // Description
            Text(agent.type.description)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)

            Divider()

            // Stats
            HStack {
                Label("Max: \(agent.maxConcurrentTasks)", systemImage: "person.2")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                Toggle("", isOn: .constant(agent.isActive))
                    .toggleStyle(.switch)
                    .scaleEffect(0.8)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.textBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(isHovered ? agentColor.opacity(0.5) : Color.clear, lineWidth: 2)
        )
        .scaleEffect(isHovered ? 1.02 : 1.0)
        .animation(.easeOut(duration: 0.15), value: isHovered)
        .onHover { hovering in
            isHovered = hovering
        }
    }

    private var agentColor: Color {
        switch agent.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

struct SessionRow: View {
    let session: AgentSession

    var body: some View {
        HStack {
            Image(systemName: session.agentType.icon)
                .foregroundColor(agentColor)

            VStack(alignment: .leading) {
                Text(session.agentType.displayName)
                    .font(.subheadline)

                Text("Iteration \(session.iterationCount) of \(session.maxIterations)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Text(session.startedAt.formatted(.relative(presentation: .named)))
                .font(.caption)
                .foregroundColor(.secondary)

            if !session.isCompleted {
                ProgressView()
                    .scaleEffect(0.7)
            }
        }
        .padding(.horizontal)
    }

    private var agentColor: Color {
        switch session.agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

// MARK: - Notes View (Placeholder)

struct NotesView: View {
    @StateObject private var noteStore = NoteStore()
    @State private var searchText = ""
    @State private var showingNewNote = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Capture ideas, decisions, and documentation")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()

                Button(action: { showingNewNote = true }) {
                    Label("New Note", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()

            Divider()

            // Search
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)

                TextField("Search notes...", text: $searchText)
                    .textFieldStyle(.plain)
            }
            .padding(8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(NSColor.controlBackgroundColor))
            )
            .padding()

            // Content
            if noteStore.notes.isEmpty {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "note.text")
                        .font(.system(size: 64))
                        .foregroundColor(.secondary)

                    Text("No Notes Yet")
                        .font(.title2)
                        .fontWeight(.semibold)

                    Text("Create your first note to get started")
                        .foregroundColor(.secondary)
                }
                Spacer()
            } else {
                List {
                    ForEach(noteStore.notes) { note in
                        NoteRow(note: note)
                    }
                }
            }
        }
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct NoteRow: View {
    let note: Note

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: note.noteType.icon)
                    .foregroundColor(noteColor)

                Text(note.title)
                    .font(.headline)

                Spacer()

                if note.isPinned {
                    Image(systemName: "pin.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                }
            }

            Text(note.summary)
                .font(.subheadline)
                .foregroundColor(.secondary)
                .lineLimit(2)

            HStack {
                Text(note.updatedAt.formatted(.relative(presentation: .named)))
                    .font(.caption)
                    .foregroundColor(.secondary)

                Spacer()

                ForEach(note.tags.prefix(3), id: \.self) { tag in
                    Text(tag)
                        .font(.caption2)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(
                            Capsule()
                                .fill(Color(NSColor.controlBackgroundColor))
                        )
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var noteColor: Color {
        switch note.noteType.color {
        case "gray": return .gray
        case "purple": return .purple
        case "blue": return .blue
        case "indigo": return .indigo
        case "teal": return .teal
        case "yellow": return .yellow
        case "orange": return .orange
        case "red": return .red
        default: return .gray
        }
    }
}

// MARK: - Settings View (Placeholder)

struct SettingsView: View {
    @ObservedObject var orchestrator = AgentOrchestrator.shared
    @State private var maxConcurrentProjects: Double = 10
    @State private var enableVoice = false
    @State private var wakeWord = "Hey Factory"

    var body: some View {
        Form {
            Section("General") {
                HStack {
                    Text("Max Concurrent Projects")
                    Spacer()
                    Slider(value: $maxConcurrentProjects, in: 1...100, step: 1)
                        .frame(width: 200)
                    Text("\(Int(maxConcurrentProjects))")
                        .frame(width: 40)
                }
            }

            Section("Voice Control") {
                Toggle("Enable Voice Commands", isOn: $enableVoice)

                if enableVoice {
                    TextField("Wake Word", text: $wakeWord)
                }
            }

            Section("Database") {
                HStack {
                    Text("Projects")
                    Spacer()
                    Text("\(orchestrator.totalProjectCount)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("Database Location")
                    Spacer()
                    Text("~/Library/Application Support/AIVibeCommandCenter/")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Section("About") {
                HStack {
                    Text("Version")
                    Spacer()
                    Text("1.0.0 (Phase 1)")
                        .foregroundColor(.secondary)
                }

                HStack {
                    Text("AI Software Factory")
                    Spacer()
                    Text("Phase 1: Foundation")
                        .foregroundColor(.secondary)
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Settings")
    }
}

// MARK: - Org Chart View (Placeholder)

struct OrgChartView: View {
    @ObservedObject var agentRegistry = AgentRegistry.shared

    var body: some View {
        VStack(spacing: 20) {
            Text("Agent Organization")
                .font(.largeTitle)
                .fontWeight(.bold)

            Text("Visual hierarchy of AI agents")
                .font(.subheadline)
                .foregroundColor(.secondary)

            // Simple org chart visualization
            VStack(spacing: 40) {
                // Lead Agent at top
                AgentOrgNode(agentType: .lead)

                HStack(spacing: 60) {
                    // Supporting agents
                    AgentOrgNode(agentType: .qa)
                    AgentOrgNode(agentType: .security)
                    AgentOrgNode(agentType: .devops)
                    AgentOrgNode(agentType: .documentation)
                }
            }
            .padding()

            Spacer()
        }
        .padding()
        .background(Color(NSColor.windowBackgroundColor))
    }
}

struct AgentOrgNode: View {
    let agentType: AgentType

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(agentColor.opacity(0.2))
                    .frame(width: 60, height: 60)

                Image(systemName: agentType.icon)
                    .font(.title)
                    .foregroundColor(agentColor)
            }

            Text(agentType.shortName)
                .font(.caption)
                .fontWeight(.medium)
        }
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

// MARK: - Browser Automation View (Placeholder)

struct BrowserAutomationView: View {
    @State private var targetURL = ""
    @State private var isAutomating = false

    var body: some View {
        VStack(spacing: 20) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Browser Automation")
                        .font(.largeTitle)
                        .fontWeight(.bold)

                    Text("Automate web interactions and scraping")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()

            Divider()

            // URL Input
            HStack {
                TextField("Enter URL to automate...", text: $targetURL)
                    .textFieldStyle(.roundedBorder)

                Button(action: startAutomation) {
                    Label("Start", systemImage: "play.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(targetURL.isEmpty || isAutomating)
            }
            .padding(.horizontal)

            // Placeholder content
            VStack(spacing: 16) {
                Image(systemName: "globe")
                    .font(.system(size: 64))
                    .foregroundColor(.secondary)

                Text("Browser Automation")
                    .font(.title2)
                    .fontWeight(.semibold)

                Text("This feature will enable automated web interactions,\nform filling, and data extraction.")
                    .multilineTextAlignment(.center)
                    .foregroundColor(.secondary)

                Text("Coming in Phase 3")
                    .font(.caption)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(Color.blue.opacity(0.2)))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Spacer()
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    private func startAutomation() {
        isAutomating = true
        // Placeholder - would implement actual automation
    }
}

