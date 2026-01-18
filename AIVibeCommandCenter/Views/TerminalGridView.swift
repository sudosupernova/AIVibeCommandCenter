import SwiftUI

// MARK: - Terminal Grid View

struct TerminalGridView: View {
    @ObservedObject var terminalManager = TerminalManager.shared
    @ObservedObject var agentExecutor = AgentExecutor.shared
    @State private var selectedSessionId: UUID?
    @State private var gridLayout: GridLayout = .grid2x2
    @State private var showingNewTerminal = false

    enum GridLayout: String, CaseIterable {
        case single = "Single"
        case grid2x2 = "2x2"
        case grid3x2 = "3x2"
        case list = "List"

        var columns: Int {
            switch self {
            case .single: return 1
            case .grid2x2: return 2
            case .grid3x2: return 3
            case .list: return 1
            }
        }

        var icon: String {
            switch self {
            case .single: return "square"
            case .grid2x2: return "square.grid.2x2"
            case .grid3x2: return "square.grid.3x2"
            case .list: return "list.bullet"
            }
        }
    }

    var body: some View {
        VStack(spacing: 0) {
            // Toolbar
            toolbar

            Divider()

            // Content
            if terminalManager.sessions.isEmpty {
                emptyState
            } else {
                terminalGrid
            }
        }
        .sheet(isPresented: $showingNewTerminal) {
            NewTerminalSheet(isPresented: $showingNewTerminal)
        }
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text("Terminals")
                    .font(.headline)

                Text("\(terminalManager.activeSessionCount) active")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            // Layout Picker
            Picker("Layout", selection: $gridLayout) {
                ForEach(GridLayout.allCases, id: \.self) { layout in
                    Image(systemName: layout.icon)
                        .tag(layout)
                }
            }
            .pickerStyle(.segmented)
            .frame(width: 160)

            Divider()
                .frame(height: 20)
                .padding(.horizontal)

            // Actions
            Button(action: { showingNewTerminal = true }) {
                Image(systemName: "plus")
            }
            .help("New Terminal")

            Button(action: {
                Task {
                    await terminalManager.terminateAllSessions()
                }
            }) {
                Image(systemName: "stop.fill")
            }
            .disabled(terminalManager.activeSessionCount == 0)
            .help("Stop All")
        }
        .padding()
    }

    // MARK: - Terminal Grid

    private var terminalGrid: some View {
        ScrollView {
            if gridLayout == .list {
                LazyVStack(spacing: 8) {
                    ForEach(terminalManager.sessions) { session in
                        TerminalListRow(
                            session: session,
                            isSelected: selectedSessionId == session.id
                        ) {
                            selectedSessionId = session.id
                        }
                    }
                }
                .padding()
            } else {
                LazyVGrid(
                    columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: gridLayout.columns),
                    spacing: 12
                ) {
                    ForEach(terminalManager.sessions) { session in
                        TerminalCard(
                            session: session,
                            isSelected: selectedSessionId == session.id
                        ) {
                            selectedSessionId = session.id
                        }
                    }
                }
                .padding()
            }
        }
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "terminal")
                .font(.system(size: 64))
                .foregroundColor(.secondary)

            Text("No Active Terminals")
                .font(.title2)
                .fontWeight(.semibold)

            Text("Start a new terminal session or run an agent")
                .foregroundColor(.secondary)

            HStack(spacing: 12) {
                Button(action: { showingNewTerminal = true }) {
                    Label("New Terminal", systemImage: "plus")
                }
                .buttonStyle(.borderedProminent)

                Button(action: {
                    // Quick action to test
                    Task {
                        _ = try? await terminalManager.createSession(
                            command: "echo 'Hello from AI Factory!' && sleep 5",
                            title: "Test Session"
                        )
                    }
                }) {
                    Label("Test Session", systemImage: "play")
                }
                .buttonStyle(.bordered)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding()
    }
}

// MARK: - Terminal Card

struct TerminalCard: View {
    let session: TerminalSession
    let isSelected: Bool
    let onSelect: () -> Void

