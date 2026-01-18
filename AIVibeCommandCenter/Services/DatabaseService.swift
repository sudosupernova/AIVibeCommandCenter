import Foundation
import SQLite3

// MARK: - Database Error

enum DatabaseError: Error, LocalizedError {
    case connectionFailed(String)
    case queryFailed(String)
    case encodingFailed(String)
    case decodingFailed(String)
    case notFound(String)

    var errorDescription: String? {
        switch self {
        case .connectionFailed(let msg): return "Database connection failed: \(msg)"
        case .queryFailed(let msg): return "Query failed: \(msg)"
        case .encodingFailed(let msg): return "Encoding failed: \(msg)"
        case .decodingFailed(let msg): return "Decoding failed: \(msg)"
        case .notFound(let msg): return "Not found: \(msg)"
        }
    }
}

// MARK: - Database Service

@MainActor
class DatabaseService: ObservableObject {
    static let shared = DatabaseService()

    private var db: OpaquePointer?
    private let dbPath: String
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    @Published var isConnected: Bool = false
    @Published var lastError: DatabaseError?
    @Published var recentActivities: [AgentActivity] = []

    private init() {
        // Get the application support directory
        let fileManager = FileManager.default
        let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let appFolder = appSupport.appendingPathComponent("AIVibeCommandCenter", isDirectory: true)

        // Create directory if needed
        try? fileManager.createDirectory(at: appFolder, withIntermediateDirectories: true)

        dbPath = appFolder.appendingPathComponent("factory.db").path

        // Connect and initialize
        Task {
            await connect()
        }
    }

    deinit {
        if db != nil {
            sqlite3_close(db)
        }
    }

    // MARK: - Connection Management

    func connect() async {
        guard db == nil else { return }

        if sqlite3_open(dbPath, &db) == SQLITE_OK {
            isConnected = true
            await createTables()
            print("Database connected at: \(dbPath)")
        } else {
            let errorMsg = String(cString: sqlite3_errmsg(db))
            lastError = .connectionFailed(errorMsg)
            print("Failed to connect to database: \(errorMsg)")
        }
    }

    func disconnect() {
        if db != nil {
            sqlite3_close(db)
            db = nil
            isConnected = false
        }
    }

    // MARK: - Table Creation

    private func createTables() async {
        let tables = [
            """
            CREATE TABLE IF NOT EXISTS projects (
                id TEXT PRIMARY KEY,
                data TEXT NOT NULL,
                created_at REAL NOT NULL,
                updated_at REAL NOT NULL
            )
            """,
            """
            CREATE TABLE IF NOT EXISTS tasks (
                id TEXT PRIMARY KEY,
                project_id TEXT NOT NULL,
                data TEXT NOT NULL,
                created_at REAL NOT NULL,
                updated_at REAL NOT NULL,
                FOREIGN KEY (project_id) REFERENCES projects(id)
            )
            """,
            """
            CREATE TABLE IF NOT EXISTS notes (
                id TEXT PRIMARY KEY,
                project_id TEXT,
                data TEXT NOT NULL,
                created_at REAL NOT NULL,
                updated_at REAL NOT NULL
            )
            """,
            """
            CREATE TABLE IF NOT EXISTS agent_activities (
                id TEXT PRIMARY KEY,
                agent_type TEXT NOT NULL,
                project_id TEXT NOT NULL,
                action TEXT NOT NULL,
                details TEXT,
                timestamp REAL NOT NULL
            )
            """,
            """
            CREATE TABLE IF NOT EXISTS logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                project_id TEXT,
                level TEXT NOT NULL,
                message TEXT NOT NULL,
                metadata TEXT,
                timestamp REAL NOT NULL
            )
            """,
            // Indexes for performance
            "CREATE INDEX IF NOT EXISTS idx_tasks_project ON tasks(project_id)",
            "CREATE INDEX IF NOT EXISTS idx_notes_project ON notes(project_id)",
            "CREATE INDEX IF NOT EXISTS idx_activities_project ON agent_activities(project_id)",
            "CREATE INDEX IF NOT EXISTS idx_logs_project ON logs(project_id)",
            "CREATE INDEX IF NOT EXISTS idx_logs_timestamp ON logs(timestamp)"
        ]

        for sql in tables {
            execute(sql)
        }
    }

    // MARK: - Raw SQL Execution

