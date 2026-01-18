import SwiftUI

struct BrowserAutomationView: View {
    @StateObject private var browserService = BrowserService.shared
    @State private var urlInput = ""
    @State private var commandInput = ""
    @State private var selectedCommand: BrowserCommand = .open
    @State private var selectorInput = ""
    @State private var valueInput = ""
    @State private var showingInstallInstructions = false

    var body: some View {
        HSplitView {
            // Left Panel: Commands & Controls
            commandPanel
                .frame(minWidth: 350, maxWidth: 450)

            // Right Panel: Output & History
            outputPanel
        }
        .background(Color(NSColor.windowBackgroundColor))
    }

    // MARK: - Command Panel

    private var commandPanel: some View {
        VStack(spacing: 0) {
            // Header
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: "globe.badge.chevron.backward")
                        .font(.title2)
                        .foregroundColor(.blue)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("Browser Automation")
                            .font(.title3)
                            .fontWeight(.bold)

                        Text("Powered by agent-browser")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    // Status
                    statusBadge
                }

                // Installation warning
                if !browserService.isInstalled {
                    installationWarning
                }
            }
            .padding()

            Divider()

            ScrollView {
                VStack(spacing: 20) {
                    // Quick URL Open
                    quickOpenSection

                    Divider()

                    // Command Builder
                    commandBuilderSection

                    Divider()

                    // Quick Actions
                    quickActionsSection

                    Divider()

                    // Raw Command
                    rawCommandSection
                }
                .padding()
            }
        }
        .background(Color(NSColor.controlBackgroundColor).opacity(0.5))
    }

    private var statusBadge: some View {
        HStack(spacing: 6) {
            Circle()
                .fill(browserService.isInstalled ? (browserService.isRunning ? Color.orange : Color.green) : Color.red)
                .frame(width: 8, height: 8)

            Text(browserService.isInstalled ? (browserService.isRunning ? "Running" : "Ready") : "Not Installed")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(Color(NSColor.controlBackgroundColor)))
    }

    private var installationWarning: some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundColor(.orange)

            VStack(alignment: .leading, spacing: 2) {
                Text("agent-browser not installed")
                    .font(.subheadline)
                    .fontWeight(.medium)

                Text("Run: npm install -g @anthropic/agent-browser")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Spacer()

            Button("Copy Command") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString("npm install -g @anthropic/agent-browser", forType: .string)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.orange.opacity(0.1))
        )
    }

    // MARK: - Quick Open Section

    private var quickOpenSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quick Navigate", systemImage: "globe")
                .font(.headline)

            HStack {
                TextField("Enter URL...", text: $urlInput)
                    .textFieldStyle(.roundedBorder)

                Button(action: {
                    Task {
                        try? await browserService.open(url: urlInput)
                    }
                }) {
                    Image(systemName: "arrow.right.circle.fill")
                        .font(.title2)
                }
                .buttonStyle(.plain)
                .disabled(urlInput.isEmpty || browserService.isRunning || !browserService.isInstalled)
            }

            // Quick URLs
            HStack(spacing: 8) {
                ForEach(["google.com", "github.com", "localhost:3000"], id: \.self) { url in
                    Button(url) {
                        urlInput = "https://\(url)"
                        Task {
                            try? await browserService.open(url: "https://\(url)")
                        }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .disabled(!browserService.isInstalled)
                }
            }
        }
    }

    // MARK: - Command Builder Section

    private var commandBuilderSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Command Builder", systemImage: "hammer")
                .font(.headline)

            // Command Picker
            Picker("Command", selection: $selectedCommand) {
                ForEach(BrowserCommand.allCases, id: \.self) { cmd in
                    Label(cmd.displayName, systemImage: cmd.icon)
                        .tag(cmd)
                }
            }
            .pickerStyle(.menu)

            // Command-specific inputs
            switch selectedCommand {
            case .open:
                TextField("URL", text: $urlInput)
                    .textFieldStyle(.roundedBorder)

            case .click, .hover, .fill, .select, .check, .uncheck:
                TextField("CSS Selector (e.g., #button, .class, @e1)", text: $selectorInput)
                    .textFieldStyle(.roundedBorder)

                if selectedCommand == .fill || selectedCommand == .select {
                    TextField("Value", text: $valueInput)
                        .textFieldStyle(.roundedBorder)
                }

            case .type:
                TextField("Text to type", text: $valueInput)
                    .textFieldStyle(.roundedBorder)

            case .scroll:
                HStack {
                    Picker("Direction", selection: $valueInput) {
                        Text("Down").tag("down")
                        Text("Up").tag("up")
                    }
                    .pickerStyle(.segmented)
                }

            default:
                Text(selectedCommand.description)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            // Execute Button
            Button(action: executeCommand) {
                HStack {
                    Image(systemName: "play.fill")
                    Text("Execute")
                }
                .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(browserService.isRunning || !browserService.isInstalled)
        }
    }

    // MARK: - Quick Actions Section

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Quick Actions", systemImage: "bolt.fill")
                .font(.headline)

            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                QuickActionButton(icon: "camera.viewfinder", label: "Screenshot") {
                    Task { try? await browserService.screenshot() }
                }
                .disabled(!browserService.isInstalled)

                QuickActionButton(icon: "list.bullet.rectangle", label: "Snapshot") {
                    Task { try? await browserService.snapshot() }
                }
                .disabled(!browserService.isInstalled)

                QuickActionButton(icon: "chevron.backward", label: "Back") {
                    Task { try? await browserService.back() }
                }
                .disabled(!browserService.isInstalled)

                QuickActionButton(icon: "chevron.forward", label: "Forward") {
                    Task { try? await browserService.forward() }
                }
                .disabled(!browserService.isInstalled)

                QuickActionButton(icon: "arrow.clockwise", label: "Reload") {
                    Task { try? await browserService.reload() }
                }
                .disabled(!browserService.isInstalled)

                QuickActionButton(icon: "arrow.down", label: "Scroll") {
                    Task { try? await browserService.scroll() }
                }
                .disabled(!browserService.isInstalled)
            }
        }
    }

    // MARK: - Raw Command Section

    private var rawCommandSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Raw Command", systemImage: "terminal")
                .font(.headline)

            HStack {
                TextField("e.g., click #submit", text: $commandInput)
                    .textFieldStyle(.roundedBorder)
                    .onSubmit {
                        executeRawCommand()
                    }

                Button(action: executeRawCommand) {
                    Image(systemName: "paperplane.fill")
                }
                .buttonStyle(.borderedProminent)
                .disabled(commandInput.isEmpty || browserService.isRunning || !browserService.isInstalled)
            }

            Text("Supports: open, click, type, fill, select, snapshot, screenshot, pdf, back, forward, reload, scroll, hover, close")
                .font(.caption2)
                .foregroundColor(.secondary)
        }
    }

    // MARK: - Output Panel

    private var outputPanel: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Output")
                    .font(.headline)

                Spacer()

                if !browserService.lastOutput.isEmpty {
                    Button("Copy") {
                        NSPasteboard.general.clearContents()
                        NSPasteboard.general.setString(browserService.lastOutput, forType: .string)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)

                    Button("Clear") {
                        browserService.lastOutput = ""
                        browserService.accessibilitySnapshot = ""
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
            .padding()

            Divider()

            // Output Content
            if browserService.isRunning {
                Spacer()
                ProgressView("Executing...")
                Spacer()
            } else if let error = browserService.lastError {
                ScrollView {
                    VStack(spacing: 12) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.largeTitle)
                            .foregroundColor(.red)

                        Text("Error")
                            .font(.headline)

                        Text(error)
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(.red)
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.red.opacity(0.1))
                            )
                    }
                    .padding()
                }
            } else if !browserService.lastOutput.isEmpty {
                ScrollView {
                    Text(browserService.lastOutput)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding()
                        .textSelection(.enabled)
                }
            } else {
                Spacer()
                VStack(spacing: 12) {
                    Image(systemName: "globe.badge.chevron.backward")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)

                    Text("No Output Yet")
                        .font(.headline)
                        .foregroundColor(.secondary)

                    Text("Execute a browser command to see results")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
            }

            Divider()

            // Command History
            VStack(alignment: .leading, spacing: 8) {
                Text("History")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .padding(.horizontal)
                    .padding(.top, 8)

                if browserService.commandHistory.isEmpty {
                    Text("No commands executed yet")
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                } else {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(browserService.commandHistory.prefix(10)) { item in
                                HistoryChip(item: item)
                            }
                        }
                        .padding(.horizontal)
                        .padding(.bottom, 8)
                    }
                }
            }
            .background(Color(NSColor.controlBackgroundColor))
        }
    }

    // MARK: - Actions

    private func executeCommand() {
        Task {
            do {
                switch selectedCommand {
                case .open:
                    _ = try await browserService.open(url: urlInput)
                case .click:
                    _ = try await browserService.click(selector: selectorInput)
                case .type:
                    _ = try await browserService.type(text: valueInput)
                case .fill:
                    _ = try await browserService.fill(selector: selectorInput, value: valueInput)
                case .snapshot:
                    _ = try await browserService.snapshot()
                case .screenshot:
                    _ = try await browserService.screenshot()
                case .back:
                    _ = try await browserService.back()
                case .forward:
                    _ = try await browserService.forward()
                case .reload:
                    _ = try await browserService.reload()
                case .scroll:
                    _ = try await browserService.scroll(direction: valueInput.isEmpty ? "down" : valueInput)
                case .hover:
                    _ = try await browserService.execute(command: .hover, arguments: [selectorInput])
                case .close:
                    _ = try await browserService.close()
                case .pdf:
                    _ = try await browserService.execute(command: .pdf, arguments: [])
                case .select:
                    _ = try await browserService.execute(command: .select, arguments: [selectorInput, valueInput])
                case .check:
                    _ = try await browserService.execute(command: .check, arguments: [selectorInput])
                case .uncheck:
                    _ = try await browserService.execute(command: .uncheck, arguments: [selectorInput])
                }
            } catch {
                print("Command error: \(error)")
            }
        }
    }

    private func executeRawCommand() {
        guard !commandInput.isEmpty else { return }
        Task {
            try? await browserService.executeRaw(command: commandInput)
            commandInput = ""
        }
    }
}

// MARK: - Supporting Views

struct QuickActionButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                Text(label)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
        }
        .buttonStyle(.bordered)
    }
}

struct HistoryChip: View {
    let item: BrowserService.CommandHistoryItem

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(item.success ? Color.green : Color.red)
                .frame(width: 6, height: 6)

            Text(item.command)
                .font(.caption)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color(NSColor.controlBackgroundColor))
        )
    }
}
