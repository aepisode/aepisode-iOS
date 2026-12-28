//
//  ConversationGuideViewModelTests.swift
//  aepisodeTests
//
//  Created by 성환 on 12/28/26.
//

@testable import aepisode
import Foundation
import Testing

@MainActor
struct ConversationGuideViewModelTests {
    private let calendar = Calendar.gregorian(in: TimeZone(identifier: "Asia/Seoul")!)

    private func date(_ iso8601: String) throws -> Date {
        return try Date(iso8601, strategy: .iso8601)
    }

    private func guide(id: String, viewedAt: String, questions: [String] = ["졸렸어?"]) throws -> ConversationGuide {
        return try ConversationGuide(
            id: id,
            storyTitle: "칫솔",
            viewedAt: date(viewedAt),
            firstChoice: "그냥 잘래요",
            kind: .listening,
            questions: questions,
            activity: "칫솔 고르기",
        )
    }

    @Test func 목록은_최신순으로_정렬해_날짜별로_묶는다() throws {
        let viewModel = try ConversationGuideListViewModel(
            guides: [
                guide(id: "yesterday", viewedAt: "2026-12-27T19:40:00+09:00"),
                guide(id: "today-early", viewedAt: "2026-12-28T00:05:00+09:00"),
                guide(id: "older", viewedAt: "2026-12-26T18:20:00+09:00"),
                guide(id: "today-late", viewedAt: "2026-12-28T20:10:00+09:00"),
            ],
            unviewedStory: nil,
            now: date("2026-12-28T21:00:00+09:00"),
            calendar: calendar,
        )

        #expect(viewModel.sections.map(\.id.title) == ["오늘", "어제", "12월 26일"])
        #expect(viewModel.sections.map { $0.rows.map(\.id) } == [
            ["today-late", "today-early"],
            ["yesterday"],
            ["older"],
        ])
        #expect(viewModel.sections.first?.rows.first?.caption == "칫솔   20:10")
    }

    @Test func 감상_기록은_한국_시간이_아니라_받은_달력의_시간대로_나눈다() throws {
        // 한국 시간으로는 어제 23:59이다.
        let guide = try guide(id: "1", viewedAt: "2026-12-27T14:59:00Z")
        let now = try date("2026-12-27T15:00:00Z")
        let utc = try Calendar.gregorian(in: #require(TimeZone(identifier: "UTC")))

        let list = ConversationGuideListViewModel(guides: [guide], unviewedStory: nil, now: now, calendar: utc)
        let detail = ConversationGuideDetailViewModel(guide: guide, now: now, calendar: utc)

        #expect(list.sections.map(\.id) == [.today])
        #expect(list.sections.first?.rows.first?.caption == "칫솔   14:59")
        #expect(detail.choiceLine == "오늘 14:59   첫 선택  “그냥 잘래요”")
    }

    @Test func 목록은_첫_질문만_상세는_이어서_묻는_질문까지_보여_준다() throws {
        let guide = try guide(id: "1", viewedAt: "2026-12-27T09:05:00+09:00", questions: ["졸렸어?", "이유가 있을까?"])
        let now = try date("2026-12-28T21:00:00+09:00")

        let list = ConversationGuideListViewModel(guides: [guide], unviewedStory: nil, now: now, calendar: calendar)
        let detail = ConversationGuideDetailViewModel(guide: guide, now: now, calendar: calendar)

        #expect(list.sections.first?.rows.first?.question == "“졸렸어?”")
        #expect(detail.question == "“졸렸어? 이유가 있을까?”")
        #expect(detail.choiceLine == "어제 09:05   첫 선택  “그냥 잘래요”")
    }
}
