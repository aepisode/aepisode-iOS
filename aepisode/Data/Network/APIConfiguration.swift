//
//  APIConfiguration.swift
//  aepisode
//
//  Created by sieon on 12/26/26.
//

import Foundation

nonisolated enum APIConfiguration {
    /// 주소가 없거나 잘못됐으면 nil. xcconfig에서 `//`가 주석으로 처리돼 잘린 주소도 여기서 걸러진다.
    static func baseURL(infoDictionary: [String: Any]? = Bundle.main.infoDictionary) -> URL? {
        guard let text = infoDictionary?["APIBaseURL"] as? String,
              let url = URL(string: text),
              let scheme = url.scheme, ["http", "https"].contains(scheme),
              let host = url.host(), !host.isEmpty
        else {
            return nil
        }
        return url
    }
}
