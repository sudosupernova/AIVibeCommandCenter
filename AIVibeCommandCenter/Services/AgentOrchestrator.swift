import Foundation
import AppKit

// MARK: - Orchestrator State

enum OrchestratorState {
    case idle
    case running
    case paused
    case stopping
}

// MARK: - Agent Session

struct AgentSession: Identifiable {
    let id: UUID
    let agentType: AgentType
    let projectId: UUID
    var terminalSessionId: String?
    var processId: Int32?
    var startedAt: Date
    var lastActivityAt: Date
    var iterationCount: Int
    var maxIterations: Int
    var isCompleted: Bool
    var output: [String]

    init(
        id: UUID = UUID(),
        agentType: AgentType,
        projectId: UUID,
        maxIterations: Int = 50
    ) {
        self.id = id
        self.agentType = agentType
        self.projectId = projectId
        self.startedAt = Date()
        self.lastActivityAt = Date()
        self.iterationCount = 0
        self.maxIterations = maxIterations
        self.isCompleted = false
        self.output = []
    }
}

// MARK: - Agent Orchestrator

@MainActor
class AgentOrchestrator: ObservableObject {
    static let shared = AgentOrchestrator()

    // MARK: - Published State

    @Published var state: OrchestratorState = .idle
    @Published var activeSessions: [AgentSession] = []
    @Published var projects: [Project] = []
    @Published var recentActivities: [AgentActivity] = []
    @Published var taskQueue: TaskQueue = TaskQueue()

    // MARK: - Configuration

    var maxConcurrentProjects: Int = 10
    var maxConcurrentAgentsPerProject: Int = 3

    // MARK: - Services

    private let terminalLauncher = TerminalLauncher()
    private let database = DatabaseService.shared
    private let agentRegistry = AgentRegistry.shared

    // MARK: - Initialization

    private init() {
        Task {
            await loadProjects()
            await loadRecentActivities()
        }
    }

    // MARK: - Project Management

    func loadProjects() async {
        do {
            projects = try database.loadAllProjects()
        } catch {
            print("Failed to load projects: \(error)")
            projects = []
        }
    }

    func createProject(
        name: String,
        description: String,
        type: ProjectType,
        priority: ProjectPriority = .normal,
        requirements: String? = nil,
        workingDirectory: String? = nil
    ) async -> Project {
        var project = Project(
            name: name,
            description: description,
            projectType: type,
            priority: priority,
            workingDirectory: workingDirectory,
            requirements: requirements
        )

        // Assign default agents based on project type
        project.assignAgent(AgentType.lead)

        do {
            try database.saveProject(project)
            projects.insert(project, at: 0)
            logActivity(.lead, projectId: project.id, action: "Project created", details: name)
        } catch {
            print("Failed to save project: \(error)")
        }

        return project
    }

    func updateProject(_ project: Project) async {
        do {
            try database.saveProject(project)
            if let index = projects.firstIndex(where: { $0.id == project.id }) {
                projects[index] = project
            }
        } catch {
            print("Failed to update project: \(error)")
        }
    }

    func deleteProject(_ projectId: UUID) async {
        do {
            // Stop any running agents for this project
            await stopAgentsForProject(projectId)

            try database.deleteProject(projectId)
            projects.removeAll { $0.id == projectId }
        } catch {
            print("Failed to delete project: \(error)")
        }
    }

    // MARK: - Project Execution

    func startProject(_ projectId: UUID) async {
        guard let index = projects.firstIndex(where: { $0.id == projectId }) else { return }

        var project = projects[index]
        guard project.transitionTo(.active) else {
            print("Cannot start project - invalid state transition")
            return
        }

        await updateProject(project)
        logActivity(.lead, projectId: projectId, action: "Project started")

        // Start the lead agent
        await startLeadAgent(for: project)
    }

    func pauseProject(_ projectId: UUID) async {
        guard let index = projects.firstIndex(where: { $0.id == projectId }) else { return }

        var project = projects[index]
        guard project.transitionTo(.paused) else { return }

        await updateProject(project)
        await stopAgentsForProject(projectId)
        logActivity(.lead, projectId: projectId, action: "Project paused")
    }

