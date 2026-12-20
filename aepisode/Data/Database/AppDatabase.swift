//
//  AppDatabase.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import Foundation
import SQLiteData

/// 처음 쓸 때 DB를 열고 마이그레이션한다. 실패하면 오류를 던지고, 다음 호출에서 다시 시도한다.
actor AppDatabase {
    private let connect: @Sendable () throws -> any DatabaseWriter
    private let migrator: DatabaseMigrator
    private var openedWriter: any DatabaseWriter?

    init(fileURL: URL, migrator: DatabaseMigrator = .app) {
        self.migrator = migrator
        connect = {
            try FileManager.default.createDirectory(
                at: fileURL.deletingLastPathComponent(),
                withIntermediateDirectories: true,
            )
            return try DatabasePool(path: fileURL.path(percentEncoded: false), configuration: .app)
        }
    }

    private init(connect: @escaping @Sendable () throws -> any DatabaseWriter) {
        self.connect = connect
        migrator = .app
    }

    static func live() -> AppDatabase {
        return AppDatabase(fileURL: .applicationSupportDirectory.appending(path: "Database/aepisode.sqlite"))
    }

    static func inMemory() -> AppDatabase {
        return AppDatabase(connect: { try DatabaseQueue(configuration: .app) })
    }

    func writer() throws -> any DatabaseWriter {
        if let openedWriter {
            return openedWriter
        }
        let writer = try connect()
        try migrator.migrate(writer)
        openedWriter = writer
        return writer
    }
}
