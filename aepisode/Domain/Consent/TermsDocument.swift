//
//  TermsDocument.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Foundation

nonisolated struct TermsDocument: Equatable, Identifiable {
    enum Kind: Hashable {
        case service
        case guardianPrivacy
        case childPrivacy
        case externalAI
        case marketing
        case privacyPolicy
    }

    let kind: Kind
    let title: String
    let isRequired: Bool
    /// http나 https 주소만 넣는다. 다른 주소를 앱 안의 Safari 화면에 넘기면 앱이 종료된다.
    let detailURL: URL

    var id: Kind {
        return kind
    }
}
