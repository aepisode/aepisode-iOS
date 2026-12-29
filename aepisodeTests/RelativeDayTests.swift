//
//  RelativeDayTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct RelativeDayTests {
    private let seoul = Calendar.gregorian(in: TimeZone(identifier: "Asia/Seoul")!)

    private func date(_ iso8601: String) throws -> Date {
        return try Date(iso8601, strategy: .iso8601)
    }

    @Test(arguments: [
        ("2026-12-28T00:00:00+09:00", "오늘"),
        ("2026-12-27T23:59:59+09:00", "어제"),
        ("2026-12-27T00:00:00+09:00", "어제"),
        ("2026-12-26T23:59:59+09:00", "12월 26일"),
    ])
    func 자정을_기준으로_오늘_어제_날짜를_나눈다(viewedAt: String, expected: String) throws {
        let day = try RelativeDay(of: date(viewedAt), now: date("2026-12-28T00:00:00+09:00"), calendar: seoul)

        #expect(day.title == expected)
    }

    @Test(arguments: [
        ("2027-01-01T00:00:00+09:00", "오늘"),
        ("2026-12-31T23:59:59+09:00", "어제"),
        ("2026-12-30T23:59:59+09:00", "2026년 12월 30일"),
    ])
    func 해가_바뀌면_지난해_날짜에만_연도를_붙인다(viewedAt: String, expected: String) throws {
        let day = try RelativeDay(of: date(viewedAt), now: date("2027-01-01T10:00:00+09:00"), calendar: seoul)

        #expect(day.title == expected)
    }

    @Test func 별은_기기_시간대와_관계없이_한국_시간_자정에_날이_바뀐다() throws {
        // UTC로는 둘 다 12월 27일이다.
        let day = try RelativeDay(
            of: date("2026-12-27T14:59:00Z"),
            now: date("2026-12-27T15:00:00Z"),
            calendar: StarTransaction.resetCalendar,
        )

        #expect(day == .yesterday)
    }
}
