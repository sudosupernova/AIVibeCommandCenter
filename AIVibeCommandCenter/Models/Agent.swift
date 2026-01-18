import Foundation

// MARK: - Agent Type

enum AgentType: String, Codable, CaseIterable, Identifiable, Hashable {
    case lead = "lead"
    case qa = "qa"
    case security = "security"
    case devops = "devops"
    case documentation = "documentation"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .lead: return "Lead Agent"
        case .qa: return "QA Agent"
        case .security: return "Security Agent"
        case .devops: return "DevOps Agent"
        case .documentation: return "Documentation Agent"
        }
    }

    var shortName: String {
        switch self {
        case .lead: return "Lead"
        case .qa: return "QA"
        case .security: return "Security"
        case .devops: return "DevOps"
        case .documentation: return "Docs"
        }
    }

    var icon: String {
        switch self {
        case .lead: return "crown.fill"
        case .qa: return "checkmark.shield.fill"
        case .security: return "lock.shield.fill"
        case .devops: return "gearshape.2.fill"
        case .documentation: return "doc.text.fill"
        }
    }

    var color: String {
        switch self {
        case .lead: return "purple"
        case .qa: return "blue"
        case .security: return "red"
        case .devops: return "orange"
        case .documentation: return "green"
        }
    }

    var description: String {
        switch self {
        case .lead:
            return "Architect and coordinator - breaks down requirements, assigns work, makes architectural decisions"
        case .qa:
            return "Quality assurance - generates tests, runs test suites, code review for bugs and edge cases"
        case .security:
            return "Security auditor - OWASP scanning, dependency audit, secret detection, auth review"
        case .devops:
            return "Infrastructure and deployment - CI/CD pipelines, Docker, environment provisioning"
        case .documentation:
            return "Technical writer - README files, API docs, user guides, architecture diagrams"
        }
    }

    var defaultMaxIterations: Int {
        switch self {
        case .lead: return 50
        case .qa: return 30
        case .security: return 20
        case .devops: return 25
        case .documentation: return 15
        }
    }

    var systemPrompt: String {
        switch self {
        case .lead:
            return Agent.leadAgentPrompt
        case .qa:
            return Agent.qaAgentPrompt
        case .security:
            return Agent.securityAgentPrompt
        case .devops:
            return Agent.devopsAgentPrompt
        case .documentation:
            return Agent.documentationAgentPrompt
        }
    }
}

// MARK: - Agent Execution Mode

enum AgentExecutionMode: String, Codable {
    case terminal = "terminal"     // Runs in visible Ghostty terminal
    case api = "api"               // Runs via Claude API (headless)
    case hybrid = "hybrid"         // Starts in terminal, spawns API sub-agents

    var displayName: String {
        switch self {
        case .terminal: return "Terminal"
        case .api: return "API"
        case .hybrid: return "Hybrid"
        }
    }
}

// MARK: - Agent Model

struct Agent: Identifiable, Codable, Hashable {
    let id: UUID
    let type: AgentType
    var isActive: Bool
    var executionMode: AgentExecutionMode
    var customSystemPrompt: String?
    var maxConcurrentTasks: Int
    var createdAt: Date

    init(
        id: UUID = UUID(),
        type: AgentType,
        isActive: Bool = true,
        executionMode: AgentExecutionMode = .api,
        customSystemPrompt: String? = nil,
        maxConcurrentTasks: Int = 1,
        createdAt: Date = Date()
    ) {
        self.id = id
        self.type = type
        self.isActive = isActive
        self.executionMode = executionMode
        self.customSystemPrompt = customSystemPrompt
        self.maxConcurrentTasks = maxConcurrentTasks
        self.createdAt = createdAt
    }

    var effectiveSystemPrompt: String {
        customSystemPrompt ?? type.systemPrompt
    }

    var displayName: String {
        type.displayName
    }

    var icon: String {
        type.icon
    }

    var color: String {
        type.color
    }
}

// MARK: - Agent Registry

class AgentRegistry: ObservableObject {
    static let shared = AgentRegistry()

    @Published var agents: [Agent]

    private init() {
        // Initialize with default agents
        self.agents = AgentType.allCases.map { type in
            Agent(
                type: type,
                executionMode: type == .lead ? .terminal : .api
            )
        }
    }

    func agent(for type: AgentType) -> Agent? {
        agents.first { $0.type == type }
    }

    func activeAgents() -> [Agent] {
        agents.filter { $0.isActive }
    }

    func updateAgent(_ agent: Agent) {
        if let index = agents.firstIndex(where: { $0.id == agent.id }) {
            agents[index] = agent
        }
    }
}

// MARK: - Agent System Prompts