    @discardableResult
    private func execute(_ sql: String) -> Bool {
        var errorMsg: UnsafeMutablePointer<CChar>?
        if sqlite3_exec(db, sql, nil, nil, &errorMsg) != SQLITE_OK {
            if let errorMsg = errorMsg {
                let error = String(cString: errorMsg)
                print("SQL Error: \(error)")
                sqlite3_free(errorMsg)
            }
            return false
        }
        return true
    }

    // MARK: - Project CRUD

    func saveProject(_ project: Project) throws {
        let data = try encoder.encode(project)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw DatabaseError.encodingFailed("Could not encode project")
        }

        let sql = """
            INSERT OR REPLACE INTO projects (id, data, created_at, updated_at)
            VALUES (?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, project.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, jsonString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_double(stmt, 3, project.createdAt.timeIntervalSince1970)
        sqlite3_bind_double(stmt, 4, project.updatedAt.timeIntervalSince1970)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    func loadProject(_ id: UUID) throws -> Project {
        let sql = "SELECT data FROM projects WHERE id = ?"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)

        guard sqlite3_step(stmt) == SQLITE_ROW else {
            throw DatabaseError.notFound("Project \(id)")
        }

        guard let cString = sqlite3_column_text(stmt, 0),
              let data = String(cString: cString).data(using: .utf8) else {
            throw DatabaseError.decodingFailed("Could not read project data")
        }

        return try decoder.decode(Project.self, from: data)
    }

    func loadAllProjects() throws -> [Project] {
        let sql = "SELECT data FROM projects ORDER BY updated_at DESC"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        var projects: [Project] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let cString = sqlite3_column_text(stmt, 0),
               let data = String(cString: cString).data(using: .utf8),
               let project = try? decoder.decode(Project.self, from: data) {
                projects.append(project)
            }
        }

        return projects
    }

    func deleteProject(_ id: UUID) throws {
        // Delete related tasks first
        execute("DELETE FROM tasks WHERE project_id = '\(id.uuidString)'")
        execute("DELETE FROM notes WHERE project_id = '\(id.uuidString)'")
        execute("DELETE FROM agent_activities WHERE project_id = '\(id.uuidString)'")
        execute("DELETE FROM logs WHERE project_id = '\(id.uuidString)'")

        let sql = "DELETE FROM projects WHERE id = ?"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, id.uuidString, -1, SQLITE_TRANSIENT)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    // MARK: - Task CRUD

    func saveTask(_ task: AgentTask) throws {
        let data = try encoder.encode(task)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw DatabaseError.encodingFailed("Could not encode task")
        }

        let sql = """
            INSERT OR REPLACE INTO tasks (id, project_id, data, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, task.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, task.projectId.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, jsonString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_double(stmt, 4, task.createdAt.timeIntervalSince1970)
        sqlite3_bind_double(stmt, 5, task.updatedAt.timeIntervalSince1970)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    func loadTasksForProject(_ projectId: UUID) throws -> [AgentTask] {
        let sql = "SELECT data FROM tasks WHERE project_id = ? ORDER BY created_at"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, projectId.uuidString, -1, SQLITE_TRANSIENT)

        var tasks: [AgentTask] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let cString = sqlite3_column_text(stmt, 0),
               let data = String(cString: cString).data(using: .utf8),
               let task = try? decoder.decode(AgentTask.self, from: data) {
                tasks.append(task)
            }
        }

