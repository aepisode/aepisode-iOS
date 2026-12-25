//
//  StubURLProtocol.swift
//  aepisodeTests
//
//  Created by sieon on 12/26/26.
//

import Foundation

/// 서버 없이 정해 둔 응답을 돌려준다. 테스트가 병렬로 실행되므로 테스트마다 다른 호스트로 구분한다.
final class StubURLProtocol: URLProtocol, @unchecked Sendable {
    enum Reply {
        case response(statusCode: Int, body: String)
        case failure(URLError.Code)
        case neverResponds
    }

    typealias Handler = @Sendable (URLRequest) -> Reply

    // lock으로만 접근한다.
    private nonisolated(unsafe) static var handlers: [String: Handler] = [:]
    private static let lock = NSLock()

    static func makeBaseURL(handler: @escaping Handler) -> URL {
        let host = "\(UUID().uuidString.lowercased()).test"
        lock.withLock { handlers[host] = handler }
        return URL(string: "https://\(host)/dev")!
    }

    static var configuration: URLSessionConfiguration {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        return configuration
    }

    override static func canInit(with _: URLRequest) -> Bool {
        return true
    }

    override static func canonicalRequest(for request: URLRequest) -> URLRequest {
        return request
    }

    override func startLoading() {
        guard let url = request.url, let host = url.host(),
              let handler = Self.lock.withLock({ Self.handlers[host] })
        else {
            client?.urlProtocol(self, didFailWithError: URLError(.cannotFindHost))
            return
        }
        var receivedRequest = request
        // URLSession은 본문을 httpBody가 아니라 스트림으로 넘긴다.
        receivedRequest.httpBody = request.httpBodyStream.map(Self.readAll)
        switch handler(receivedRequest) {
        case let .response(statusCode, body):
            let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: nil)!
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: Data(body.utf8))
            client?.urlProtocolDidFinishLoading(self)
        case let .failure(code):
            client?.urlProtocol(self, didFailWithError: URLError(code))
        case .neverResponds:
            break
        }
    }

    override func stopLoading() {}

    private static func readAll(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 1024)
        while case let count = stream.read(&buffer, maxLength: buffer.count), count > 0 {
            data.append(contentsOf: buffer[..<count])
        }
        return data
    }
}
