import Foundation

// MARK: - Agent Execution Request

struct AgentExecutionRequest: Identifiable {
    let id: UUID
    let agentType: AgentType
    let projectId: UUID
    var goal: String
    var context: String?
    var maxIterations: Int
    var workingDirectory: String?
    var priority: TaskPriority

    init(
        id: UUID = UUID(),
        agentType: AgentType,
        projectId: UUID,
        goal: String,
        context: String? = nil,
        maxIterations: Int? = nil,
        workingDirectory: String? = nil,
        priority: TaskPriority = .normal
    ) {
        self.id = id
        self.agentType = agentType
        self.projectId = projectId
        self.goal = goal
        self.context = context
        self.maxIterations = maxIterations ?? agentType.defaultMaxIterations
        self.workingDirectory = workingDirectory
        self.priority = priority
    }
}

// MARK: - Agent Execution Result

struct AgentExecutionResult: Identifiable {
    let id: UUID
    let requestId: UUID
    let agentType: AgentType
    let projectId: UUID
    var status: AgentExecutionStatus
    var output: String?
    var error: String?
    var iterationsUsed: Int
    var startedAt: Date
    var completedAt: Date?
    var terminalSessionId: UUID?

    init(request: AgentExecutionRequest) {
        self.id = UUID()
        self.requestId = request.id
        self.agentType = request.agentType
        self.projectId = request.projectId
        self.status = .pending
        self.iterationsUsed = 0
        self.startedAt = Date()
    }

    var duration: TimeInterval? {
        guard let completed = completedAt else { return nil }
        return completed.timeIntervalSince(startedAt)
    }

    var isSuccess: Bool {
        status == .completed
    }
}

enum AgentExecutionStatus: String {
    case pending = "pending"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
    case timeout = "timeout"
}

// MARK: - Agent Executor

@MainActor
class AgentExecutor: ObservableObject {
    static let shared = AgentExecutor()

    @Published var pendingRequests: [AgentExecutionRequest] = []
    @Published var activeExecutions: [UUID: AgentExecutionResult] = [:]
    @Published var completedResults: [AgentExecutionResult] = []
    @Published var isProcessing: Bool = false

    private let terminalManager = TerminalManager.shared
    private let database = DatabaseService.shared
    private var processingTimer: Timer?

    private init() {}

    // MARK: - Execution Queue

    func enqueue(_ request: AgentExecutionRequest) {
        pendingRequests.append(request)
        pendingRequests.sort { $0.priority > $1.priority }

        // Start processing if not already
        if !isProcessing {
            startProcessing()
        }
    }

    func cancel(_ requestId: UUID) {
        // Remove from pending
        pendingRequests.removeAll { $0.id == requestId }

        // Cancel active execution
        if var result = activeExecutions[requestId] {
            result.status = .cancelled
            result.completedAt = Date()
            activeExecutions.removeValue(forKey: requestId)
            completedResults.insert(result, at: 0)

            // Terminate terminal session if exists
            if let sessionId = result.terminalSessionId {
                Task {
                    await terminalManager.terminateSession(sessionId)
                }
            }
        }
    }

    // MARK: - Processing

