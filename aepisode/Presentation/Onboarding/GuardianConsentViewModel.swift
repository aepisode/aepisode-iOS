//
//  GuardianConsentViewModel.swift
//  aepisode
//
//  Created by sieon on 12/28/26.
//

import Foundation
import Observation

@Observable
final class GuardianConsentViewModel {
    var email: String
    var isLegalGuardian: Bool
    // TODO(#48): 이메일 형식 검사를 붙이면 입력이 바뀔 때마다 이 값을 갱신한다. 지금은 미리보기에서만 켠다.
    var isEmailFormatInvalid: Bool
    /// 마지막으로 발송에 실패한 주소. 아직 실패한 적이 없으면 nil이다.
    private(set) var failedEmail: String?

    init(
        email: String = "",
        isLegalGuardian: Bool = false,
        isEmailFormatInvalid: Bool = false,
        failedEmail: String? = nil,
    ) {
        self.email = email
        self.isLegalGuardian = isLegalGuardian
        self.isEmailFormatInvalid = isEmailFormatInvalid
        self.failedEmail = failedEmail
    }

    var trimmedEmail: String {
        return email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// 한 번이라도 발송에 실패했으면 주소를 고친 뒤에도 버튼은 "다시 보내기"로 둔다.
    private var hasSendFailed: Bool {
        return failedEmail != nil
    }

    /// 실패 안내는 실패한 주소가 칸에 그대로 있을 때만 보여 준다. 주소를 고치면 사라지고, 되돌리면 다시 보인다.
    private var isFailedEmailEntered: Bool {
        return hasSendFailed && failedEmail == trimmedEmail
    }

    /// 형식 오류는 보낼 수 없는 상태라 발송 실패보다 먼저 보여 준다.
    var errorMessage: String? {
        if isEmailFormatInvalid {
            return "이메일 주소 형식을 확인해 주세요."
        }
        if isFailedEmailEntered {
            return "메일을 보내지 못했어요. 주소를 확인해 주세요."
        }
        return nil
    }

    var submitTitle: String {
        return hasSendFailed ? "다시 보내기" : "이메일로 동의서 받기"
    }

    var canSubmit: Bool {
        return !trimmedEmail.isEmpty && isLegalGuardian && !isEmailFormatInvalid
    }

    /// 발송은 비동기라 기다리는 사이 입력이 바뀔 수 있다. 그래서 지금 칸의 값이 아니라 실제로 보낸 주소를 받는다.
    func markSendFailed(email: String) {
        failedEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
