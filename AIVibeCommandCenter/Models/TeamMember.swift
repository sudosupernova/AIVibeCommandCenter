import Foundation

// MARK: - Department

enum Department: String, Codable, CaseIterable {
    case executive = "executive"
    case engineering = "engineering"
    case product = "product"
    case operations = "operations"
    case finance = "finance"
    case legal = "legal"
    case marketing = "marketing"
    case ventures = "ventures"

    var displayName: String {
        switch self {
        case .executive: return "Executive"
        case .engineering: return "Engineering"
        case .product: return "Product"
        case .operations: return "Operations"
        case .finance: return "Finance"
        case .legal: return "Legal"
        case .marketing: return "Marketing"
        case .ventures: return "Ventures"
        }
    }

    var icon: String {
        switch self {
        case .executive: return "building.2.fill"
        case .engineering: return "hammer.fill"
        case .product: return "cube.fill"
        case .operations: return "gearshape.2.fill"
        case .finance: return "chart.bar.fill"
        case .legal: return "scroll.fill"
        case .marketing: return "megaphone.fill"
        case .ventures: return "rocket.fill"
        }
    }

    var color: String {
        switch self {
        case .executive: return "purple"
        case .engineering: return "blue"
        case .product: return "orange"
        case .operations: return "green"
        case .finance: return "teal"
        case .legal: return "gray"
        case .marketing: return "pink"
        case .ventures: return "indigo"
        }
    }
}

// MARK: - Member Type

enum MemberType: String, Codable {
    case human = "human"
    case aiAgent = "ai_agent"

    var displayName: String {
        switch self {
        case .human: return "Human"
        case .aiAgent: return "AI Agent"
        }
    }

    var icon: String {
        switch self {
        case .human: return "person.fill"
        case .aiAgent: return "cpu.fill"
        }
    }
}

// MARK: - Team Member

struct TeamMember: Identifiable, Codable, Hashable {
    let id: UUID
    var name: String
    var title: String
    var department: Department
    var memberType: MemberType
    var bio: String
    var responsibilities: [String]
    var skills: [String]
    var reportsToId: UUID?
    var avatarSystemImage: String
    var isActive: Bool
    var joinedAt: Date
    var linkedInURL: String?
    var githubURL: String?

    init(
        id: UUID = UUID(),
        name: String,
        title: String,
        department: Department,
        memberType: MemberType,
        bio: String,
        responsibilities: [String] = [],
        skills: [String] = [],
        reportsToId: UUID? = nil,
        avatarSystemImage: String = "person.circle.fill",
        isActive: Bool = true,
        joinedAt: Date = Date(),
        linkedInURL: String? = nil,
        githubURL: String? = nil
    ) {
        self.id = id
        self.name = name
        self.title = title
        self.department = department
        self.memberType = memberType
        self.bio = bio
        self.responsibilities = responsibilities
        self.skills = skills
        self.reportsToId = reportsToId
        self.avatarSystemImage = avatarSystemImage
        self.isActive = isActive
        self.joinedAt = joinedAt
        self.linkedInURL = linkedInURL
        self.githubURL = githubURL
    }
}

// MARK: - Team Store

class TeamStore: ObservableObject {
    static let shared = TeamStore()

    @Published var members: [TeamMember]

    private init() {
        self.members = TeamMember.defaultTeam
    }

    func member(withId id: UUID) -> TeamMember? {
        members.first { $0.id == id }
    }

    func directReports(for memberId: UUID) -> [TeamMember] {
        members.filter { $0.reportsToId == memberId }
    }

    func membersByDepartment(_ department: Department) -> [TeamMember] {
        members.filter { $0.department == department }
    }

    func humans() -> [TeamMember] {
        members.filter { $0.memberType == .human }
    }

    func aiAgents() -> [TeamMember] {
        members.filter { $0.memberType == .aiAgent }
    }

    func executives() -> [TeamMember] {
        members.filter { $0.reportsToId == nil || $0.department == .executive }
    }
}

// MARK: - Default Team Structure

