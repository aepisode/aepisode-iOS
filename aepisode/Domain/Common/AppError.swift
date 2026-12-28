//
//  AppError.swift
//  aepisode
//
//  Created by sieon on 12/26/26.
//

/// 화면에서 구분해 처리할 오류. 취소는 실패가 아니므로 여기에 넣지 않고 `CancellationError`로 던진다.
nonisolated enum AppError: Error, Equatable {
    case connectionFailed
    /// 요청 본문·쿼리 인코딩이나 URLRequest 검증(예: `GET`에 본문 포함)이 실패해 보내기 전에 막힌 경우다.
    case invalidRequest
    /// `code`는 서버가 정한 오류 코드(예: COMMON_400_002). 응답에서 읽지 못하면 nil이다.
    case server(statusCode: Int, code: String?)
    case decodingFailed
    case serverNotConfigured
}
