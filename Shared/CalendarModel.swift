//
//  Multi-Month Calendar
//  Copyright (C) 2026 Heinrich Franz
//
//  This program is free software: you can redistribute it and/or modify
//  it under the terms of the GNU General Public License as published by
//  the Free Software Foundation, either version 3 of the License, or
//  (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program.  If not, see <https://www.gnu.org/licenses/>.
//
//  SPDX-License-Identifier: GPL-3.0-or-later
//
//  CalendarModel.swift
//  Shared by the app and the widget extension.
//
//  Pure data logic without UI: builds the grid of weeks × 7 days for a month,
//  including week numbers, weekends and "today".
//  First weekday, week numbering rule (ISO 8601 in Germany) and language
//  come from the system's region settings.
//

import Foundation

struct CalendarDay: Identifiable, Hashable {
    /// Position in the grid (0 ... 41)
    let id: Int
    let date: Date?
    let dayNumber: Int?
    let isToday: Bool
    let isWeekend: Bool
}

struct CalendarWeek: Identifiable, Hashable {
    /// Row in the grid (0 ... 5)
    let id: Int
    let weekOfYear: Int?
    let days: [CalendarDay]
}

struct CalendarMonth: Identifiable, Hashable {
    /// First day of the month
    let id: Date
    let title: String
    /// Short form for the .column layout, e.g. "Dec"
    let shortTitle: String
    /// Year for the .column layout, e.g. "2026"
    let yearTitle: String
    let weekdaySymbols: [String]
    let weeks: [CalendarWeek]
    let containsToday: Bool
}

enum CalendarBuilder {

    /// Months around `center`. Default: previous month, the month of `center`,
    /// next month.
    ///
    /// Navigation only moves `center`; `today` always stays the actual date.
    static func months(
        around center: Date,
        offsets: ClosedRange<Int> = -1...1,
        today: Date = Date(),
        fixedSixRows: Bool = true,
        calendar: Calendar = .autoupdatingCurrent
    ) -> [CalendarMonth] {
        offsets.compactMap { offset in
            guard let date = calendar.date(byAdding: .month, value: offset, to: center) else { return nil }
            return month(containing: date, today: today, fixedSixRows: fixedSixRows, calendar: calendar)
        }
    }

    static func month(
        containing date: Date,
        today: Date = Date(),
        fixedSixRows: Bool = true,
        calendar: Calendar = .autoupdatingCurrent
    ) -> CalendarMonth {
        guard
            let interval = calendar.dateInterval(of: .month, for: date),
            let dayRange = calendar.range(of: .day, in: .month, for: interval.start)
        else {
            return CalendarMonth(id: date, title: "", shortTitle: "", yearTitle: "", weekdaySymbols: [], weeks: [], containsToday: false)
        }

        let firstOfMonth = interval.start
        let weekdayOfFirst = calendar.component(.weekday, from: firstOfMonth)
        let leadingBlanks = (weekdayOfFirst - calendar.firstWeekday + 7) % 7

        var dates: [Date?] = Array(repeating: nil, count: leadingBlanks)
        for offset in 0..<dayRange.count {
            dates.append(calendar.date(byAdding: .day, value: offset, to: firstOfMonth))
        }
        if fixedSixRows {
            // Always six rows, so months side by side have the same height.
            while dates.count < 42 { dates.append(nil) }
        } else {
            // Only as many rows as needed (saves height for stacked months).
            while dates.count % 7 != 0 { dates.append(nil) }
        }

        let days: [CalendarDay] = dates.enumerated().map { index, date in
            CalendarDay(
                id: index,
                date: date,
                dayNumber: date.map { calendar.component(.day, from: $0) },
                isToday: date.map { calendar.isDate($0, inSameDayAs: today) } ?? false,
                isWeekend: date.map { calendar.isDateInWeekend($0) } ?? false
            )
        }

        let weeks: [CalendarWeek] = stride(from: 0, to: days.count, by: 7).map { start in
            let slice = Array(days[start..<(start + 7)])
            let firstDate = slice.compactMap(\.date).first
            return CalendarWeek(
                id: start / 7,
                weekOfYear: firstDate.map { calendar.component(.weekOfYear, from: $0) },
                days: slice
            )
        }

        return CalendarMonth(
            id: firstOfMonth,
            title: firstOfMonth.formatted(.dateTime.month(.wide).year()),
            shortTitle: firstOfMonth.formatted(.dateTime.month(.abbreviated)),
            yearTitle: firstOfMonth.formatted(.dateTime.year()),
            weekdaySymbols: weekdaySymbols(calendar: calendar),
            weeks: weeks,
            containsToday: calendar.isDate(today, equalTo: firstOfMonth, toGranularity: .month)
        )
    }

    /// Weekday abbreviations ("Mo", "Tu", …) starting with the region's first weekday.
    static func weekdaySymbols(calendar: Calendar) -> [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols.map {
            String($0.replacingOccurrences(of: ".", with: "").prefix(2))
        }
        guard symbols.count == 7 else { return symbols }
        let shift = calendar.firstWeekday - 1
        return Array(symbols[shift...] + symbols[..<shift])
    }
}
