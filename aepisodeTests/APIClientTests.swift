//
//  APIClientTests.swift
//  aepisodeTests
//
//  Created by sieon on 12/26/26.
//

@testable import aepisode
import Alamofire
import Foundation
import Testing

struct APIClientTests {
    @Test func 성공하면_data를_돌려준다() async throws {
        let client = makeClient(statusCode: 200, body: #"{"success":true,"data":{"title":"양치"},"error":null}"#)

        let item = try await client.request(.getItem)

        #expect(item == Item(title: "양치"))
    }

    @Test(arguments: [#"{"success":true,"data":null,"error":null}"#, ""])
    func 돌려받을_data가_없는_API도_성공한다(body: String) async throws {
        try await makeClient(statusCode: 200, body: body).send(.deleteItem)
    }

    @Test func 주소와_쿼리와_본문을_서버가_읽을_수_있게_보낸다() async throws {
        let client = makeClient { request in
            let isExpected = request.url?.query(percentEncoded: true) == "q=a%2Bb%20%EA%B0%80"
                && request.url?.path() == "/dev/items"
                && request.httpMethod == "POST"
                && request.value(forHTTPHeaderField: "Content-Type") == "application/json"
                && request.httpBody == Data(#"{"title":"양치"}"#.utf8)
            return .response(statusCode: isExpected ? 200 : 400, body: "")
        }

        try await client.send(Endpoint(method: .post, path: "items", query: ["q": "a+b 가"], body: Item(title: "양치")))
    }

    @Test(arguments: [
        (400, #"{"success":false,"data":null,"error":{"code":"COMMON_400_002","message":"m"}}"#, "COMMON_400_002"),
        (500, #"{"success":false,"data":null,"error":{"code":"COMMON_500_000","message":"m"}}"#, "COMMON_500_000"),
        (502, "<html>Bad Gateway</html>", nil),
        (503, "", nil),
    ] as [(Int, String, String?)])
    func 서버_오류는_상태_코드와_오류_코드로_구분한다(statusCode: Int, body: String, code: String?) async {
        let client = makeClient(statusCode: statusCode, body: body)

        await #expect(throws: AppError.server(statusCode: statusCode, code: code)) {
            try await client.send(Endpoint(method: .get, path: "items/1"))
        }
    }

    @Test(arguments: [#"{"success":true,"data":{"name":"양치"}}"#, #"{"success":true,"data":null}"#, ""])
    func 응답이_약속한_형식과_다르면_디코딩_실패다(body: String) async {
        let client = makeClient(statusCode: 200, body: body)

        await #expect(throws: AppError.decodingFailed) {
            _ = try await client.request(.getItem)
        }
    }

    @Test func 서버에_닿지_못하면_연결_실패다() async {
        let client = makeClient { _ in .failure(.notConnectedToInternet) }

        await #expect(throws: AppError.connectionFailed) {
            try await client.send(Endpoint(method: .get, path: "items/1"))
        }
    }

    @Test func GET_요청에_본문이_있으면_잘못된_요청이다() async {
        let client = makeClient(statusCode: 200, body: "")

        await #expect(throws: AppError.invalidRequest) {
            try await client.send(Endpoint(method: .get, path: "items/1", body: Item(title: "양치")))
        }
    }

    @Test func 요청_본문_인코딩이_실패하면_잘못된_요청이다() async {
        let client = makeClient(statusCode: 200, body: "")

        await #expect(throws: AppError.invalidRequest) {
            try await client.send(Endpoint(method: .post, path: "items", body: Double.nan))
        }
    }

    @Test(.timeLimit(.minutes(1)))
    func 요청_중에_취소하면_CancellationError를_던진다() async {
        let (started, continuation) = AsyncStream.makeStream(of: Void.self)
        let client = makeClient { _ in
            continuation.yield()
            return .neverResponds
        }
        let task = Task { try await client.send(Endpoint(method: .get, path: "items/1")) }
        for await _ in started {
            break
        }

        task.cancel()

        await #expect(throws: CancellationError.self) {
            try await task.value
        }
    }

    @Test @MainActor func 메인_액터에서_불러도_디코딩은_메인_스레드_밖에서_한다() async throws {
        let client = makeClient(statusCode: 200, body: #"{"success":true,"data":{}}"#)

        let probe: ThreadProbe = try await client.request(Endpoint(method: .get, path: "items/1"))

        #expect(!probe.decodedOnMainThread)
    }

    @Test(arguments: ["", "https:", "example.test"])
    func 비었거나_잘린_서버_주소는_쓰지_않는다(text: String) async {
        let baseURL = APIConfiguration.baseURL(infoDictionary: ["APIBaseURL": text])

        await #expect(throws: AppError.serverNotConfigured) {
            try await APIClient(baseURL: baseURL).send(Endpoint(method: .get, path: "items/1"))
        }
    }

    @Test func 설정한_서버_주소를_읽는다() {
        let baseURL = APIConfiguration.baseURL(infoDictionary: ["APIBaseURL": "https://example.test/dev"])

        #expect(baseURL?.absoluteString == "https://example.test/dev")
    }

    private func makeClient(statusCode: Int, body: String) -> APIClient {
        return makeClient { _ in .response(statusCode: statusCode, body: body) }
    }

    private func makeClient(handler: @escaping StubURLProtocol.Handler) -> APIClient {
        return APIClient(
            baseURL: StubURLProtocol.makeBaseURL(handler: handler),
            configuration: StubURLProtocol.configuration,
        )
    }
}

private extension Endpoint where Response == Item {
    static var getItem: Self {
        return Endpoint(method: .get, path: "items/1")
    }
}

private extension Endpoint where Response == Void {
    static var deleteItem: Self {
        return Endpoint(method: .delete, path: "items/1")
    }
}

private struct Item: Codable, Equatable {
    let title: String
}

private struct ThreadProbe: Decodable {
    let decodedOnMainThread: Bool

    init(from _: any Decoder) {
        decodedOnMainThread = Thread.isMainThread
    }
}
