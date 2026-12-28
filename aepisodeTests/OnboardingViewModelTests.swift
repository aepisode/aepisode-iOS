//
//  OnboardingViewModelTests.swift
//  aepisodeTests
//
//  Created by sieon on 12/28/26.
//

@testable import aepisode
import Testing

@MainActor
struct TermsAgreementViewModelTests {
    private typealias Term = TermsAgreementViewModel.Term

    @Test func 처음에는_아무것도_동의하지_않아_계속할_수_없다() {
        let viewModel = TermsAgreementViewModel()

        #expect(viewModel.agreedTerms.isEmpty)
        #expect(!viewModel.isAllAgreed)
        #expect(!viewModel.canContinue)
    }

    @Test func 필수_항목만_모두_동의하면_계속할_수_있다() {
        let viewModel = TermsAgreementViewModel()

        for term in Term.allCases where term.isRequired {
            viewModel.toggle(term)
        }

        #expect(viewModel.canContinue)
        #expect(!viewModel.isAllAgreed)
    }

    @Test func 필수_항목이_하나라도_빠지면_선택_항목에_동의해도_계속할_수_없다() {
        let viewModel = TermsAgreementViewModel()

        viewModel.toggleAll()
        viewModel.toggle(.externalAIService)

        #expect(!viewModel.canContinue)
        #expect(!viewModel.isAllAgreed)
    }

    @Test func 모두_동의를_누르면_다섯_항목이_한_번에_체크되고_다시_누르면_모두_풀린다() {
        let viewModel = TermsAgreementViewModel()

        viewModel.toggleAll()
        #expect(viewModel.agreedTerms == Set(Term.allCases))
        #expect(viewModel.isAllAgreed)

        viewModel.toggleAll()
        #expect(viewModel.agreedTerms.isEmpty)
    }

    @Test func 일부만_동의한_상태에서_모두_동의를_누르면_전부_체크된다() {
        let viewModel = TermsAgreementViewModel(agreedTerms: [.serviceTerms])

        viewModel.toggleAll()

        #expect(viewModel.isAllAgreed)
    }

    @Test func 필수_항목은_4개이고_마케팅만_선택이다() {
        #expect(Term.allCases.filter(\.isRequired).count == 4)
        #expect(!Term.marketing.isRequired)
    }
}

@MainActor
struct GuardianConsentViewModelTests {
    @Test func 이메일을_쓰고_법정대리인에_체크해야_보낼_수_있다() {
        let viewModel = GuardianConsentViewModel()
        #expect(!viewModel.canSubmit)

        viewModel.email = "parent@example.com"
        #expect(!viewModel.canSubmit)

        viewModel.isLegalGuardian = true
        #expect(viewModel.canSubmit)
    }

    @Test func 공백만_쓴_이메일로는_보낼_수_없다() {
        let viewModel = GuardianConsentViewModel(email: "  \n", isLegalGuardian: true)

        #expect(!viewModel.canSubmit)
    }

    @Test func 이메일_형식_오류면_보낼_수_없다() {
        let viewModel = GuardianConsentViewModel(
            email: "parent@example",
            isLegalGuardian: true,
            isEmailFormatInvalid: true,
        )

        #expect(!viewModel.canSubmit)
    }

    @Test func 보낼_때는_앞뒤_공백을_뺀_주소를_쓴다() {
        let viewModel = GuardianConsentViewModel(email: " parent@example.com ", isLegalGuardian: true)

        #expect(viewModel.trimmedEmail == "parent@example.com")
    }

