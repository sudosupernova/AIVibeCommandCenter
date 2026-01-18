import Foundation
import Speech
import AVFoundation

// MARK: - Voice Command

struct VoiceCommand: Identifiable {
    let id: UUID
    let transcript: String
    let confidence: Float
    let timestamp: Date
    var intent: VoiceIntent?
    var parameters: [String: String]

    init(
        id: UUID = UUID(),
        transcript: String,
        confidence: Float = 0,
        intent: VoiceIntent? = nil,
        parameters: [String: String] = [:]
    ) {
        self.id = id
        self.transcript = transcript
        self.confidence = confidence
        self.timestamp = Date()
        self.intent = intent
        self.parameters = parameters
    }
}

// MARK: - Voice Intent

enum VoiceIntent: String, CaseIterable {
    case createProject = "create_project"
    case startProject = "start_project"
    case stopProject = "stop_project"
    case showDashboard = "show_dashboard"
    case showProjects = "show_projects"
    case runAgent = "run_agent"
    case statusUpdate = "status_update"
    case help = "help"
    case unknown = "unknown"

    var patterns: [String] {
        switch self {
        case .createProject:
            return [
                "create a new project",
                "new project",
                "start a new project",
                "create project"
            ]
        case .startProject:
            return [
                "start project",
                "run project",
                "begin project",
                "execute project"
            ]
        case .stopProject:
            return [
                "stop project",
                "pause project",
                "halt project",
                "cancel project"
            ]
        case .showDashboard:
            return [
                "show dashboard",
                "open dashboard",
                "go to dashboard",
                "dashboard"
            ]
        case .showProjects:
            return [
                "show projects",
                "list projects",
                "view projects",
                "projects"
            ]
        case .runAgent:
            return [
                "run agent",
                "start agent",
                "execute agent",
                "run the"
            ]
        case .statusUpdate:
            return [
                "what's the status",
                "status update",
                "how are things going",
                "progress update"
            ]
        case .help:
            return [
                "help",
                "what can you do",
                "commands",
                "how do i"
            ]
        case .unknown:
            return []
        }
    }
}

// MARK: - Voice Service State

enum VoiceServiceState {
    case idle
    case listening
    case processing
    case speaking
    case error(String)
}

// MARK: - Voice Service

@MainActor
class VoiceService: NSObject, ObservableObject {
    static let shared = VoiceService()

    // MARK: - Published State

    @Published var state: VoiceServiceState = .idle
    @Published var isListening: Bool = false
    @Published var isSpeaking: Bool = false
    @Published var lastTranscript: String = ""
    @Published var recentCommands: [VoiceCommand] = []
    @Published var isWakeWordEnabled: Bool = false
    @Published var wakeWord: String = "Hey Factory"

    // MARK: - Speech Recognition

    private var speechRecognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    // MARK: - Speech Synthesis

    private let synthesizer = AVSpeechSynthesizer()
    @Published var voiceRate: Float = 0.5
    @Published var voicePitch: Float = 1.0
    @Published var selectedVoice: String = "com.apple.voice.compact.en-US.Samantha"

    // MARK: - Authorization

    @Published var speechRecognitionAuthorized: Bool = false
    @Published var microphoneAuthorized: Bool = false

    // MARK: - Callbacks

    var onCommandRecognized: ((VoiceCommand) -> Void)?

    // MARK: - Initialization

    override init() {
        super.init()
        speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
        synthesizer.delegate = self
    }

    // MARK: - Authorization

    func requestAuthorization() async -> Bool {
        // Request speech recognition authorization
        let speechStatus = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        speechRecognitionAuthorized = speechStatus == .authorized

        // Request microphone authorization
        let micStatus = await AVAudioApplication.requestRecordPermission()
        microphoneAuthorized = micStatus

        return speechRecognitionAuthorized && microphoneAuthorized
    }

    // MARK: - Speech Recognition

    func startListening() async throws {
        guard speechRecognitionAuthorized && microphoneAuthorized else {
            throw VoiceServiceError.notAuthorized
        }

        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw VoiceServiceError.recognizerNotAvailable
        }

        // Cancel any existing task
        recognitionTask?.cancel()
        recognitionTask = nil

