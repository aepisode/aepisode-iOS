//
//  ChildBirthYear.swift
//  aepisode
//
//  Created by 성환 on 12/31/26.
//

nonisolated enum ChildBirthYear {
    /// 서버는 이 범위를 벗어난 출생연도를 거절한다.
    static let options = Array((2018 ... 2023).reversed())
}
