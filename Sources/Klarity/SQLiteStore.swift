import Foundation
import SQLite3

/// Lightweight, durable SQLite3 persistence layer using macOS's built-in libsqlite3.
/// Stores normalized tables (areas, projects, tasks, events, tags) plus app preferences.
final class SQLiteStore {
    private var db: OpaquePointer?
    private let dbURL: URL

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("Klarity", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        self.dbURL = dir.appendingPathComponent("klarity.sqlite")
        openDatabase()
        createTables()
    }

    deinit {
        if let db {
            sqlite3_close(db)
        }
    }

    private func openDatabase() {
        if sqlite3_open(dbURL.path, &db) == SQLITE_OK {
            exec("PRAGMA journal_mode = WAL;")
            exec("PRAGMA synchronous = NORMAL;")
        }
    }

    private func exec(_ sql: String) {
        guard let db else { return }
        sqlite3_exec(db, sql, nil, nil, nil)
    }

    private func createTables() {
        exec("""
        CREATE TABLE IF NOT EXISTS kv_store (
            key TEXT PRIMARY KEY,
            value BLOB NOT NULL,
            updated_at REAL NOT NULL
        );
        """)
        exec("""
        CREATE TABLE IF NOT EXISTS tasks (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            is_completed INTEGER NOT NULL,
            sort_order INTEGER NOT NULL,
            payload BLOB NOT NULL
        );
        """)
        exec("""
        CREATE TABLE IF NOT EXISTS projects (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            sort_order INTEGER NOT NULL,
            payload BLOB NOT NULL
        );
        """)
        exec("""
        CREATE TABLE IF NOT EXISTS areas (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            sort_order INTEGER NOT NULL,
            payload BLOB NOT NULL
        );
        """)
    }

    // MARK: - Save Full State Transactionally
    func save(payload: AppDataPayload) {
        guard let db else { return }
        let encoder = JSONEncoder()
        exec("BEGIN IMMEDIATE TRANSACTION;")

        // Areas
        exec("DELETE FROM areas;")
        for area in payload.areas {
            if let data = try? encoder.encode(area) {
                insertRow(table: "areas", id: area.id.uuidString, title: area.title, sortOrder: area.sortOrder, data: data)
            }
        }

        // Projects
        exec("DELETE FROM projects;")
        for proj in payload.projects {
            if let data = try? encoder.encode(proj) {
                insertRow(table: "projects", id: proj.id.uuidString, title: proj.title, sortOrder: proj.sortOrder, data: data)
            }
        }

        // Tasks
        exec("DELETE FROM tasks;")
        for task in payload.tasks {
            if let data = try? encoder.encode(task) {
                insertTaskRow(task: task, data: data)
            }
        }

        // Metadata (events, tags, theme, widgets)
        if let metaData = try? encoder.encode(payload) {
            upsertKV(key: "app_metadata", data: metaData)
        }

        exec("COMMIT;")
        _ = db
    }

    private func insertRow(table: String, id: String, title: String, sortOrder: Int, data: Data) {
        guard let db else { return }
        let sql = "INSERT OR REPLACE INTO \(table) (id, title, sort_order, payload) VALUES (?, ?, ?, ?);"
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (id as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 2, (title as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 3, Int32(sortOrder))
            data.withUnsafeBytes { raw in
                sqlite3_bind_blob(stmt, 4, raw.baseAddress, Int32(data.count), nil)
            }
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    private func insertTaskRow(task: TaskItem, data: Data) {
        guard let db else { return }
        let sql = "INSERT OR REPLACE INTO tasks (id, title, is_completed, sort_order, payload) VALUES (?, ?, ?, ?, ?);"
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (task.id.uuidString as NSString).utf8String, -1, nil)
            sqlite3_bind_text(stmt, 2, (task.title as NSString).utf8String, -1, nil)
            sqlite3_bind_int(stmt, 3, task.isCompleted ? 1 : 0)
            sqlite3_bind_int(stmt, 4, Int32(task.sortOrder))
            data.withUnsafeBytes { raw in
                sqlite3_bind_blob(stmt, 5, raw.baseAddress, Int32(data.count), nil)
            }
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    private func upsertKV(key: String, data: Data) {
        guard let db else { return }
        let sql = "INSERT OR REPLACE INTO kv_store (key, value, updated_at) VALUES (?, ?, ?);"
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            data.withUnsafeBytes { raw in
                sqlite3_bind_blob(stmt, 2, raw.baseAddress, Int32(data.count), nil)
            }
            sqlite3_bind_double(stmt, 3, Date().timeIntervalSince1970)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
    }

    // MARK: - Load Full State
    func load() -> AppDataPayload? {
        guard let db else { return nil }
        let sql = "SELECT value FROM kv_store WHERE key = 'app_metadata' LIMIT 1;"
        var stmt: OpaquePointer?
        var result: AppDataPayload? = nil

        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            if sqlite3_step(stmt) == SQLITE_ROW {
                if let bytes = sqlite3_column_blob(stmt, 0) {
                    let count = Int(sqlite3_column_bytes(stmt, 0))
                    let data = Data(bytes: bytes, count: count)
                    result = try? JSONDecoder().decode(AppDataPayload.self, from: data)
                }
            }
        }
        sqlite3_finalize(stmt)
        return result
    }
}
