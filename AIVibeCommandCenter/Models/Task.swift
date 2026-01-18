import Foundation

// MARK: - Task Status

enum TaskStatus: String, Codable, CaseIterable {
    case pending = "pending"
    case queued = "queued"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
    case blocked = "blocked"

    var displayName: String {
        switch self {
        case .pending: return "Pending"
        case .queued: return "Queued"
        case .running: return "Running"
        case .completed: return "Completed"
        case .failed: return "Failed"
        case .cancelled: return "Cancelled"
        case .blocked: return "Blocked"
        }
    }

    var icon: String {
        switch self {
        case .pending: return "circle"
        case .queued: return "clock"
        case .running: return "play.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        case .cancelled: return "minus.circle.fill"
        case .blocked: return "exclamationmark.triangle.fill"
        }
    }

    var color: String {
        switch self {
        case .pending: return "gray"
        case .queued: return "blue"
        case .running: return "orange"
        case .completed: return "green"
        case .failed: return "red"
        case .cancelled: return "gray"
        case .blocked: return "yellow"
        }
    }

    var isTerminal: Bool {
        switch self {
        case .completed, .failed, .cancelled:
            return true
        default:
            return false
        }
    }
}

// MARK: - Task Priority

enum TaskPriority: Int, Codable, CaseIterable, Comparable {
    case low = 0
    case normal = 1
    case high = 2
    case critical = 3

    var displayName: String {
        switch self {
        case .low: return "Low"
        case .normal: return "Normal"
        case .high: return "High"
        case .critical: return "Critical"
        }
    }