        // Note: On macOS, we don't need AVAudioSession configuration
        // The audio engine handles audio input directly

        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw VoiceServiceError.requestCreationFailed
        }

        recognitionRequest.shouldReportPartialResults = true

        // Set up audio input
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        isListening = true
        state = .listening

        // Start recognition
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            Task { @MainActor in
                guard let self = self else { return }

                if let result = result {
                    self.lastTranscript = result.bestTranscription.formattedString

                    if result.isFinal {
                        self.processTranscript(result.bestTranscription)
                    }
                }

                if error != nil || result?.isFinal == true {
                    self.stopListening()
                }
            }
        }
    }

    func stopListening() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()

        recognitionRequest = nil
        recognitionTask = nil

        isListening = false
        state = .idle
    }

    func toggleListening() async {
        if isListening {
            stopListening()
        } else {
            do {
                try await startListening()
            } catch {
                state = .error(error.localizedDescription)
            }
        }
    }

    // MARK: - Transcript Processing

    private func processTranscript(_ transcription: SFTranscription) {
        state = .processing

        let transcript = transcription.formattedString.lowercased()
        var command = VoiceCommand(
            transcript: transcription.formattedString,
            confidence: transcription.segments.first?.confidence ?? 0
        )

        // Check for wake word if enabled
        if isWakeWordEnabled {
            guard transcript.contains(wakeWord.lowercased()) else {
                state = .idle
                return
            }
        }

        // Parse intent
        command.intent = parseIntent(from: transcript)
        command.parameters = parseParameters(from: transcript, intent: command.intent)

        // Store command
        recentCommands.insert(command, at: 0)
        if recentCommands.count > 50 {
            recentCommands.removeLast()
        }

        // Notify
        onCommandRecognized?(command)

        state = .idle
    }

    private func parseIntent(from transcript: String) -> VoiceIntent {
        for intent in VoiceIntent.allCases {
            for pattern in intent.patterns {
                if transcript.contains(pattern) {
                    return intent
                }
            }
        }
        return .unknown
    }

    private func parseParameters(from transcript: String, intent: VoiceIntent?) -> [String: String] {
        var params: [String: String] = [:]

        // Extract project name if present
        if let range = transcript.range(of: "called ") {
            let afterCalled = transcript[range.upperBound...]
            let projectName = afterCalled.prefix(while: { !$0.isWhitespace || $0 == " " })
                .split(separator: " ").first.map(String.init) ?? ""
            if !projectName.isEmpty {
                params["projectName"] = projectName
            }
        }

        // Extract agent type if present
        for agentType in AgentType.allCases {
            if transcript.contains(agentType.rawValue) || transcript.contains(agentType.displayName.lowercased()) {
                params["agentType"] = agentType.rawValue
                break
            }
        }

        return params
    }

    // MARK: - Speech Synthesis

    func speak(_ text: String, completion: (() -> Void)? = nil) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.rate = voiceRate
        utterance.pitchMultiplier = voicePitch

        if let voice = AVSpeechSynthesisVoice(identifier: selectedVoice) {
            utterance.voice = voice
        }

        isSpeaking = true
        state = .speaking

        synthesizer.speak(utterance)
    }

    func stopSpeaking() {
        synthesizer.stopSpeaking(at: .immediate)
        isSpeaking = false
        state = .idle
    }

    // MARK: - Convenience Methods

    func announceStatus(_ status: String) {
        speak(status)
    }

    func announceProjectCreated(_ name: String) {
        speak("Project \(name) has been created and is ready.")
    }

    func announceAgentStarted(_ agentType: AgentType) {
        speak("\(agentType.displayName) has started working.")
    }

    func announceTaskCompleted(_ task: String) {
        speak("Task completed: \(task)")
    }

    func announceError(_ error: String) {
        speak("Error: \(error)")
    }

    // MARK: - Available Voices

    static var availableVoices: [AVSpeechSynthesisVoice] {
        AVSpeechSynthesisVoice.speechVoices().filter { $0.language.starts(with: "en") }
    }
}

// MARK: - AVSpeechSynthesizerDelegate

extension VoiceService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.state = .idle
        }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
            self.state = .idle
        }
    }
}

// MARK: - Errors

enum VoiceServiceError: Error, LocalizedError {
    case notAuthorized
    case recognizerNotAvailable
    case requestCreationFailed
    case audioEngineError(String)

    var errorDescription: String? {
        switch self {
        case .notAuthorized:
            return "Speech recognition or microphone access not authorized"
        case .recognizerNotAvailable:
            return "Speech recognizer is not available"
        case .requestCreationFailed:
            return "Failed to create speech recognition request"
        case .audioEngineError(let msg):
            return "Audio engine error: \(msg)"
        }
    }
}

// MARK: - Voice Command Handler

@MainActor
class VoiceCommandHandler: ObservableObject {
    static let shared = VoiceCommandHandler()

    private let voiceService = VoiceService.shared
    private let orchestrator = AgentOrchestrator.shared

    @Published var lastHandledCommand: VoiceCommand?

    private init() {
        voiceService.onCommandRecognized = { [weak self] command in
            Task { @MainActor in
                await self?.handleCommand(command)
            }
        }
    }

