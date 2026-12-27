//
//  APIClient.swift
//  aepisode
//
//  Created by sieon on 12/26/26.
//

import Alamofire
import Foundation
import OSLog

/// 서버에 요청하고 응답의 `data`를 돌려준다. 실패하면 `AppError`, 취소되면 `CancellationError`를 던진다.
nonisolated struct APIClient: Sendable {
    private let baseURL: URL?
    private let session: Session

    init(baseURL: URL?, configuration: URLSessionConfiguration = .af.default) {
        self.baseURL = baseURL
        // 응답에 아이 정보와 동화가 들어 있어 디스크 캐시에 남기지 않는다.
        configuration.urlCache = nil
        session = Session(configuration: configuration)
    }

    @concurrent func request<Response: Decodable & Sendable>(_ endpoint: Endpoint<Response>) async throws -> Response {
        let data = try await perform(endpoint)
        do {
            return try JSONDecoder().decode(DataResponse<Response>.self, from: data).data
        } catch {
            #if DEBUG
                logDecodingFailure(error, of: Response.self)
            #endif
            throw AppError.decodingFailed
        }
    }

    /// 돌려받을 `data`가 없는 API에 쓴다.
    @concurrent func send(_ endpoint: Endpoint<Void>) async throws {
        _ = try await perform(endpoint)
    }

    private func perform(_ endpoint: Endpoint<some Any>) async throws -> Data {
        guard let baseURL else {
            throw AppError.serverNotConfigured
        }
        var request = URLRequest(url: baseURL.appending(path: endpoint.path))
        request.method = endpoint.method
        if !endpoint.query.isEmpty {
            // URLComponents는 +를 그대로 두어 서버가 공백으로 읽는다. Alamofire 인코더는 %2B로 바꾼다.
            do {
                request = try URLEncodedFormParameterEncoder(destination: .queryString).encode(
                    endpoint.query,
                    into: request,
                )
            } catch {
                throw AppError.invalidRequest
            }
        }
        if let body = endpoint.body {
            do {
                request.httpBody = try JSONEncoder().encode(body)
            } catch {
                throw AppError.invalidRequest
            }
            request.headers.update(.contentType("application/json"))
        }

        // 본문이 없는 오류 응답도 상태 코드로 구분할 수 있게 모든 상태 코드에서 빈 본문을 허용한다.
        let response = await session.request(request).serializingData(emptyResponseCodes: Set(100 ..< 600)).response
        guard case let .success(data) = response.result, let statusCode = response.response?.statusCode else {
            let error = response.error
            if error?.isExplicitlyCancelledError == true || (error?.underlyingError as? URLError)?.code == .cancelled {
                throw CancellationError()
            }
            if case .urlRequestValidationFailed = error {
                throw AppError.invalidRequest
            }
            throw AppError.connectionFailed
        }
        guard (200 ..< 300).contains(statusCode) else {
            let failure = try? JSONDecoder().decode(FailureResponse.self, from: data)
            throw AppError.server(statusCode: statusCode, code: failure?.error.code)
        }
        return data
    }

    #if DEBUG
        /// 오류 전체나 `debugDescription`에는 응답 값이 섞일 수 있어 종류와 위치만 남긴다.
        private func logDecodingFailure(_ error: any Error, of type: Any.Type) {
            let reason: String
            let path: [any CodingKey]
            switch error as? DecodingError {
            case let .keyNotFound(key, context):
                reason = "키 없음"
                path = context.codingPath + [key]
            case let .typeMismatch(expected, context):
                reason = "\(expected) 타입이 아님"
                path = context.codingPath
            case let .valueNotFound(expected, context):
                reason = "\(expected) 값이 null"
                path = context.codingPath
            case let .dataCorrupted(context):
                reason = "형식이 잘못됨"
                path = context.codingPath
            default:
                reason = "알 수 없는 오류"
                path = []
            }
            let location = path.map(\.stringValue).joined(separator: ".")
            Logger(subsystem: "com.aepisode.app", category: "network")
                .error(
                    "디코딩 실패 \(String(describing: type), privacy: .public): \(reason, privacy: .public) [\(location, privacy: .private)]",
                )
        }
    #endif
}

private nonisolated struct DataResponse<Value: Decodable>: Decodable {
    let data: Value
}

private nonisolated struct FailureResponse: Decodable {
    struct Detail: Decodable {
        let code: String
    }

    let error: Detail
}