    @ObservedObject var terminalManager = TerminalManager.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header
            HStack {
                // Agent icon or terminal icon
                if let agentType = session.agentType {
                    Image(systemName: agentType.icon)
                        .foregroundColor(agentColor)
                } else {
                    Image(systemName: "terminal")
                        .foregroundColor(.blue)
                }

                Text(session.title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .lineLimit(1)

                Spacer()

                // Status indicator
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(Color(NSColor.controlBackgroundColor))

            Divider()

            // Output preview
            ScrollView {
                Text(session.recentOutput.isEmpty ? "Waiting for output..." : session.recentOutput)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
            }
            .frame(height: 120)
            .background(Color(NSColor.textBackgroundColor))

            Divider()

            // Footer
            HStack {
                Text(session.startedAt.formatted(.relative(presentation: .named)))
                    .font(.caption2)
                    .foregroundColor(.secondary)

                Spacer()

                if session.isActive {
                    Button(action: {
                        Task {
                            await terminalManager.terminateSession(session.id)
                        }
                    }) {
                        Image(systemName: "stop.fill")
                            .font(.caption)
                    }
                    .buttonStyle(.plain)
                    .foregroundColor(.red)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(Color(NSColor.controlBackgroundColor))
        }
        .background(Color(NSColor.textBackgroundColor))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 2)
        )
        .shadow(color: .black.opacity(0.1), radius: 4)
        .onTapGesture(perform: onSelect)
    }

    private var statusColor: Color {
        switch session.status {
        case .starting: return .orange
        case .running: return .green
        case .completed: return .blue
        case .failed: return .red
        case .terminated: return .gray
        }
    }

    private var agentColor: Color {
        guard let agentType = session.agentType else { return .blue }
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

// MARK: - Terminal List Row

struct TerminalListRow: View {
    let session: TerminalSession
    let isSelected: Bool
    let onSelect: () -> Void

    @ObservedObject var terminalManager = TerminalManager.shared

    var body: some View {
        HStack(spacing: 12) {
            // Icon
            ZStack {
                Circle()
                    .fill(statusColor.opacity(0.2))
                    .frame(width: 36, height: 36)

                if let agentType = session.agentType {
                    Image(systemName: agentType.icon)
                        .foregroundColor(statusColor)
                } else {
                    Image(systemName: "terminal")
                        .foregroundColor(statusColor)
                }
            }

            // Info
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title)
                    .font(.subheadline)
                    .fontWeight(.medium)

                HStack(spacing: 8) {
                    Text(session.status.displayName)
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Text("•")
                        .foregroundColor(.secondary)

                    Text(session.startedAt.formatted(.relative(presentation: .named)))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }

            Spacer()

            // Last output preview
            if let lastOutput = session.outputBuffer.last {
                Text(lastOutput.prefix(50))
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.secondary)
                    .lineLimit(1)
                    .frame(maxWidth: 200, alignment: .trailing)
            }

            // Actions
            if session.isActive {
                Button(action: {
                    Task {
                        await terminalManager.terminateSession(session.id)
                    }
                }) {
                    Image(systemName: "stop.fill")
                }
                .buttonStyle(.plain)
                .foregroundColor(.red)
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(isSelected ? Color.blue.opacity(0.1) : Color(NSColor.controlBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isSelected ? Color.blue : Color.clear, lineWidth: 1)
        )
        .onTapGesture(perform: onSelect)
    }

    private var statusColor: Color {
        switch session.status {
        case .starting: return .orange
        case .running: return .green
        case .completed: return .blue
        case .failed: return .red
        case .terminated: return .gray
        }
    }
}

// MARK: - New Terminal Sheet

struct NewTerminalSheet: View {
    @Binding var isPresented: Bool
    @ObservedObject var terminalManager = TerminalManager.shared

    @State private var command: String = ""
    @State private var title: String = ""
    @State private var workingDirectory: String = "~"
    @State private var selectedAgent: AgentType?

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("New Terminal Session")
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
                Section("Quick Start") {
                    HStack(spacing: 12) {
                        QuickStartButton(
                            icon: "terminal",
                            title: "Blank",
                            color: .blue
                        ) {
                            command = ""
                            selectedAgent = nil
                        }

                        ForEach(AgentType.allCases, id: \.self) { agentType in
                            QuickStartButton(
                                icon: agentType.icon,
                                title: agentType.shortName,
                                color: agentTypeColor(agentType)
                            ) {
                                selectedAgent = agentType
                                command = "claude --dangerously-skip-permissions"
                                title = agentType.displayName
                            }
                        }
                    }
                }

                Section("Command") {
                    TextField("Command to run", text: $command, axis: .vertical)
                        .font(.system(.body, design: .monospaced))
                        .lineLimit(3...6)

                    TextField("Working Directory", text: $workingDirectory)
                        .font(.system(.body, design: .monospaced))
                }

                Section("Session") {
                    TextField("Title (optional)", text: $title)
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

                Button("Start Session") {
                    startSession()
                }
                .keyboardShortcut(.defaultAction)
                .disabled(command.isEmpty)
            }
            .padding()
        }
        .frame(width: 600, height: 500)
    }