    func handleCommand(_ command: VoiceCommand) async {
        lastHandledCommand = command

        guard let intent = command.intent else {
            voiceService.speak("I didn't understand that. Try saying 'help' for available commands.")
            return
        }

        switch intent {
        case .createProject:
            if let name = command.parameters["projectName"] {
                _ = await orchestrator.createProject(
                    name: name,
                    description: "Created via voice command",
                    type: .other
                )
                voiceService.announceProjectCreated(name)
            } else {
                voiceService.speak("What would you like to name the project?")
            }

        case .startProject:
            voiceService.speak("Starting project. The lead agent is now working.")

        case .stopProject:
            voiceService.speak("Stopping the current project.")

        case .showDashboard:
            voiceService.speak("Opening the dashboard.")
            // Navigation would be handled by the view

        case .showProjects:
            let count = orchestrator.totalProjectCount
            voiceService.speak("You have \(count) projects. \(orchestrator.activeProjectCount) are currently active.")

        case .runAgent:
            if let agentTypeStr = command.parameters["agentType"],
               let agentType = AgentType(rawValue: agentTypeStr) {
                voiceService.announceAgentStarted(agentType)
            } else {
                voiceService.speak("Which agent would you like to run? You can say lead, QA, security, devops, or documentation.")
            }

        case .statusUpdate:
            let active = orchestrator.activeProjectCount
            let agents = orchestrator.runningAgentCount
            voiceService.speak("You have \(active) active projects with \(agents) agents running.")

        case .help:
            voiceService.speak("You can say: create a new project, show projects, run an agent, or ask for a status update.")

        case .unknown:
            voiceService.speak("I didn't understand that command. Say 'help' for available commands.")
        }
    }
}

// MARK: - Voice Control View

import SwiftUI

struct VoiceControlView: View {
    @ObservedObject var voiceService = VoiceService.shared
    @State private var showingSettings = false

    var body: some View {
        HStack(spacing: 12) {
            // Microphone button
            Button(action: {
                Task {
                    await voiceService.toggleListening()
                }
            }) {
                ZStack {
                    Circle()
                        .fill(voiceService.isListening ? Color.red : Color.blue)
                        .frame(width: 44, height: 44)

                    Image(systemName: voiceService.isListening ? "mic.fill" : "mic")
                        .foregroundColor(.white)
                        .font(.title3)

                    if voiceService.isListening {
                        Circle()
                            .stroke(Color.red.opacity(0.5), lineWidth: 2)
                            .frame(width: 52, height: 52)
                            .scaleEffect(voiceService.isListening ? 1.2 : 1.0)
                            .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: voiceService.isListening)
                    }
                }
            }
            .buttonStyle(.plain)

            // Status
            VStack(alignment: .leading, spacing: 2) {
                Text(statusText)
                    .font(.subheadline)
                    .fontWeight(.medium)

                if !voiceService.lastTranscript.isEmpty && voiceService.isListening {
                    Text(voiceService.lastTranscript)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer()

            // Settings
            Button(action: { showingSettings = true }) {
                Image(systemName: "gearshape")
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(NSColor.controlBackgroundColor))
        )
        .sheet(isPresented: $showingSettings) {
            VoiceSettingsView(isPresented: $showingSettings)
        }
        .task {
            _ = await voiceService.requestAuthorization()
        }
    }

    private var statusText: String {
        switch voiceService.state {
        case .idle:
            return "Voice Control Ready"
        case .listening:
            return "Listening..."
        case .processing:
            return "Processing..."
        case .speaking:
            return "Speaking..."
        case .error(let msg):
            return "Error: \(msg)"
        }
    }
}

// MARK: - Voice Settings View

struct VoiceSettingsView: View {
    @Binding var isPresented: Bool
    @ObservedObject var voiceService = VoiceService.shared

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Voice Settings")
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

            Form {
                Section("Wake Word") {
                    Toggle("Enable Wake Word", isOn: $voiceService.isWakeWordEnabled)
                    TextField("Wake Word", text: $voiceService.wakeWord)
                        .disabled(!voiceService.isWakeWordEnabled)
                }

                Section("Speech Output") {
                    HStack {
                        Text("Speed")
                        Slider(value: $voiceService.voiceRate, in: 0.1...1.0)
                        Text(String(format: "%.1f", voiceService.voiceRate))
                            .frame(width: 30)
                    }

                    HStack {
                        Text("Pitch")
                        Slider(value: $voiceService.voicePitch, in: 0.5...2.0)
                        Text(String(format: "%.1f", voiceService.voicePitch))
                            .frame(width: 30)
                    }

                    Button("Test Voice") {
                        voiceService.speak("Hello! I am the AI Software Factory voice assistant.")
                    }
                }

                Section("Permissions") {
                    HStack {
                        Text("Speech Recognition")
                        Spacer()
                        Image(systemName: voiceService.speechRecognitionAuthorized ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(voiceService.speechRecognitionAuthorized ? .green : .red)
                    }

                    HStack {
                        Text("Microphone")
                        Spacer()
                        Image(systemName: voiceService.microphoneAuthorized ? "checkmark.circle.fill" : "xmark.circle.fill")
                            .foregroundColor(voiceService.microphoneAuthorized ? .green : .red)
                    }

                    Button("Request Permissions") {
                        Task {
                            _ = await voiceService.requestAuthorization()
                        }
                    }
                }
            }
            .formStyle(.grouped)
        }
        .frame(width: 400, height: 450)
    }
}
