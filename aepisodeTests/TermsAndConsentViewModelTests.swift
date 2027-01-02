//
//  TermsAndConsentViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 1/2/27.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct TermsAndConsentViewModelTests {
    @Test func 개인정보_처리방침을_동의_항목과_나누고_받은_순서를_유지한다() async throws {
        let marketing = try makeDocument(.marketing)
        let privacyPolicy = try makeDocument(.privacyPolicy)
        let service = try makeDocument(.service)
        let viewModel = makeViewModel([.success([marketing, privacyPolicy, service])])
        #expect(viewModel.state == .loading)

        await viewModel.load()

        #expect(viewModel.state == .loaded(consentItems: [marketing, service], privacyPolicy: privacyPolicy))
    }

    @Test func 실패한_뒤_다시_시도하면_약관을_보여_준다() async throws {
        let service = try makeDocument(.service)
        let viewModel = makeViewModel([.failure(FakeError()), .success([service])])

        await viewModel.load()
        #expect(viewModel.state == .failed)

        await viewModel.load()
        #expect(viewModel.state == .loaded(consentItems: [service], privacyPolicy: nil))
    }

    @Test func 취소된_요청은_실패로_보여_주지_않는다() async {
        let viewModel = TermsAndConsentViewModel(termsRepository: FakeTermsRepository {
            try await Task.sleep(for: .seconds(60))
            return []
        })
        let task = Task {
            await viewModel.load()
        }

        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    @Test func 취소된_뒤_도착한_응답은_보여_주지_않는다() async throws {
        let service = try makeDocument(.service)
        let viewModel = TermsAndConsentViewModel(termsRepository: FakeTermsRepository {
            while !Task.isCancelled {
                await Task.yield()
            }
            return [service]
        })
        let task = Task {
            await viewModel.load()
        }

        task.cancel()
        await task.value

        #expect(viewModel.state == .loading)
    }

    @Test func 샘플_저장소는_설정한_횟수만큼_실패한_뒤_항목마다_다른_주소를_준다() async throws {
        let suiteName = "TermsAndConsentViewModelTests.\(UUID())"
        let defaults = try #require(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }
        defaults.set(1, forKey: "termsFetchFailures")
        let repository = SampleTermsRepository(defaults: defaults)

        await #expect(throws: AppError.connectionFailed) {
            try await repository.fetchTerms()
        }
        let terms = try await repository.fetchTerms()

        #expect(terms.map(\.kind) == [
            .service, .guardianPrivacy, .childPrivacy, .externalAI, .marketing, .privacyPolicy,
        ])
        #expect(Set(terms.map(\.detailURL)).count == terms.count)
    }

    private func makeViewModel(_ responses: [Result<[TermsDocument], FakeError>]) -> TermsAndConsentViewModel {
        let queue = TermsResponseQueue(responses)
        return TermsAndConsentViewModel(termsRepository: FakeTermsRepository {
            return try await queue.next()
        })
    }

    private func makeDocument(_ kind: TermsDocument.Kind) throws -> TermsDocument {
        return try TermsDocument(
            kind: kind,
            title: "\(kind)",
            isRequired: true,
            detailURL: #require(URL(string: "https://example.com/\(kind)")),
        )
    }
}

private struct FakeTermsRepository: TermsRepository {
    let onFetch: @Sendable () async throws -> [TermsDocument]

    func fetchTerms() async throws -> [TermsDocument] {
        return try await onFetch()
    }
}

private actor TermsResponseQueue {
    private var responses: [Result<[TermsDocument], FakeError>]

    init(_ responses: [Result<[TermsDocument], FakeError>]) {
        self.responses = responses
    }

    func next() throws -> [TermsDocument] {
        return try responses.removeFirst().get()
    }
}
