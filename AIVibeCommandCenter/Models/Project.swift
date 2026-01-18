import Foundation

// MARK: - Project Status State Machine

enum ProjectStatus: String, Codable, CaseIterable {
    case queued = "queued"
    case active = "active"
    case paused = "paused"
    case completed = "completed"
    case failed = "failed"

    var displayName: String {
        switch self {
        case .queued: return "Queued"
        case .active: return "Active"
        case .paused: return "Paused"
        case .completed: return "Completed"
        case .failed: return "Failed"
        }
    }

    var icon: String {
        switch self {
        case .queued: return "clock"
        case .active: return "play.circle.fill"
        case .paused: return "pause.circle.fill"
        case .completed: return "checkmark.circle.fill"
        case .failed: return "xmark.circle.fill"
        }
    }

    var color: String {
        switch self {
        case .queued: return "gray"
        case .active: return "blue"
        case .paused: return "orange"
        case .completed: return "green"
        case .failed: return "red"
        }
    }

    // Valid state transitions
    func canTransitionTo(_ newStatus: ProjectStatus) -> Bool {
        switch (self, newStatus) {
        case (.queued, .active), (.queued, .failed):
            return true
        case (.active, .paused), (.active, .completed), (.active, .failed):
            return true
        case (.paused, .active), (.paused, .failed):
            return true
        case (.failed, .queued), (.failed, .active):
            return true
        case (.completed, .active): // Allow reopening completed projects
            return true
        default:
            return false
        }
    }
}

// MARK: - Project Priority

enum ProjectPriority: Int, Codable, CaseIterable, Comparable {
    case low = 0
    case normal = 1
    case high = 2
    case urgent = 3

    var displayName: String {
        switch self {
        case .low: return "Low"
        case .normal: return "Normal"
        case .high: return "High"
        case .urgent: return "Urgent"
        }
    }

    var icon: String {
        switch self {
        case .low: return "arrow.down"
        case .normal: return "minus"
        case .high: return "arrow.up"
        case .urgent: return "exclamationmark.2"
        }
    }

    static func < (lhs: ProjectPriority, rhs: ProjectPriority) -> Bool {
        lhs.rawValue < rhs.rawValue
    }
}

// MARK: - Project Type

enum ProjectType: String, Codable, CaseIterable {
    case web = "web"
    case mobile = "mobile"
    case cli = "cli"
    case api = "api"
    case library = "library"
    case fullStack = "fullStack"
    case other = "other"

    var displayName: String {
        switch self {
        case .web: return "Web App"
        case .mobile: return "Mobile App"
        case .cli: return "CLI Tool"
        case .api: return "API Service"
        case .library: return "Library"
        case .fullStack: return "Full Stack"
        case .other: return "Other"
        }
    }

    var icon: String {
        switch self {
        case .web: return "globe"
        case .mobile: return "iphone"
        case .cli: return "terminal"
        case .api: return "server.rack"
        case .library: return "books.vertical"
        case .fullStack: return "square.stack.3d.up"
        case .other: return "questionmark.folder"
        }
    }
}

// MARK: - Agent Assignment

struct AgentAssignment: Identifiable, Codable, Hashable {
    let id: UUID
    let agentType: AgentType
    var status: AgentAssignmentStatus
    var assignedAt: Date
    var completedAt: Date?
    var iterationCount: Int
    var maxIterations: Int
    var lastOutput: String?

    init(
        id: UUID = UUID(),
        agentType: AgentType,
        status: AgentAssignmentStatus = .pending,
        assignedAt: Date = Date(),
        completedAt: Date? = nil,
        iterationCount: Int = 0,
        maxIterations: Int = 50,
        lastOutput: String? = nil
    ) {
        self.id = id
        self.agentType = agentType
        self.status = status
        self.assignedAt = assignedAt
        self.completedAt = completedAt
        self.iterationCount = iterationCount
        self.maxIterations = maxIterations
        self.lastOutput = lastOutput
    }
}

enum AgentAssignmentStatus: String, Codable {
    case pending = "pending"
    case running = "running"
    case completed = "completed"
    case failed = "failed"
    case cancelled = "cancelled"
}

// MARK: - Project Model