    func resumeProject(_ projectId: UUID) async {
        guard let index = projects.firstIndex(where: { $0.id == projectId }) else { return }

        var project = projects[index]
        guard project.transitionTo(.active) else { return }

        await updateProject(project)
        logActivity(.lead, projectId: projectId, action: "Project resumed")

        await startLeadAgent(for: project)
    }

    func completeProject(_ projectId: UUID) async {
        guard let index = projects.firstIndex(where: { $0.id == projectId }) else { return }

        var project = projects[index]
        guard project.transitionTo(.completed) else { return }

        project.progress = 1.0
        await updateProject(project)
        await stopAgentsForProject(projectId)
        logActivity(.lead, projectId: projectId, action: "Project completed")
    }

    // MARK: - Agent Management

    private func startLeadAgent(for project: Project) async {
        guard let agent = agentRegistry.agent(for: .lead) else { return }

        // Build the command for the Lead Agent
        let command = buildAgentCommand(
            agent: agent,
            project: project,
            goal: project.requirements ?? "Implement the project: \(project.name). \(project.description)"
        )

        // Launch in Ghostty terminal
        do {
            try await terminalLauncher.launchInGhostty(command: command)

            let session = AgentSession(
                agentType: .lead,
                projectId: project.id,
                maxIterations: agent.type.defaultMaxIterations
            )
            activeSessions.append(session)

            logActivity(.lead, projectId: project.id, action: "Lead agent started")
        } catch {
            print("Failed to start lead agent: \(error)")
            logActivity(.lead, projectId: project.id, action: "Failed to start", details: error.localizedDescription)
        }
    }

    func spawnAgent(_ agentType: AgentType, for projectId: UUID, task: String) async {
        guard let project = projects.first(where: { $0.id == projectId }),
              let agent = agentRegistry.agent(for: agentType) else { return }

        let command = buildAgentCommand(
            agent: agent,
            project: project,
            goal: task
        )

        // For non-lead agents, we could use API mode (headless)
        // For now, launching in terminal for visibility
        if agent.executionMode == .terminal {
            do {
                try await terminalLauncher.launchInGhostty(command: command)

                let session = AgentSession(
                    agentType: agentType,
                    projectId: projectId,
                    maxIterations: agent.type.defaultMaxIterations
                )
                activeSessions.append(session)

                logActivity(agentType, projectId: projectId, action: "\(agentType.shortName) agent started")
            } catch {
                print("Failed to spawn agent: \(error)")
            }
        } else {
            // API mode would go here - for future implementation
            logActivity(agentType, projectId: projectId, action: "\(agentType.shortName) agent (API mode) - not yet implemented")
        }
    }

    private func buildAgentCommand(agent: Agent, project: Project, goal: String) -> String {
        let workDir = project.workingDirectory ?? "~"
        let maxIterations = agent.type.defaultMaxIterations

        // Build the ralph-loop command
        let escapedGoal = goal.replacingOccurrences(of: "\"", with: "\\\"")
        let prompt = "\(escapedGoal) Output <promise>DONE</promise> when complete."

        return """
        cd \(workDir) && claude --dangerously-skip-permissions "\(prompt)"
        """
    }

    func stopAgentsForProject(_ projectId: UUID) async {
        let sessionsToStop = activeSessions.filter { $0.projectId == projectId }

        for session in sessionsToStop {
            await stopSession(session.id)
        }
    }

    func stopSession(_ sessionId: UUID) async {
        guard let index = activeSessions.firstIndex(where: { $0.id == sessionId }) else { return }

        var session = activeSessions[index]
        session.isCompleted = true
        activeSessions.remove(at: index)

        logActivity(session.agentType, projectId: session.projectId, action: "Agent stopped")
    }

    // MARK: - Task Management

    func addTask(_ task: AgentTask) {
        taskQueue.enqueue(task)
        database.log(.info, message: "Task queued: \(task.title)", projectId: task.projectId)
    }

    func processNextTask() async {
        guard let task = taskQueue.dequeue() else { return }

        // Spawn the appropriate agent for this task
        if let agentType = task.assignedAgent {
            await spawnAgent(agentType, for: task.projectId, task: task.description)
        }
    }

    // MARK: - Activity Logging

