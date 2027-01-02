//
//  SampleTermsRepository.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Foundation

// TODO(#51): 약관 API를 연결할 때 샘플 저장소와 실패 재현 실행 인자(`-termsFetchFailures 1`)를 지운다.
actor SampleTermsRepository: TermsRepository {
    private var remainingFetchFailures: Int

    init(defaults: UserDefaults = .standard) {
        remainingFetchFailures = defaults.integer(forKey: "termsFetchFailures")
    }

    func fetchTerms() async throws -> [TermsDocument] {
        guard remainingFetchFailures <= 0 else {
            remainingFetchFailures -= 1
            throw AppError.connectionFailed
        }
        return [
            document(.service, title: "서비스 이용약관", page: "service"),
            document(.guardianPrivacy, title: "보호자 개인정보 수집 및 이용", page: "guardian-privacy"),
            document(.childPrivacy, title: "아동 개인정보 수집 및 이용", page: "child-privacy"),
            document(.externalAI, title: "외부 AI 서비스 정보 전송", page: "external-ai"),
            document(.marketing, title: "마케팅 정보 수신", isRequired: false, page: "marketing"),
            document(.privacyPolicy, title: "개인정보 처리방침", isRequired: false, page: "privacy-policy"),
        ]
    }

    private func document(
        _ kind: TermsDocument.Kind,
        title: String,
        isRequired: Bool = true,
        page: String,
    ) -> TermsDocument {
        return TermsDocument(
            kind: kind,
            title: title,
            isRequired: isRequired,
            detailURL: URL(string: "https://example.com/terms/\(page)")!,
        )
    }
}