struct Project: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var description: String
    var projectType: ProjectType
    var status: ProjectStatus
    var priority: ProjectPriority
    var agents: [AgentAssignment]
    var createdAt: Date
    var updatedAt: Date
    var startedAt: Date?
    var completedAt: Date?
    var workingDirectory: String?
    var repositoryURL: String?
    var requirements: String?
    var notes: String?
    var tags: [String]
    var progress: Double // 0.0 to 1.0
    var terminalSessionId: String?

    init(
        id: UUID = UUID(),
        name: String,
        description: String = "",
        projectType: ProjectType = .other,
        status: ProjectStatus = .queued,
        priority: ProjectPriority = .normal,
        agents: [AgentAssignment] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        startedAt: Date? = nil,
        completedAt: Date? = nil,
        workingDirectory: String? = nil,
        repositoryURL: String? = nil,
        requirements: String? = nil,
        notes: String? = nil,
        tags: [String] = [],
        progress: Double = 0.0,
        terminalSessionId: String? = nil
    ) {
        self.id = id
        self.name = name
        self.description = description
        self.projectType = projectType
        self.status = status
        self.priority = priority
        self.agents = agents
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.startedAt = startedAt
        self.completedAt = completedAt
        self.workingDirectory = workingDirectory
        self.repositoryURL = repositoryURL
        self.requirements = requirements
        self.notes = notes
        self.tags = tags
        self.progress = progress
        self.terminalSessionId = terminalSessionId
    }

    // MARK: - State Machine Methods

    mutating func transitionTo(_ newStatus: ProjectStatus) -> Bool {
        guard status.canTransitionTo(newStatus) else {
            return false
        }

        status = newStatus
        updatedAt = Date()

        switch newStatus {
        case .active:
            if startedAt == nil {
                startedAt = Date()
            }
        case .completed, .failed:
            completedAt = Date()
        default:
            break
        }

        return true
    }

    mutating func assignAgent(_ agentType: AgentType, maxIterations: Int = 50) {
        let assignment = AgentAssignment(
            agentType: agentType,
            maxIterations: maxIterations
        )
        agents.append(assignment)
        updatedAt = Date()
    }

    mutating func updateAgentStatus(_ agentId: UUID, status: AgentAssignmentStatus, output: String? = nil) {
        if let index = agents.firstIndex(where: { $0.id == agentId }) {
            agents[index].status = status
            agents[index].lastOutput = output
            if status == .completed || status == .failed || status == .cancelled {
                agents[index].completedAt = Date()
            }
            updatedAt = Date()
        }
    }

    mutating func incrementAgentIteration(_ agentId: UUID) {
        if let index = agents.firstIndex(where: { $0.id == agentId }) {
            agents[index].iterationCount += 1
            updatedAt = Date()
        }
    }

    // MARK: - Computed Properties

    var activeAgents: [AgentAssignment] {
        agents.filter { $0.status == .running }
    }

    var completedAgents: [AgentAssignment] {
        agents.filter { $0.status == .completed }
    }

    var hasActiveAgents: Bool {
        !activeAgents.isEmpty
    }

    var agentProgress: Double {
        guard !agents.isEmpty else { return 0.0 }
        let completed = Double(completedAgents.count)
        return completed / Double(agents.count)
    }

    var duration: TimeInterval? {
        guard let start = startedAt else { return nil }
        let end = completedAt ?? Date()
        return end.timeIntervalSince(start)
    }

    var formattedDuration: String? {
        guard let duration = duration else { return nil }
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .abbreviated
        return formatter.string(from: duration)
    }
}

// MARK: - Sample Projects

extension Project {
    static let samples: [Project] = [
        Project(
            name: "Dashboard App",
            description: "React dashboard with analytics and charts",
            projectType: .web,
            status: .active,
            priority: .high,
            agents: [
                AgentAssignment(agentType: .lead, status: .running, iterationCount: 5),
                AgentAssignment(agentType: .qa, status: .pending),
                AgentAssignment(agentType: .documentation, status: .pending)
            ],
            tags: ["react", "typescript", "dashboard"],
            progress: 0.35
        ),
        Project(
            name: "API Gateway",
            description: "REST API with authentication and rate limiting",
            projectType: .api,
            status: .queued,
            priority: .normal,
            tags: ["node", "express", "api"],
            progress: 0.0
        ),
        Project(
            name: "CLI Tool",
            description: "Command-line utility for file processing",
            projectType: .cli,
            status: .completed,
            priority: .low,
            agents: [
                AgentAssignment(agentType: .lead, status: .completed),
                AgentAssignment(agentType: .qa, status: .completed),
                AgentAssignment(agentType: .security, status: .completed)
            ],
            tags: ["rust", "cli"],
            progress: 1.0
        )
    ]
}
