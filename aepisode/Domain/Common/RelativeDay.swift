//
//  RelativeDay.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

// TODO(#95): 함께 나눌 이야기 화면도 별 사용 내역처럼, 앱으로 돌아올 때(onReturnToForeground) 표시를 다시 계산하게 한다.
nonisolated enum RelativeDay: Hashable, Sendable {
    case today
    case yesterday
    /// `year`는 올해가 아닐 때만 값이 있다.
    case date(year: Int?, month: Int, day: Int)

    init(of date: Date, now: Date, calendar: Calendar) {
        if calendar.isDate(date, inSameDayAs: now) {
            self = .today
        } else if let yesterday = calendar.date(byAdding: .day, value: -1, to: now),
                  calendar.isDate(date, inSameDayAs: yesterday)
        {
            self = .yesterday
        } else {
            let components = calendar.dateComponents([.year, .month, .day], from: date)
            let year = components.year ?? 0
            self = .date(
                year: year == calendar.component(.year, from: now) ? nil : year,
                month: components.month ?? 0,
                day: components.day ?? 0,
            )
        }
    }
}

extension Calendar {
    nonisolated static var korea: Calendar {
        return .gregorian(in: TimeZone(identifier: "Asia/Seoul") ?? .current)
    }

    /// 기기 달력이 불기·연호여도 날짜가 서기로 나오도록 그레고리력으로 고정한다.
    nonisolated static func gregorian(in timeZone: TimeZone) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar
    }
}