    @Test func 처음에는_오류_안내가_없고_이메일로_동의서_받기를_보여_준다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)

        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.submitTitle == "이메일로 동의서 받기")
    }

    private let failureMessage = "메일을 보내지 못했어요. 주소를 확인해 주세요."

    @Test func 발송에_실패하면_실패_안내와_다시_보내기를_보여_주고_다시_보낼_수_있다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)

        viewModel.markSendFailed(email: "parent@example.com")

        #expect(viewModel.errorMessage == failureMessage)
        #expect(viewModel.submitTitle == "다시 보내기")
        #expect(viewModel.canSubmit)
    }

    @Test func 실패한_뒤_주소를_고치면_실패_안내는_사라지고_다시_보내기는_그대로_눌린다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)
        viewModel.markSendFailed(email: "parent@example.com")

        viewModel.email = "parent@example.co.kr"

        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.submitTitle == "다시 보내기")
        #expect(viewModel.canSubmit)
    }

    @Test func 실패한_뒤_고친_주소도_보낼_조건을_못_채우면_다시_보내기가_꺼진다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)
        viewModel.markSendFailed(email: "parent@example.com")

        viewModel.email = ""
        #expect(viewModel.submitTitle == "다시 보내기")
        #expect(!viewModel.canSubmit)

        viewModel.email = "parent@example.co.kr"
        viewModel.isLegalGuardian = false
        #expect(!viewModel.canSubmit)
    }

    @Test func 실패한_주소로_되돌리면_실패_안내가_다시_보인다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)
        viewModel.markSendFailed(email: "parent@example.com")

        viewModel.email = "parent@example.co.kr"
        viewModel.email = "parent@example.com"

        #expect(viewModel.errorMessage == failureMessage)
    }

    @Test func 앞뒤_공백만_더한_주소는_같은_주소로_보고_실패_안내를_유지한다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)
        viewModel.markSendFailed(email: "parent@example.com")

        viewModel.email = "parent@example.com "

        #expect(viewModel.errorMessage == failureMessage)
    }

    @Test func 보내는_사이_주소를_고쳐도_실패_안내는_보낸_주소에_붙는다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)
        let sentEmail = viewModel.trimmedEmail

        viewModel.email = "other@example.com"
        viewModel.markSendFailed(email: sentEmail)

        #expect(viewModel.errorMessage == nil)
        #expect(viewModel.submitTitle == "다시 보내기")

        viewModel.email = "parent@example.com"
        #expect(viewModel.errorMessage == failureMessage)
    }

    @Test func 보낸_주소의_앞뒤_공백은_빼고_기록한다() {
        let viewModel = GuardianConsentViewModel(email: "parent@example.com", isLegalGuardian: true)

        viewModel.markSendFailed(email: " parent@example.com\n")

        #expect(viewModel.errorMessage == failureMessage)
    }

    @Test func 형식_오류와_발송_실패가_겹치면_형식_오류를_보여_주고_보낼_수_없다() {
        let viewModel = GuardianConsentViewModel(
            email: "parent@example.com",
            isLegalGuardian: true,
            failedEmail: "parent@example.com",
        )

        viewModel.isEmailFormatInvalid = true

        #expect(viewModel.errorMessage == "이메일 주소 형식을 확인해 주세요.")
        #expect(!viewModel.canSubmit)
    }
}

@MainActor
struct ChildRegistrationViewModelTests {
    @Test func 네_칸을_모두_채워야_시작할_수_있다() {
        let viewModel = ChildRegistrationViewModel()
        #expect(!viewModel.canStart)

        viewModel.name = "아름이"
        viewModel.birthYear = 2021
        viewModel.birthMonth = 5
        viewModel.gender = .girl
        #expect(viewModel.canStart)

        viewModel.name = ""
        #expect(!viewModel.canStart)
        viewModel.name = "아름이"

        viewModel.birthYear = nil
        #expect(!viewModel.canStart)
        viewModel.birthYear = 2021

        viewModel.birthMonth = nil
        #expect(!viewModel.canStart)
        viewModel.birthMonth = 5

        viewModel.gender = nil
        #expect(!viewModel.canStart)
    }

    @Test func 공백만_쓴_이름으로는_시작할_수_없다() {
        let viewModel = ChildRegistrationViewModel(name: "   ", birthYear: 2021, birthMonth: 5, gender: .boy)

        #expect(!viewModel.canStart)
    }

    @Test(arguments: [
        ("가나다라마바사아자차", "가나다라마바사아자차"),
        ("가나다라마바사아자차카", "가나다라마바사아자차"),
        ("abcdefghijklmn", "abcdefghij"),
        ("👨‍👩‍👧가나다라마바사아자차", "👨‍👩‍👧가나다라마바사아자"),
    ])
    func 이름은_최대_10자까지만_남긴다(input: String, expected: String) {
        let viewModel = ChildRegistrationViewModel()

        viewModel.name = input

        #expect(viewModel.name == expected)
        #expect(ChildRegistrationViewModel(name: input).name == expected)
    }

    @Test func 출생연도는_올해를_기준으로_최근_연도부터_보여_준다() {
        let viewModel = ChildRegistrationViewModel(currentYear: 2026)

        #expect(viewModel.birthYears == [2023, 2022, 2021, 2020, 2019, 2018])
    }

    @Test func 해가_바뀌면_출생연도_범위도_함께_옮겨_간다() {
        let viewModel = ChildRegistrationViewModel(currentYear: 2027)

        #expect(viewModel.birthYears.first == 2024)
        #expect(viewModel.birthYears.last == 2019)
    }

    @Test(arguments: [(2018, nil), (2019, 2019)] as [(Int, Int?)])
    func 해가_바뀐_뒤_출생연도를_열면_목록을_갱신하고_벗어난_선택만_비운다(selected: Int, expected: Int?) {
        let viewModel = ChildRegistrationViewModel(birthYear: selected, currentYear: 2026)

        viewModel.present(.birthYear, currentYear: 2027)

        #expect(viewModel.birthYears == [2024, 2023, 2022, 2021, 2020, 2019])
        #expect(viewModel.birthYear == expected)
        #expect(viewModel.presentedPicker == .birthYear)
    }

    @Test func 출생월은_1월부터_12월까지_고를_수_있다() {
        #expect(ChildRegistrationViewModel.birthMonths == Array(1 ... 12))
    }
}