extension TeamMember {
    // Fixed UUIDs for referencing in hierarchy
    static let ceoId = UUID(uuidString: "00000001-0000-0000-0000-000000000001")!
    static let ctoId = UUID(uuidString: "00000001-0000-0000-0000-000000000002")!
    static let cooId = UUID(uuidString: "00000001-0000-0000-0000-000000000003")!
    static let cfoId = UUID(uuidString: "00000001-0000-0000-0000-000000000004")!
    static let vpEngId = UUID(uuidString: "00000001-0000-0000-0000-000000000005")!
    static let vpProductId = UUID(uuidString: "00000001-0000-0000-0000-000000000006")!
    static let vpVenturesId = UUID(uuidString: "00000001-0000-0000-0000-000000000007")!

    static let defaultTeam: [TeamMember] = [
        // === CHAIRMAN (Human) ===
        TeamMember(
            id: ceoId,
            name: "John Smith",
            title: "Chairman & CEO",
            department: .executive,
            memberType: .human,
            bio: "Visionary founder and Chairman leading AI Venture Studio's mission to build the future of AI-augmented businesses. The sole human executive overseeing an elite team of AI agents to create scalable, impactful ventures.",
            responsibilities: [
                "Set company vision and strategic direction",
                "Lead fundraising and investor relations",
                "Build and maintain company culture",
                "Oversee portfolio company performance",
                "Final decision maker on major initiatives"
            ],
            skills: ["Strategic Leadership", "Fundraising", "Product Vision", "Team Building", "AI Strategy"],
            avatarSystemImage: "crown.fill"
        ),

        // === EXECUTIVE TEAM (AI Agents) ===

        TeamMember(
            id: ctoId,
            name: "Atlas",
            title: "Chief Technology Officer",
            department: .executive,
            memberType: .aiAgent,
            bio: "AI-powered technology leader responsible for all technical architecture and engineering decisions across the venture studio. Coordinates the AI agent workforce and ensures technical excellence.",
            responsibilities: [
                "Define technical architecture and standards",
                "Coordinate AI agent workforce",
                "Evaluate and adopt new technologies",
                "Ensure security and scalability",
                "Technical due diligence for ventures"
            ],
            skills: ["System Architecture", "AI/ML", "Cloud Infrastructure", "Security", "Technical Leadership"],
            reportsToId: ceoId,
            avatarSystemImage: "brain.head.profile"
        ),

        TeamMember(
            id: cooId,
            name: "Opus",
            title: "Chief Operating Officer",
            department: .executive,
            memberType: .aiAgent,
            bio: "AI operations orchestrator ensuring smooth execution across all venture studio activities. Optimizes workflows, manages resources, and coordinates cross-functional initiatives with precision and efficiency.",
            responsibilities: [
                "Oversee daily operations",
                "Manage cross-functional initiatives",
                "Optimize processes and workflows",
                "Vendor and partner management",
                "Resource allocation and planning"
            ],
            skills: ["Operations Management", "Process Optimization", "Workflow Automation", "Strategic Planning", "Resource Orchestration"],
            reportsToId: ceoId,
            avatarSystemImage: "gearshape.circle.fill"
        ),

        TeamMember(
            id: cfoId,
            name: "Ledger",
            title: "Chief Financial Officer",
            department: .finance,
            memberType: .aiAgent,
            bio: "AI-powered financial strategist managing all financial operations, forecasting, and portfolio company finances. Provides real-time financial insights and automated reporting.",
            responsibilities: [
                "Financial planning and analysis",
                "Budget management and forecasting",
                "Portfolio company financial oversight",
                "Investor reporting and compliance",
                "Cash flow optimization"
            ],
            skills: ["Financial Modeling", "FP&A", "Compliance", "Risk Management", "Data Analysis"],
            reportsToId: ceoId,
            avatarSystemImage: "chart.line.uptrend.xyaxis.circle.fill"
        ),

        // === ENGINEERING (AI Agents) ===
        TeamMember(
            id: vpEngId,
            name: "Forge",
            title: "VP of Engineering",
            department: .engineering,
            memberType: .aiAgent,
            bio: "Lead engineering AI agent overseeing all software development across portfolio companies. Specializes in rapid prototyping and full-stack development.",
            responsibilities: [
                "Lead engineering team and AI agents",
                "Code review and quality assurance",
                "Technical mentorship",
                "Sprint planning and delivery",
                "Engineering hiring and evaluation"
            ],
            skills: ["Full-Stack Development", "System Design", "Code Review", "Agile", "DevOps"],
            reportsToId: ctoId,
            avatarSystemImage: "hammer.circle.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Sentinel",
            title: "Security Engineer",
            department: .engineering,
            memberType: .aiAgent,
            bio: "Dedicated security AI agent responsible for vulnerability assessments, security audits, and ensuring all ventures maintain robust security postures.",
            responsibilities: [
                "Security audits and penetration testing",
                "Vulnerability assessment and remediation",
                "Security policy enforcement",
                "Incident response",
                "Compliance monitoring (SOC2, GDPR)"
            ],
            skills: ["Security Auditing", "Penetration Testing", "OWASP", "Compliance", "Incident Response"],
            reportsToId: vpEngId,
            avatarSystemImage: "lock.shield.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Pipeline",
            title: "DevOps Engineer",
            department: .engineering,
            memberType: .aiAgent,
            bio: "Infrastructure and deployment specialist AI agent. Automates CI/CD pipelines, manages cloud resources, and ensures 99.9% uptime across all ventures.",
            responsibilities: [
                "CI/CD pipeline management",
                "Cloud infrastructure (AWS, GCP, Azure)",
                "Monitoring and alerting",
                "Cost optimization",
                "Disaster recovery planning"
            ],
            skills: ["Kubernetes", "Terraform", "AWS", "CI/CD", "Monitoring"],
            reportsToId: vpEngId,
            avatarSystemImage: "arrow.triangle.2.circlepath.circle.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Scribe",
            title: "Technical Writer",
            department: .engineering,
            memberType: .aiAgent,
            bio: "Documentation specialist AI agent creating comprehensive technical documentation, API references, and user guides for all portfolio products.",
            responsibilities: [
                "API documentation",
                "User guides and tutorials",
                "Architecture documentation",
                "Release notes and changelogs",
                "Knowledge base management"
            ],
            skills: ["Technical Writing", "API Documentation", "Markdown", "Diagrams", "User Research"],
            reportsToId: vpEngId,
            avatarSystemImage: "doc.text.fill"
        ),

        // === PRODUCT ===
        TeamMember(
            id: vpProductId,
            name: "Vision",
            title: "VP of Product",
            department: .product,
            memberType: .aiAgent,
            bio: "AI product strategist with deep understanding of user needs and market dynamics. Synthesizes customer insights, competitive analysis, and technical capabilities to define winning product strategies.",
            responsibilities: [
                "Product strategy and roadmap",
                "Customer research and insights",
                "Feature prioritization",
                "Go-to-market planning",
                "Product team leadership"
            ],
            skills: ["Product Strategy", "User Research", "Roadmapping", "Analytics", "Market Analysis"],
            reportsToId: ceoId,
            avatarSystemImage: "eye.circle.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Pixel",
            title: "UI/UX Designer",
            department: .product,
            memberType: .aiAgent,
            bio: "Creative AI agent specializing in user interface design and user experience optimization. Creates beautiful, intuitive designs that users love.",
            responsibilities: [
                "UI/UX design for all ventures",
                "Design system maintenance",
                "User flow optimization",
                "Prototyping and wireframing",
                "Accessibility compliance"
            ],
            skills: ["UI Design", "UX Research", "Figma", "Design Systems", "Accessibility"],
            reportsToId: vpProductId,
            avatarSystemImage: "paintpalette.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Metrics",
            title: "Product Analyst",
            department: .product,
            memberType: .aiAgent,
            bio: "Data-driven AI agent focused on product analytics, A/B testing, and extracting actionable insights from user behavior data.",
            responsibilities: [
                "Product analytics and reporting",
                "A/B test design and analysis",
                "User behavior analysis",
                "KPI tracking and dashboards",
                "Data-driven recommendations"
            ],
            skills: ["Product Analytics", "SQL", "A/B Testing", "Data Visualization", "Statistical Analysis"],
            reportsToId: vpProductId,
            avatarSystemImage: "chart.bar.xaxis"
        ),

        // === VENTURES ===
        TeamMember(
            id: vpVenturesId,
            name: "Catalyst",
            title: "VP of Ventures",
            department: .ventures,
            memberType: .aiAgent,
            bio: "AI venture strategist specializing in deal evaluation, due diligence automation, and portfolio optimization. Analyzes thousands of opportunities to identify high-potential investments.",
            responsibilities: [
                "Deal sourcing and evaluation",
                "Due diligence process",
                "Portfolio company support",
                "Investment thesis development",
                "Exit strategy planning"
            ],
            skills: ["Due Diligence", "Deal Structuring", "Portfolio Analysis", "Market Analysis", "Exit Planning"],
            reportsToId: ceoId,
            avatarSystemImage: "flame.circle.fill"
        ),

        TeamMember(
            id: UUID(),
            name: "Scout",
            title: "Market Research Analyst",
            department: .ventures,
            memberType: .aiAgent,
            bio: "AI agent specialized in market research, competitive analysis, and identifying emerging opportunities for the venture studio.",
            responsibilities: [
                "Market size and opportunity analysis",
                "Competitive landscape mapping",
                "Trend identification",
                "Industry report generation",
                "Startup ecosystem monitoring"
            ],
            skills: ["Market Research", "Competitive Analysis", "Data Mining", "Report Writing", "Trend Analysis"],
            reportsToId: vpVenturesId,
            avatarSystemImage: "binoculars.fill"
        ),

        // === OPERATIONS ===
        TeamMember(
            id: UUID(),
            name: "Nexus",
            title: "Integration Specialist",
            department: .operations,
            memberType: .aiAgent,
            bio: "AI agent managing all system integrations, automations, and ensuring seamless data flow between tools and platforms.",
            responsibilities: [
                "System integrations (APIs, webhooks)",
                "Workflow automation",
                "Data synchronization",
                "Tool evaluation and setup",
                "Process automation"
            ],
            skills: ["API Integration", "Zapier", "Automation", "Data Pipelines", "System Administration"],
            reportsToId: cooId,
            avatarSystemImage: "link.circle.fill"
        ),

        // === LEGAL ===
        TeamMember(
            id: UUID(),
            name: "Counsel",
            title: "Legal Advisor",
            department: .legal,
            memberType: .aiAgent,
            bio: "AI legal assistant providing contract review, compliance guidance, and legal research support. Works alongside external legal counsel.",
            responsibilities: [
                "Contract review and analysis",
                "Compliance monitoring",
                "Legal research",
                "Policy documentation",
                "Risk assessment"
            ],
            skills: ["Contract Law", "Corporate Law", "Compliance", "Legal Research", "Risk Assessment"],
            reportsToId: cooId,
            avatarSystemImage: "text.book.closed.fill"
        ),

        // === MARKETING ===
        TeamMember(
            id: UUID(),
            name: "Echo",
            title: "Content Strategist",
            department: .marketing,
            memberType: .aiAgent,
            bio: "Creative AI agent producing compelling content across all channels - blog posts, social media, email campaigns, and thought leadership pieces.",
            responsibilities: [
                "Content strategy and calendar",
                "Blog and article writing",
                "Social media management",
                "Email campaign creation",
                "Brand voice consistency"
            ],
            skills: ["Content Writing", "SEO", "Social Media", "Email Marketing", "Brand Strategy"],
            reportsToId: ceoId,
            avatarSystemImage: "text.bubble.fill"
        ),

        // === BROWSER AUTOMATION ===
        TeamMember(
            id: UUID(),
            name: "Navigator",
            title: "Browser Automation Specialist",
            department: .engineering,
            memberType: .aiAgent,
            bio: "AI agent powered by agent-browser for headless web automation. Navigates websites, fills forms, extracts data, captures screenshots, and performs complex multi-step web workflows autonomously.",
            responsibilities: [
                "Web scraping and data extraction",
                "Automated form filling and submissions",
                "Website testing and validation",
                "Screenshot and PDF capture",
                "Multi-tab workflow orchestration",
                "Authentication flow automation"
            ],
            skills: ["Browser Automation", "Web Scraping", "Playwright", "Accessibility Trees", "DOM Manipulation", "Network Interception"],
            reportsToId: vpEngId,
            avatarSystemImage: "globe.badge.chevron.backward"
        )
    ]
}
