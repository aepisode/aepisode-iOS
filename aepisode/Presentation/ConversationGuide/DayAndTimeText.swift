//
//  DayAndTimeText.swift
//  aepisode
//
//  Created by 성환 on 12/28/26.
//

import Foundation

extension RelativeDay {
    var title: String {
        switch self {
        case .today:
            return "오늘"
        case .yesterday:
            return "어제"
        case let .date(year, month, day):
            let monthDay = "\(month)월 \(day)일"
            return year.map { "\($0)년 \(monthDay)" } ?? monthDay
        }
    }
}

extension Calendar {
    func clockText(for date: Date) -> String {
        return String(format: "%02d:%02d", component(.hour, from: date), component(.minute, from: date))
    }
}
