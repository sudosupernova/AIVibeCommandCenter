import Foundation

// MARK: - Note Type

enum NoteType: String, Codable, CaseIterable {
    case general = "general"
    case decision = "decision"
    case requirement = "requirement"
    case architecture = "architecture"
    case meeting = "meeting"
    case idea = "idea"
    case todo = "todo"
    case blocker = "blocker"

    var displayName: String {
        switch self {
        case .general: return "Note"
        case .decision: return "Decision"
        case .requirement: return "Requirement"
        case .architecture: return "Architecture"
        case .meeting: return "Meeting"
        case .idea: return "Idea"
        case .todo: return "To-Do"
        case .blocker: return "Blocker"
        }
    }

    var icon: String {
        switch self {
        case .general: return "note.text"
        case .decision: return "checkmark.seal.fill"
        case .requirement: return "list.bullet.clipboard"
        case .architecture: return "building.columns.fill"
        case .meeting: return "person.3.fill"
        case .idea: return "lightbulb.fill"
        case .todo: return "checklist"
        case .blocker: return "hand.raised.fill"
        }
    }

    var color: String {
        switch self {
        case .general: return "gray"
        case .decision: return "purple"
        case .requirement: return "blue"
        case .architecture: return "indigo"
        case .meeting: return "teal"
        case .idea: return "yellow"
        case .todo: return "orange"
        case .blocker: return "red"
        }
    }
}

// MARK: - Decision Status

enum DecisionStatus: String, Codable, CaseIterable {
    case proposed = "proposed"
    case accepted = "accepted"
    case rejected = "rejected"
    case superseded = "superseded"
    case deprecated = "deprecated"

    var displayName: String {
        switch self {
        case .proposed: return "Proposed"
        case .accepted: return "Accepted"
        case .rejected: return "Rejected"
        case .superseded: return "Superseded"
        case .deprecated: return "Deprecated"
        }
    }

    var icon: String {
        switch self {
        case .proposed: return "questionmark.circle"
        case .accepted: return "checkmark.circle.fill"
        case .rejected: return "xmark.circle.fill"
        case .superseded: return "arrow.triangle.2.circlepath"
        case .deprecated: return "exclamationmark.triangle.fill"
        }
    }
}

// MARK: - Note Model

struct Note: Identifiable, Codable, Hashable {
    let id: UUID
    var projectId: UUID?
    var title: String
    var content: String
    var noteType: NoteType
    var tags: [String]
    var createdAt: Date
    var updatedAt: Date
    var isPinned: Bool
    var isArchived: Bool

    // Decision-specific fields (ADR format)
    var decisionStatus: DecisionStatus?
    var decisionContext: String?
    var decisionConsequences: String?
    var relatedDecisionIds: [UUID]

    // Links
    var linkedTaskIds: [UUID]
    var linkedNoteIds: [UUID]
    var externalLinks: [String]

    init(
        id: UUID = UUID(),
        projectId: UUID? = nil,
        title: String,
        content: String = "",
        noteType: NoteType = .general,
        tags: [String] = [],
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        isPinned: Bool = false,
        isArchived: Bool = false,
        decisionStatus: DecisionStatus? = nil,
        decisionContext: String? = nil,
        decisionConsequences: String? = nil,
        relatedDecisionIds: [UUID] = [],
        linkedTaskIds: [UUID] = [],
        linkedNoteIds: [UUID] = [],
        externalLinks: [String] = []
    ) {
        self.id = id
        self.projectId = projectId
        self.title = title
        self.content = content
        self.noteType = noteType
        self.tags = tags
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.isPinned = isPinned
        self.isArchived = isArchived
        self.decisionStatus = decisionStatus
        self.decisionContext = decisionContext
        self.decisionConsequences = decisionConsequences
        self.relatedDecisionIds = relatedDecisionIds
        self.linkedTaskIds = linkedTaskIds
        self.linkedNoteIds = linkedNoteIds
        self.externalLinks = externalLinks
    }

    // MARK: - Computed Properties

    var isDecision: Bool {
        noteType == .decision
    }

    var summary: String {
        let maxLength = 100
        if content.count <= maxLength {
            return content
        }
        return String(content.prefix(maxLength)) + "..."
    }

    var wordCount: Int {
        content.split(separator: " ").count
    }

    // MARK: - Mutations

    mutating func update(title: String? = nil, content: String? = nil) {
        if let title = title {
            self.title = title
        }
        if let content = content {
            self.content = content
        }
        self.updatedAt = Date()
    }

    mutating func addTag(_ tag: String) {
        if !tags.contains(tag) {
            tags.append(tag)
            updatedAt = Date()
        }
    }

