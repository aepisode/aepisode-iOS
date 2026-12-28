//
//  ChildManagementViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct ChildManagementViewModelTests {
    @Test(arguments: [
        ("2030-12-31T14:59:59Z", "Asia/Seoul", 2030),
        ("2030-12-31T15:00:00Z", "Asia/Seoul", 2031),
        ("2030-12-31T15:00:00Z", "UTC", 2030),
    ])
    func 출생연도는_기기_시간대의_올해부터_14년_전까지_최근_순으로_보여_준다(
        instant: String,
        timeZoneID: String,
        currentYear: Int,
    ) throws {
        let now = try #require(ISO8601DateFormatter().date(from: instant))
        let timeZone = try #require(TimeZone(identifier: timeZoneID))

        let viewModel = ChildManagementViewModel(now: now, timeZone: timeZone)

        #expect(viewModel.birthYears == (currentYear - 14 ... currentYear).reversed())
    }
}
