//
//  Endpoint.swift
//  aepisode
//
//  Created by sieon on 12/27/26.
//

import Alamofire
import Foundation

/// API 하나의 요청 정보와 기대하는 응답 타입을 묶는다. `data`가 없는 API는 `Endpoint<Void>`로 정의한다.
nonisolated struct Endpoint<Response>: Sendable {
    let method: HTTPMethod
    let path: String
    var query: [String: String] = [:]
    var body: (any Encodable & Sendable)?
}
