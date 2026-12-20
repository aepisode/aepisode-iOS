//
//  DatabaseMigrator+App.swift
//  aepisode
//
//  Created by 성환 on 12/21/26.
//

import SQLiteData

nonisolated extension DatabaseMigrator {
    /// 배포한 마이그레이션은 고치거나 지우지 않고 뒤에 새로 등록한다. 고치면 이미 설치한 기기에는 적용되지 않는다.
    static var app: DatabaseMigrator {
        return DatabaseMigrator()
    }
}
