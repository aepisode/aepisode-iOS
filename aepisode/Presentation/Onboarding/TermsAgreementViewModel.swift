//
//  TermsAgreementViewModel.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import Observation

@Observable
final class TermsAgreementViewModel {
    /// Set<Term>이 nonisolated 문맥에서 Hashable을 쓰므로 MainActor 기본 격리에서 뺀다.
    nonisolated enum Term: CaseIterable, Hashable {
        case serviceTerms
        case guardianPrivacy
        case childPrivacy
        case externalAIService
        case marketing

        var isRequired: Bool {
            return self != .marketing
        }

        var title: String {
            let name = switch self {
            case .serviceTerms: "서비스 이용약관"
            case .guardianPrivacy: "보호자 개인정보 수집 및 이용"
            case .childPrivacy: "아동 개인정보 수집 및 이용"
            case .externalAIService: "외부 AI 서비스 정보 전송"
            case .marketing: "마케팅 정보 수신"
            }
            return isRequired ? "[필수] \(name)" : "[선택] \(name)"
        }
    }

    private(set) var agreedTerms: Set<Term>

    init(agreedTerms: Set<Term> = []) {
        self.agreedTerms = agreedTerms
    }

    var isAllAgreed: Bool {
        return agreedTerms.count == Term.allCases.count
    }

    var canContinue: Bool {
        return Term.allCases.filter(\.isRequired).allSatisfy(agreedTerms.contains)
    }

    func isAgreed(_ term: Term) -> Bool {
        return agreedTerms.contains(term)
    }

    func toggle(_ term: Term) {
        if agreedTerms.contains(term) {
            agreedTerms.remove(term)
        } else {
            agreedTerms.insert(term)
        }
    }

    func toggleAll() {
        agreedTerms = isAllAgreed ? [] : Set(Term.allCases)
    }
}