    static func < (lhs: TaskPriority, rhs: TaskPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Task Type

enum TaskType: String, Codable, CaseIterable {
    case implementation = "implementation"
    case testing = "testing"
    case security = "security"
    case documentation = "documentation"
    case deployment = "deployment"
    case review = "review"
    case bugfix = "bugfix"
    case refactor = "refactor"

    var displayName: String {
        switch self {
        case .implementation: return "Implementation"
        case .testing: return "Testing"
        case .security: return "Security"
        case .documentation: return "Documentation"
        case .deployment: return "Deployment"
        case .review: return "Review"
        case .bugfix: return "Bug Fix"
        case .refactor: return "Refactor"
        }
    }

    var icon: String {
        switch self {
        case .implementation: return "hammer.fill"
        case .testing: return "checkmark.shield.fill"
        case .security: return "lock.shield.fill"
        case .documentation: return "doc.text.fill"
        case .deployment: return "arrow.up.doc.fill"
        case .review: return "eye.fill"
        case .bugfix: return "ant.fill"
        case .refactor: return "arrow.triangle.2.circlepath"
        }
    }

    var suggestedAgent: AgentType {
        switch self {
        case .implementation, .bugfix, .refactor: return .lead
        case .testing, .review: return .qa
        case .security: return .security
        case .documentation: return .documentation
        case .deployment: return .devops
        }
    }
}

// MARK: - Task Model

struct AgentTask: Identifiable, Codable, Hashable {
    let id: UUID
    var projectId: UUID
    var parentTaskId: UUID?
    var title: String
    var description: String
    var taskType: TaskType
    var status: TaskStatus
    var priority: TaskPriority
    var assignedAgent: AgentType?
    var createdAt: Date
    var updatedAt: Date
    var startedAt: Date?
    var completedAt: Date?
    var estimatedIterations: Int
    var actualIterations: Int
    var dependencies: [UUID]
    var output: String?
    var errorMessage: String?
    var metadata: [String: String]

    init(
        id: UUID = UUID(),
        projectId: UUID,
        parentTaskId: UUID? = nil,
        title: String,
        description: String = "",
        taskType: TaskType = .implementation,
        status: TaskStatus = .pending,
        priority: TaskPriority = .normal,
        assignedAgent: AgentType? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        startedAt: Date? = nil,
        completedAt: Date? = nil,
        estimatedIterations: Int = 10,
        actualIterations: Int = 0,
        dependencies: [UUID] = [],
        output: String? = nil,
        errorMessage: String? = nil,
        metadata: [String: String] = [:]
    ) {
        self.id = id
        self.projectId = projectId
        self.parentTaskId = parentTaskId
        self.title = title
        self.description = description
        self.taskType = taskType
        self.status = status
        self.priority = priority
        self.assignedAgent = assignedAgent ?? taskType.suggestedAgent
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.estimatedIterations = estimatedIterations
        self.actualIterations = actualIterations
        self.dependencies = dependencies
        self.output = output
        self.errorMessage = errorMessage
        self.metadata = metadata
    }

    // MARK: - State Management

    mutating func start() {
        guard status == .pending || status == .queued else { return }
        status = .running
        startedAt = Date()
        updatedAt = Date()
    }

    mutating func complete(output: String? = nil) {
        status = .completed
        completedAt = Date()
        updatedAt = Date()
        self.output = output
    }

    mutating func fail(error: String) {
        status = .failed
        completedAt = Date()
        updatedAt = Date()
        errorMessage = error
    }

    mutating func cancel() {
        guard !status.isTerminal else { return }
        status = .cancelled
        completedAt = Date()
        updatedAt = Date()
    }

    mutating func block(reason: String) {
        status = .blocked
        updatedAt = Date()
        errorMessage = reason
    }

    mutating func incrementIteration() {
        actualIterations += 1
        updatedAt = Date()
    }

    // MARK: - Computed Properties

    var isBlocked: Bool {
        status == .blocked
    }

    var isRunning: Bool {
        status == .running
    }

    var isComplete: Bool {
        status == .completed
    }

    var duration: TimeInterval? {
        guard let start = startedAt else { return nil }
        let end = completedAt ?? Date()
        return end.timeIntervalSince(start)
    }

    var progress: Double {
        guard estimatedIterations > 0 else { return 0 }
        return min(1.0, Double(actualIterations) / Double(estimatedIterations))
    }

    var hasSubtasks: Bool {
        parentTaskId == nil
    }
}

// MARK: - Task Queue

class TaskQueue: ObservableObject {
    @Published var tasks: [AgentTask] = []

    func enqueue(_ task: AgentTask) {
        var newTask = task
        newTask.status = .queued
        tasks.append(newTask)
        sortByPriority()
    }

    func dequeue() -> AgentTask? {
        guard let index = tasks.firstIndex(where: { $0.status == .queued }) else {
            return nil
        }
        var task = tasks[index]
        task.start()
        tasks[index] = task
        return task
    }

    func tasksForProject(_ projectId: UUID) -> [AgentTask] {
        tasks.filter { $0.projectId == projectId }
    }

    func tasksForAgent(_ agentType: AgentType) -> [AgentTask] {
        tasks.filter { $0.assignedAgent == agentType }
    }

    func pendingTasks() -> [AgentTask] {
        tasks.filter { $0.status == .queued || $0.status == .pending }
    }

    func runningTasks() -> [AgentTask] {
        tasks.filter { $0.status == .running }
    }

    func updateTask(_ task: AgentTask) {
        if let index = tasks.firstIndex(where: { $0.id == task.id }) {
            tasks[index] = task
        }
    }

    func removeTask(_ taskId: UUID) {
        tasks.removeAll { $0.id == taskId }
    }

    private func sortByPriority() {
        tasks.sort { task1, task2 in
            if task1.priority != task2.priority {
                return task1.priority > task2.priority
            }
            return task1.createdAt < task2.createdAt
        }
    }
}

// MARK: - Task Builder

struct TaskBuilder {
    private var task: AgentTask

    init(projectId: UUID, title: String) {
        self.task = AgentTask(projectId: projectId, title: title)
    }

    func description(_ description: String) -> TaskBuilder {
        var builder = self
        builder.task.description = description
        return builder
    }

    func type(_ type: TaskType) -> TaskBuilder {
        var builder = self
        builder.task.taskType = type
        builder.task.assignedAgent = type.suggestedAgent
        return builder
    }

    func priority(_ priority: TaskPriority) -> TaskBuilder {
        var builder = self
        builder.task.priority = priority
        return builder
    }

    func agent(_ agent: AgentType) -> TaskBuilder {
        var builder = self
        builder.task.assignedAgent = agent
        return builder
    }

    func parent(_ parentId: UUID) -> TaskBuilder {
        var builder = self
        builder.task.parentTaskId = parentId
        return builder
    }

    func dependencies(_ deps: [UUID]) -> TaskBuilder {
        var builder = self
        builder.task.dependencies = deps
        return builder
    }

    func estimatedIterations(_ count: Int) -> TaskBuilder {
        var builder = self
        builder.task.estimatedIterations = count
        return builder
    }

    func build() -> AgentTask {
        task
    }
}