    func logActivity(_ agentType: AgentType, projectId: UUID, action: String, details: String? = nil) {
        let activity = AgentActivity(
            agentType: agentType,
            projectId: projectId,
            action: action,
            details: details
        )

        recentActivities.insert(activity, at: 0)
        if recentActivities.count > 100 {
            recentActivities.removeLast()
        }

        database.logActivity(activity)
    }

    func loadRecentActivities() async {
        database.loadRecentActivities(limit: 50)
        recentActivities = database.recentActivities
    }

    // MARK: - Statistics

    var activeProjectCount: Int {
        projects.filter { $0.status == .active }.count
    }

    var queuedProjectCount: Int {
        projects.filter { $0.status == .queued }.count
    }

    var completedProjectCount: Int {
        projects.filter { $0.status == .completed }.count
    }

    var totalProjectCount: Int {
        projects.count
    }

    var runningAgentCount: Int {
        activeSessions.count
    }

    // MARK: - Convenience Methods

    func projectsFiltered(by status: ProjectStatus?) -> [Project] {
        if let status = status {
            return projects.filter { $0.status == status }
        }
        return projects
    }

    func projectsSorted(by keyPath: KeyPath<Project, Date>, ascending: Bool = false) -> [Project] {
        projects.sorted { p1, p2 in
            ascending ? p1[keyPath: keyPath] < p2[keyPath: keyPath] : p1[keyPath: keyPath] > p2[keyPath: keyPath]
        }
    }
}

// MARK: - Project Scheduler

@MainActor
class ProjectScheduler: ObservableObject {
    static let shared = ProjectScheduler()

    @Published var isRunning: Bool = false
    @Published var processedCount: Int = 0

    private var timer: Timer?
    private let orchestrator = AgentOrchestrator.shared

    private init() {}

    func start(interval: TimeInterval = 5.0) {
        guard !isRunning else { return }

        isRunning = true
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                await self?.tick()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        isRunning = false
    }

    private func tick() async {
        // Check for queued projects that can be started
        let queuedProjects = orchestrator.projects.filter { $0.status == .queued }
        let activeCount = orchestrator.activeProjectCount

        // Start projects up to the limit
        let availableSlots = orchestrator.maxConcurrentProjects - activeCount
        let projectsToStart = queuedProjects
            .sorted { $0.priority > $1.priority }
            .prefix(max(0, availableSlots))

        for project in projectsToStart {
            await orchestrator.startProject(project.id)
            processedCount += 1
        }

        // Process pending tasks
        await orchestrator.processNextTask()
    }
}

// MARK: - Resource Monitor

@MainActor
class ResourceMonitor: ObservableObject {
    static let shared = ResourceMonitor()

    @Published var cpuUsage: Double = 0.0
    @Published var memoryUsage: Double = 0.0
    @Published var activeTerminals: Int = 0

    private var timer: Timer?

    private init() {}

    func startMonitoring(interval: TimeInterval = 2.0) {
        timer = Timer.scheduledTimer(withTimeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.updateMetrics()
            }
        }
    }

    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }

    private func updateMetrics() {
        // Get CPU usage (simplified)
        cpuUsage = getSystemCPUUsage()

        // Get memory usage
        memoryUsage = getSystemMemoryUsage()

        // Count active terminals
        activeTerminals = AgentOrchestrator.shared.activeSessions.count
    }

    private func getSystemCPUUsage() -> Double {
        // Simplified CPU usage estimation
        var loadAvg: [Double] = [0, 0, 0]
        getloadavg(&loadAvg, 3)
        return min(100, loadAvg[0] * 100 / Double(ProcessInfo.processInfo.processorCount))
    }

    private func getSystemMemoryUsage() -> Double {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64>.size / MemoryLayout<integer_t>.size)

        let result = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count)
            }
        }

        guard result == KERN_SUCCESS else { return 0 }

        let pageSize = UInt64(vm_kernel_page_size)
        let totalMemory = ProcessInfo.processInfo.physicalMemory
        let freeMemory = UInt64(stats.free_count) * pageSize
        let usedMemory = totalMemory - freeMemory

        return Double(usedMemory) / Double(totalMemory) * 100
    }
}
