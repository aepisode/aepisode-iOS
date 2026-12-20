//
//  Configuration+App.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SQLiteData

nonisolated extension Configuration {
    static var app: Configuration {
        var configuration = Configuration()
        configuration.prepareDatabase { db in
            // 라이브러리의 defaultDatabase()를 쓰지 않아 직접 등록한다. 빠지면 `.collate(.canonical)` 쿼리가 실행 중에 실패한다.
            db.add(collation: .canonical)
        }
        return configuration
    }
}