    private func startSession() {
        Task {
            let fullCommand = workingDirectory.isEmpty ? command : "cd \(workingDirectory) && \(command)"
            _ = try? await terminalManager.createSession(
                command: fullCommand,
                title: title.isEmpty ? nil : title,
                agentType: selectedAgent
            )
            isPresented = false
        }
    }

    private func agentTypeColor(_ type: AgentType) -> Color {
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

// MARK: - Quick Start Button

struct QuickStartButton: View {
    let icon: String
    let title: String
    let color: Color
    let action: () -> Void

    @State private var isHovered = false

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundColor(color)

                Text(title)
                    .font(.caption)
                    .foregroundColor(.primary)
            }
            .frame(width: 60, height: 60)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isHovered ? color.opacity(0.15) : Color(NSColor.controlBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(isHovered ? color : Color.clear, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            isHovered = hovering
        }
    }
}

// MARK: - Execution Queue View

struct ExecutionQueueView: View {
    @ObservedObject var agentExecutor = AgentExecutor.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Execution Queue")
                    .font(.headline)

                Spacer()

                Text("\(agentExecutor.pendingCount) pending, \(agentExecutor.activeCount) active")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            if agentExecutor.pendingRequests.isEmpty && agentExecutor.activeExecutions.isEmpty {
                Text("No pending or active executions")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding()
            } else {
                // Active executions
                ForEach(Array(agentExecutor.activeExecutions.values)) { result in
                    ExecutionRow(result: result, isActive: true)
                }

                // Pending requests
                ForEach(agentExecutor.pendingRequests) { request in
                    PendingRequestRow(request: request)
                }
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}

struct ExecutionRow: View {
    let result: AgentExecutionResult
    let isActive: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: result.agentType.icon)
                .foregroundColor(agentColor)

            VStack(alignment: .leading, spacing: 2) {
                Text(result.agentType.displayName)
                    .font(.subheadline)

                Text(result.status.rawValue.capitalized)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            if isActive {
                ProgressView()
                    .scaleEffect(0.7)
            }

            Text(result.startedAt.formatted(.relative(presentation: .named)))
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
    }

    private var agentColor: Color {
        switch result.agentType.color {
        case "purple": return .purple
        case "blue": return .blue
        case "red": return .red
        case "orange": return .orange
        case "green": return .green
        default: return .gray
        }
    }
}

struct PendingRequestRow: View {
    let request: AgentExecutionRequest
    @ObservedObject var agentExecutor = AgentExecutor.shared

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: request.agentType.icon)
                .foregroundColor(.secondary)

            VStack(alignment: .leading, spacing: 2) {
                Text(request.agentType.displayName)
                    .font(.subheadline)

                Text("Queued")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button(action: {
                agentExecutor.cancel(request.id)
            }) {
                Image(systemName: "xmark")
                    .font(.caption)
            }
            .buttonStyle(.plain)
            .foregroundColor(.secondary)
        }
        .padding(.vertical, 4)
        .opacity(0.7)
    }
}

// MARK: - Preview

#Preview {
    TerminalGridView()
        .frame(width: 1000, height: 700)
}
