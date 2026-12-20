//
//  AppDatabaseTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/21/26.
//

@testable import aepisode
import Foundation
import SQLiteData
import Testing

struct AppDatabaseTests {
    @Test func 파일에_저장한_값은_다시_열어도_남아_있다() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let fileURL = directory.appending(path: "새 폴더/test.sqlite")

        try await insertNote("안녕", into: AppDatabase(fileURL: fileURL))

        #expect(try await fetchNotes(from: AppDatabase(fileURL: fileURL)) == ["안녕"])
    }

    @Test func 여러_번_요청해도_같은_DB를_쓴다() async throws {
        let database = AppDatabase.inMemory()

        try await insertNote("안녕", into: database)

        #expect(try await fetchNotes(from: database) == ["안녕"])
    }

    @Test func 메모리_DB는_서로_섞이지_않는다() async throws {
        try await insertNote("안녕", into: .inMemory())

        await #expect(throws: DatabaseError.self) {
            try await fetchNotes(from: .inMemory())
        }
    }

    @Test func 열다_실패하면_오류를_던지고_원인이_없어지면_다시_열린다() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let blocker = directory.appending(path: "blocked")
        try Data().write(to: blocker)
        let database = AppDatabase(fileURL: blocker.appending(path: "test.sqlite"))

        await #expect(throws: (any Error).self) {
            _ = try await database.writer()
        }

        try FileManager.default.removeItem(at: blocker)
        try await insertNote("안녕", into: database)
        #expect(try await fetchNotes(from: database) == ["안녕"])
    }

    @Test func 마이그레이션이_실패하면_이전_데이터를_지키고_원인이_없어지면_이어서_한다() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }
        let blocker = directory.appending(path: "blocked")
        try Data().write(to: blocker)
        var migrator = DatabaseMigrator()
        migrator.registerMigration("1") { db in
            try db.execute(sql: "CREATE TABLE note (text TEXT NOT NULL)")
            try db.execute(sql: "INSERT INTO note (text) VALUES ('이전 데이터')")
        }
        migrator.registerMigration("2") { db in
            try db.execute(sql: "INSERT INTO note (text) VALUES ('새 데이터')")
            if FileManager.default.fileExists(atPath: blocker.path(percentEncoded: false)) {
                throw MigrationError()
            }
        }
        let fileURL = directory.appending(path: "test.sqlite")
        let database = AppDatabase(fileURL: fileURL, migrator: migrator)

        for _ in 1 ... 2 {
            await #expect(throws: MigrationError.self) {
                _ = try await database.writer()
            }
        }
        #expect(try await fetchNotes(from: AppDatabase(fileURL: fileURL, migrator: DatabaseMigrator())) == ["이전 데이터"])

        try FileManager.default.removeItem(at: blocker)
        #expect(try await fetchNotes(from: database) == ["이전 데이터", "새 데이터"])
    }

    @Test func 파일_DB와_메모리_DB에서_canonical_정렬을_쓸_수_있다() async throws {
        let directory = try makeTemporaryDirectory()
        defer { try? FileManager.default.removeItem(at: directory) }

        for database in [AppDatabase(fileURL: directory.appending(path: "test.sqlite")), .inMemory()] {
            let isEqual = try await database.writer().read { db in
                try Bool.fetchOne(
                    db,
                    sql: "SELECT ? = ? COLLATE canonical",
                    arguments: ["\u{AC00}", "\u{1100}\u{1161}"],
                )
            }
            #expect(isEqual == true)
        }
    }

    private func makeTemporaryDirectory() throws -> URL {
        let url = URL.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    private func insertNote(_ text: String, into database: AppDatabase) async throws {
        try await database.writer().write { db in
            try db.execute(sql: "CREATE TABLE note (text TEXT NOT NULL)")
            try db.execute(sql: "INSERT INTO note (text) VALUES (?)", arguments: [text])
        }
    }

    private func fetchNotes(from database: AppDatabase) async throws -> [String] {
        return try await database.writer().read { db in
            try String.fetchAll(db, sql: "SELECT text FROM note")
        }
    }
}

private struct MigrationError: Error {}