    mutating func removeTag(_ tag: String) {
        tags.removeAll { $0 == tag }
        updatedAt = Date()
    }

    mutating func togglePin() {
        isPinned.toggle()
        updatedAt = Date()
    }

    mutating func archive() {
        isArchived = true
        updatedAt = Date()
    }

    mutating func unarchive() {
        isArchived = false
        updatedAt = Date()
    }
}

// MARK: - Architecture Decision Record (ADR)

struct ArchitectureDecisionRecord: Identifiable, Codable {
    let id: UUID
    var projectId: UUID
    var number: Int
    var title: String
    var status: DecisionStatus
    var context: String
    var decision: String
    var consequences: String
    var createdAt: Date
    var updatedAt: Date
    var supersededBy: UUID?
    var relatedADRs: [UUID]
    var tags: [String]

    init(
        id: UUID = UUID(),
        projectId: UUID,
        number: Int,
        title: String,
        status: DecisionStatus = .proposed,
        context: String = "",
        decision: String = "",
        consequences: String = "",
        createdAt: Date = Date(),
        updatedAt: Date = Date(),
        supersededBy: UUID? = nil,
        relatedADRs: [UUID] = [],
        tags: [String] = []
    ) {
        self.id = id
        self.projectId = projectId
        self.number = number
        self.title = title
        self.status = status
        self.context = context
        self.decision = decision
        self.consequences = consequences
        self.createdAt = createdAt
        self.updatedAt = updatedAt
        self.supersededBy = supersededBy
        self.relatedADRs = relatedADRs
        self.tags = tags
    }

    var formattedNumber: String {
        String(format: "ADR-%04d", number)
    }

    var markdownContent: String {
        """
        # \(formattedNumber): \(title)

        **Status:** \(status.displayName)
        **Date:** \(createdAt.formatted(date: .abbreviated, time: .omitted))

        ## Context

        \(context)

        ## Decision

        \(decision)

        ## Consequences

        \(consequences)
        """
    }
}

// MARK: - Note Store

class NoteStore: ObservableObject {
    @Published var notes: [Note] = []
    @Published var adrs: [ArchitectureDecisionRecord] = []

    func notesForProject(_ projectId: UUID) -> [Note] {
        notes.filter { $0.projectId == projectId && !$0.isArchived }
    }

    func pinnedNotes() -> [Note] {
        notes.filter { $0.isPinned && !$0.isArchived }
    }

    func notesByType(_ type: NoteType) -> [Note] {
        notes.filter { $0.noteType == type && !$0.isArchived }
    }

    func searchNotes(query: String) -> [Note] {
        let lowercasedQuery = query.lowercased()
        return notes.filter { note in
            note.title.lowercased().contains(lowercasedQuery) ||
            note.content.lowercased().contains(lowercasedQuery) ||
            note.tags.contains { $0.lowercased().contains(lowercasedQuery) }
        }
    }

    func addNote(_ note: Note) {
        notes.append(note)
    }

    func updateNote(_ note: Note) {
        if let index = notes.firstIndex(where: { $0.id == note.id }) {
            notes[index] = note
        }
    }

    func deleteNote(_ noteId: UUID) {
        notes.removeAll { $0.id == noteId }
    }

    func nextADRNumber(for projectId: UUID) -> Int {
        let projectADRs = adrs.filter { $0.projectId == projectId }
        return (projectADRs.map(\.number).max() ?? 0) + 1
    }

    func addADR(_ adr: ArchitectureDecisionRecord) {
        adrs.append(adr)
    }

    func adrsForProject(_ projectId: UUID) -> [ArchitectureDecisionRecord] {
        adrs.filter { $0.projectId == projectId }
            .sorted { $0.number < $1.number }
    }
}

// MARK: - Code Snippet

struct CodeSnippet: Identifiable, Codable, Hashable {
    let id: UUID
    var noteId: UUID
    var language: String
    var code: String
    var filename: String?
    var lineNumbers: ClosedRange<Int>?
    var description: String?

    init(
        id: UUID = UUID(),
        noteId: UUID,
        language: String = "swift",
        code: String,
        filename: String? = nil,
        lineNumbers: ClosedRange<Int>? = nil,
        description: String? = nil
    ) {
        self.id = id
        self.noteId = noteId
        self.language = language
        self.code = code
        self.filename = filename
        self.lineNumbers = lineNumbers
        self.description = description
    }

    var formattedLocation: String? {
        guard let filename = filename else { return nil }
        if let lines = lineNumbers {
            return "\(filename):\(lines.lowerBound)-\(lines.upperBound)"
        }
        return filename
    }
}
