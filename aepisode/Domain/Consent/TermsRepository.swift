//
//  TermsRepository.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

nonisolated protocol TermsRepository: Sendable {
    /// 종류마다 최신 약관 하나를 화면에 보여 줄 순서대로 준다. 동의를 받지 않는 개인정보 처리방침도 들어 있다.
    func fetchTerms() async throws -> [TermsDocument]
}