    private func startProcessing() {
        guard !isProcessing else { return }
        isProcessing = true

        processingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.processNextRequest()
            }
        }
    }

    private func stopProcessing() {
        processingTimer?.invalidate()
        processingTimer = nil
        isProcessing = false
    }

    private func processNextRequest() {
        // Check if we can run more agents
        let maxConcurrent = 5
        guard activeExecutions.count < maxConcurrent else { return }
        guard !pendingRequests.isEmpty else {
            if activeExecutions.isEmpty {
                stopProcessing()
            }
            return
        }

        // Get next request
        let request = pendingRequests.removeFirst()
        Task {
            await execute(request)
        }
    }

    // MARK: - Execution

    func execute(_ request: AgentExecutionRequest) async {
        var result = AgentExecutionResult(request: request)
        result.status = .running
        activeExecutions[request.id] = result

        // Log activity
        database.logActivity(AgentActivity(
            agentType: request.agentType,
            projectId: request.projectId,
            action: "Started execution",
            details: request.goal.prefix(100).description
        ))

        do {
            // Build the command
            let command = buildAgentCommand(request)

            // Create terminal session
            let session = try await terminalManager.createSession(
                command: command,
                title: "\(request.agentType.displayName) - Project",
                projectId: request.projectId,
                agentType: request.agentType
            )

            result.terminalSessionId = session.id
            activeExecutions[request.id] = result

            // Monitor for completion (simplified - in production would watch terminal output)
            // For now, mark as running and let user monitor
            result.status = .running
            activeExecutions[request.id] = result

        } catch {
            result.status = .failed
            result.error = error.localizedDescription
            result.completedAt = Date()
            activeExecutions.removeValue(forKey: request.id)
            completedResults.insert(result, at: 0)

            database.logActivity(AgentActivity(
                agentType: request.agentType,
                projectId: request.projectId,
                action: "Execution failed",
                details: error.localizedDescription
            ))
        }
    }

    func markCompleted(_ requestId: UUID, success: Bool, output: String? = nil) {
        guard var result = activeExecutions[requestId] else { return }

        result.status = success ? .completed : .failed
        result.output = output
        result.completedAt = Date()

        activeExecutions.removeValue(forKey: requestId)
        completedResults.insert(result, at: 0)

        // Keep completed results limited
        if completedResults.count > 100 {
            completedResults.removeLast()
        }

        database.logActivity(AgentActivity(
            agentType: result.agentType,
            projectId: result.projectId,
            action: success ? "Completed successfully" : "Failed",
            details: output?.prefix(200).description
        ))
    }

    // MARK: - Command Building

    private func buildAgentCommand(_ request: AgentExecutionRequest) -> String {
        let builder = ClaudeCommandBuilder(prompt: buildPrompt(request))
            .withDangerousMode(true)

        if let dir = request.workingDirectory {
            return builder.withWorkingDirectory(dir).build()
        }

        return builder.build()
    }

    private func buildPrompt(_ request: AgentExecutionRequest) -> String {
        var prompt = request.agentType.systemPrompt + "\n\n"
        prompt += "## Current Task\n\n"
        prompt += request.goal + "\n\n"

        if let context = request.context {
            prompt += "## Additional Context\n\n"
            prompt += context + "\n\n"
        }

        prompt += "## Instructions\n\n"
        prompt += "Work autonomously to complete this task. "
        prompt += "Maximum iterations: \(request.maxIterations). "
        prompt += "Output <promise>DONE</promise> when the task is fully complete and verified."

        return prompt
    }

    // MARK: - Convenience Methods

    func executeLeadAgent(
        projectId: UUID,
        goal: String,
        workingDirectory: String? = nil
    ) async {
        let request = AgentExecutionRequest(
            agentType: .lead,
            projectId: projectId,
            goal: goal,
            workingDirectory: workingDirectory,
            priority: .high
        )
        await execute(request)
    }

    func executeQAAgent(
        projectId: UUID,
        goal: String,
        workingDirectory: String? = nil
    ) async {
        let request = AgentExecutionRequest(
            agentType: .qa,
            projectId: projectId,
            goal: goal,
            workingDirectory: workingDirectory
        )
        enqueue(request)
    }

    func executeSecurityAgent(
        projectId: UUID,
        workingDirectory: String? = nil
    ) async {
        let request = AgentExecutionRequest(
            agentType: .security,
            projectId: projectId,
            goal: "Perform a comprehensive security audit of this codebase. Check for OWASP Top 10 vulnerabilities, dependency issues, and security best practices.",
            workingDirectory: workingDirectory
        )
        enqueue(request)
    }

    func executeDocumentationAgent(
        projectId: UUID,
        workingDirectory: String? = nil
    ) async {
        let request = AgentExecutionRequest(
            agentType: .documentation,
            projectId: projectId,
            goal: "Generate comprehensive documentation for this project including README, API docs, and architecture overview.",
            workingDirectory: workingDirectory
        )
        enqueue(request)
    }

    func executeDevOpsAgent(
        projectId: UUID,
        goal: String,
        workingDirectory: String? = nil
    ) async {
        let request = AgentExecutionRequest(
            agentType: .devops,
            projectId: projectId,
            goal: goal,
            workingDirectory: workingDirectory
        )
        enqueue(request)
    }

    // MARK: - Statistics

    var pendingCount: Int { pendingRequests.count }
    var activeCount: Int { activeExecutions.count }
    var completedCount: Int { completedResults.count }

    var successRate: Double {
        guard !completedResults.isEmpty else { return 0 }
        let successes = completedResults.filter { $0.isSuccess }.count
        return Double(successes) / Double(completedResults.count)
    }

    func resultsForProject(_ projectId: UUID) -> [AgentExecutionResult] {
        completedResults.filter { $0.projectId == projectId }
    }

    func activeExecutionsForProject(_ projectId: UUID) -> [AgentExecutionResult] {
        activeExecutions.values.filter { $0.projectId == projectId }
    }
}

// MARK: - Batch Execution

extension AgentExecutor {
    struct BatchExecution: Identifiable {
        let id: UUID
        let projectId: UUID
        var requests: [AgentExecutionRequest]
        var results: [AgentExecutionResult]
        var status: BatchStatus
        var startedAt: Date
        var completedAt: Date?

        enum BatchStatus {
            case pending, running, completed, partialFailure, failed
        }
    }

    func executeBatch(
        projectId: UUID,
        agentTypes: [AgentType],
        goal: String,
        workingDirectory: String? = nil
    ) async -> BatchExecution {
        var batch = BatchExecution(
            id: UUID(),
            projectId: projectId,
            requests: [],
            results: [],
            status: .pending,
            startedAt: Date()
        )

        for agentType in agentTypes {
            let request = AgentExecutionRequest(
                agentType: agentType,
                projectId: projectId,
                goal: goal,
                workingDirectory: workingDirectory
            )
            batch.requests.append(request)
            enqueue(request)
        }

        batch.status = .running
        return batch
    }

    func executeFullPipeline(
        projectId: UUID,
        requirements: String,
        workingDirectory: String
    ) async {
        // 1. Lead Agent implements
        await executeLeadAgent(
            projectId: projectId,
            goal: requirements,
            workingDirectory: workingDirectory
        )

        // 2. QA Agent tests (queued)
        await executeQAAgent(
            projectId: projectId,
            goal: "Write and run comprehensive tests for the implementation. Ensure good coverage and all tests pass.",
            workingDirectory: workingDirectory
        )

        // 3. Security Agent audits (queued)
        await executeSecurityAgent(
            projectId: projectId,
            workingDirectory: workingDirectory
        )

        // 4. Documentation Agent documents (queued)
        await executeDocumentationAgent(
            projectId: projectId,
            workingDirectory: workingDirectory
        )
    }
}