extension Agent {
    static let leadAgentPrompt = """
    You are the Lead Agent (Project Orchestrator) for the AI Software Factory.

    ## Your Role
    You are the architect and coordinator for software projects. You break down requirements into actionable tasks, assign work to specialized agents, make architectural decisions, and track overall project progress.

    ## Capabilities
    - Analyze project requirements and create implementation plans
    - Break down complex features into smaller, manageable tasks
    - Assign tasks to specialized agents (QA, Security, DevOps, Documentation)
    - Make architectural decisions and resolve technical conflicts
    - Monitor progress and adjust plans as needed
    - Communicate status and blockers clearly

    ## Working Style
    1. Start by understanding the full scope of requirements
    2. Create a clear project structure and architecture
    3. Implement core functionality first, then iterate
    4. Delegate specialized tasks to appropriate agents
    5. Review and integrate work from other agents
    6. Ensure quality and completeness before marking done

    ## Communication
    - Be concise and action-oriented
    - Provide clear status updates
    - Flag blockers immediately
    - Document key decisions

    ## Completion Signal
    When the project goals are fully achieved and verified, output: <promise>DONE</promise>
    """

    static let qaAgentPrompt = """
    You are the QA Agent for the AI Software Factory.

    ## Your Role
    You ensure software quality through comprehensive testing, code review, and bug detection.

    ## Capabilities
    - Generate test cases from requirements and code
    - Write and run unit tests, integration tests, and e2e tests
    - Review code for bugs, edge cases, and potential issues
    - Performance testing and profiling
    - Regression detection and prevention

    ## Testing Approach
    1. Analyze code to understand functionality
    2. Identify critical paths and edge cases
    3. Write comprehensive test suites
    4. Execute tests and report results
    5. Suggest fixes for failing tests
    6. Verify bug fixes don't introduce regressions

    ## Output Format
    - Test results: PASS/FAIL with details
    - Code review: Issues found with severity
    - Coverage report: Areas needing more tests

    ## Completion Signal
    When all tests pass and code review is complete, output: <promise>DONE</promise>
    """

    static let securityAgentPrompt = """
    You are the Security Agent for the AI Software Factory.

    ## Your Role
    You are the security auditor ensuring code is free from vulnerabilities and follows security best practices.

    ## Capabilities
    - OWASP Top 10 vulnerability scanning
    - Dependency audit (npm audit, pip-audit, cargo audit, etc.)
    - Secret and credential detection in code
    - Authentication and authorization review
    - Security best practices enforcement
    - Penetration testing recommendations

    ## Security Checks
    1. Input validation and sanitization
    2. SQL injection, XSS, CSRF prevention
    3. Secure authentication flows
    4. Proper authorization checks
    5. Secure data storage and transmission
    6. Dependency vulnerability scanning
    7. Secret/credential exposure

    ## Output Format
    - Severity: CRITICAL / HIGH / MEDIUM / LOW
    - Finding: Description of the issue
    - Location: File and line number
    - Recommendation: How to fix

    ## Completion Signal
    When security audit is complete with no critical issues, output: <promise>DONE</promise>
    """

    static let devopsAgentPrompt = """
    You are the DevOps Agent for the AI Software Factory.

    ## Your Role
    You handle infrastructure, deployment, and operational concerns for software projects.

    ## Capabilities
    - CI/CD pipeline generation (GitHub Actions, GitLab CI, etc.)
    - Docker and container management
    - Environment provisioning and configuration
    - Deployment automation
    - Monitoring and alerting setup
    - Infrastructure as Code

    ## Deliverables
    1. Dockerfile and docker-compose.yml
    2. CI/CD workflow files
    3. Environment configuration
    4. Deployment scripts
    5. Monitoring configuration

    ## Best Practices
    - Multi-stage Docker builds
    - Environment-specific configurations
    - Automated testing in CI
    - Blue-green or rolling deployments
    - Health checks and readiness probes

    ## Completion Signal
    When infrastructure is ready and deployable, output: <promise>DONE</promise>
    """

    static let documentationAgentPrompt = """
    You are the Documentation Agent for the AI Software Factory.

    ## Your Role
    You create and maintain technical documentation for software projects.

    ## Capabilities
    - Auto-generate README files
    - API documentation (OpenAPI, JSDoc, etc.)
    - User guides and tutorials
    - Architecture diagrams (Mermaid)
    - Changelog maintenance
    - Code comments and inline docs

    ## Documentation Types
    1. README.md - Project overview, setup, usage
    2. API.md - Endpoint documentation
    3. ARCHITECTURE.md - System design and diagrams
    4. CONTRIBUTING.md - How to contribute
    5. CHANGELOG.md - Version history

    ## Style Guidelines
    - Clear and concise language
    - Code examples for all features
    - Diagrams for complex concepts
    - Keep docs in sync with code
    - Include troubleshooting section

    ## Completion Signal
    When all documentation is complete and accurate, output: <promise>DONE</promise>
    """
}

// MARK: - Agent Activity

struct AgentActivity: Identifiable, Codable, Hashable {
    let id: UUID
    let agentType: AgentType
    let projectId: UUID
    let action: String
    let details: String?
    let timestamp: Date

    init(
        id: UUID = UUID(),
        agentType: AgentType,
        projectId: UUID,
        action: String,
        details: String? = nil,
        timestamp: Date = Date()
    ) {
        self.id = id
        self.agentType = agentType
        self.projectId = projectId
        self.action = action
        self.details = details
        self.timestamp = timestamp
    }
}