        return tasks
    }

    // MARK: - Note CRUD

    func saveNote(_ note: Note) throws {
        let data = try encoder.encode(note)
        guard let jsonString = String(data: data, encoding: .utf8) else {
            throw DatabaseError.encodingFailed("Could not encode note")
        }

        let sql = """
            INSERT OR REPLACE INTO notes (id, project_id, data, created_at, updated_at)
            VALUES (?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, note.id.uuidString, -1, SQLITE_TRANSIENT)
        if let projectId = note.projectId {
            sqlite3_bind_text(stmt, 2, projectId.uuidString, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 2)
        }
        sqlite3_bind_text(stmt, 3, jsonString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_double(stmt, 4, note.createdAt.timeIntervalSince1970)
        sqlite3_bind_double(stmt, 5, note.updatedAt.timeIntervalSince1970)

        guard sqlite3_step(stmt) == SQLITE_DONE else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
    }

    func loadNotesForProject(_ projectId: UUID) throws -> [Note] {
        let sql = "SELECT data FROM notes WHERE project_id = ? ORDER BY created_at DESC"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, projectId.uuidString, -1, SQLITE_TRANSIENT)

        var notes: [Note] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let cString = sqlite3_column_text(stmt, 0),
               let data = String(cString: cString).data(using: .utf8),
               let note = try? decoder.decode(Note.self, from: data) {
                notes.append(note)
            }
        }

        return notes
    }

    func loadAllNotes() throws -> [Note] {
        let sql = "SELECT data FROM notes ORDER BY updated_at DESC"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else {
            throw DatabaseError.queryFailed(String(cString: sqlite3_errmsg(db)))
        }
        defer { sqlite3_finalize(stmt) }

        var notes: [Note] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            if let cString = sqlite3_column_text(stmt, 0),
               let data = String(cString: cString).data(using: .utf8),
               let note = try? decoder.decode(Note.self, from: data) {
                notes.append(note)
            }
        }

        return notes
    }

    // MARK: - Agent Activity Logging

    func logActivity(_ activity: AgentActivity) {
        let sql = """
            INSERT INTO agent_activities (id, agent_type, project_id, action, details, timestamp)
            VALUES (?, ?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_text(stmt, 1, activity.id.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 2, activity.agentType.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, activity.projectId.uuidString, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 4, activity.action, -1, SQLITE_TRANSIENT)
        if let details = activity.details {
            sqlite3_bind_text(stmt, 5, details, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 5)
        }
        sqlite3_bind_double(stmt, 6, activity.timestamp.timeIntervalSince1970)

        sqlite3_step(stmt)
    }

    func loadRecentActivities(limit: Int = 50) {
        let sql = "SELECT id, agent_type, project_id, action, details, timestamp FROM agent_activities ORDER BY timestamp DESC LIMIT ?"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(stmt) }

        sqlite3_bind_int(stmt, 1, Int32(limit))

        var activities: [AgentActivity] = []
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let idStr = sqlite3_column_text(stmt, 0).map({ String(cString: $0) }),
                  let id = UUID(uuidString: idStr),
                  let typeStr = sqlite3_column_text(stmt, 1).map({ String(cString: $0) }),
                  let agentType = AgentType(rawValue: typeStr),
                  let projectIdStr = sqlite3_column_text(stmt, 2).map({ String(cString: $0) }),
                  let projectId = UUID(uuidString: projectIdStr),
                  let action = sqlite3_column_text(stmt, 3).map({ String(cString: $0) }) else {
                continue
            }

            let details = sqlite3_column_text(stmt, 4).map { String(cString: $0) }
            let timestamp = Date(timeIntervalSince1970: sqlite3_column_double(stmt, 5))

            activities.append(AgentActivity(
                id: id,
                agentType: agentType,
                projectId: projectId,
                action: action,
                details: details,
                timestamp: timestamp
            ))
        }

        recentActivities = activities
    }

    // MARK: - Logging

    enum LogLevel: String {
        case debug, info, warning, error
    }

    func log(_ level: LogLevel, message: String, projectId: UUID? = nil, metadata: [String: String]? = nil) {
        let sql = """
            INSERT INTO logs (project_id, level, message, metadata, timestamp)
            VALUES (?, ?, ?, ?, ?)
        """

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return }
        defer { sqlite3_finalize(stmt) }

        if let projectId = projectId {
            sqlite3_bind_text(stmt, 1, projectId.uuidString, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 1)
        }
        sqlite3_bind_text(stmt, 2, level.rawValue, -1, SQLITE_TRANSIENT)
        sqlite3_bind_text(stmt, 3, message, -1, SQLITE_TRANSIENT)

        if let metadata = metadata,
           let data = try? encoder.encode(metadata),
           let jsonString = String(data: data, encoding: .utf8) {
            sqlite3_bind_text(stmt, 4, jsonString, -1, SQLITE_TRANSIENT)
        } else {
            sqlite3_bind_null(stmt, 4)
        }

        sqlite3_bind_double(stmt, 5, Date().timeIntervalSince1970)

        sqlite3_step(stmt)
    }

    // MARK: - Statistics

    func getProjectCount() -> Int {
        let sql = "SELECT COUNT(*) FROM projects"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
        defer { sqlite3_finalize(stmt) }

        if sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int(stmt, 0))
        }
        return 0
    }

    func getActiveProjectCount() -> Int {
        let sql = "SELECT COUNT(*) FROM projects WHERE json_extract(data, '$.status') = 'active'"

        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return 0 }
        defer { sqlite3_finalize(stmt) }

        if sqlite3_step(stmt) == SQLITE_ROW {
            return Int(sqlite3_column_int(stmt, 0))
        }
        return 0
    }
}

// MARK: - SQLite Constants

private let SQLITE_TRANSIENT = unsafeBitCast(-1, to: sqlite3_destructor_type.self)
