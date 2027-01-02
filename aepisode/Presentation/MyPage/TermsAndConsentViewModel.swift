//
//  TermsAndConsentViewModel.swift
//  aepisode
//
//  Created by 성환 on 1/2/27.
//

import Observation

@Observable
final class TermsAndConsentViewModel {
    enum State: Equatable {
        case loading
        case loaded(consentItems: [TermsDocument], privacyPolicy: TermsDocument?)
        case failed
    }

    private(set) var state = State.loading
    private let termsRepository: any TermsRepository

    init(termsRepository: any TermsRepository) {
        self.termsRepository = termsRepository
    }

    func load() async {
        if case .loaded = state {
            return
        }
        state = .loading
        do {
            let terms = try await termsRepository.fetchTerms()
            try Task.checkCancellation()
            state = .loaded(
                consentItems: terms.filter { $0.kind != .privacyPolicy },
                privacyPolicy: terms.first { $0.kind == .privacyPolicy },
            )
        } catch {
            guard !Task.isCancelled else {
                return
            }
            state = .failed
        }
    }
}
