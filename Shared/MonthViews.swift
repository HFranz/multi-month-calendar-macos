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
//  MonthViews.swift
//  Shared by the app and the widget extension.
//

import SwiftUI
import WidgetKit

// MARK: - Size styles

struct CalendarStyle {
    var dayFontSize: CGFloat
    var titleFontSize: CGFloat
    var showWeekNumbers: Bool
    var rowSpacing: CGFloat
    var columnSpacing: CGFloat
    /// Horizontal gap between months placed side by side
    var monthSpacing: CGFloat

    /// Medium widget: three months side by side
    static let compact = CalendarStyle(dayFontSize: 9, titleFontSize: 11, showWeekNumbers: false, rowSpacing: 1, columnSpacing: 1.5, monthSpacing: 8)
    /// Large widget: three months stacked, height is the constraint
    static let stacked = CalendarStyle(dayFontSize: 12, titleFontSize: 12, showWeekNumbers: true, rowSpacing: 1, columnSpacing: 4, monthSpacing: 0)
    /// Extra large widget and app window
    static let large = CalendarStyle(dayFontSize: 15, titleFontSize: 16, showWeekNumbers: true, rowSpacing: 5, columnSpacing: 4, monthSpacing: 20)

    /// Fixed widths so the columns of stacked months line up exactly
    var weekNumberWidth: CGFloat { dayFontSize * 1.6 }
    var sideTitleWidth: CGFloat { dayFontSize * 3.8 }
}

enum MultiMonthLayout {
    /// All months side by side, each with its own title and weekday row
    case row
    /// All months stacked (chronological), one shared weekday row at the top,
    /// month name to the left of each month
    case column
    /// Grid with n columns, chronological row by row (app: six months in 3 × 2)
    case grid(columns: Int)
}

// MARK: - Multiple months

/// `accessory` is an optional extra view.
/// .row: to the right of the last month's title.
/// .column: top left, next to the weekday row.
struct MultiMonthView<Accessory: View>: View {
    let months: [CalendarMonth]
    let layout: MultiMonthLayout
    let style: CalendarStyle
    let accessory: () -> Accessory

    init(
        months: [CalendarMonth],
        layout: MultiMonthLayout,
        style: CalendarStyle,
        @ViewBuilder accessory: @escaping () -> Accessory
    ) {
        self.months = months
        self.layout = layout
        self.style = style
        self.accessory = accessory
    }

    var body: some View {
        switch layout {
        case .row:
            HStack(alignment: .top, spacing: style.monthSpacing) {
                ForEach(months) { month in
                    if month.id == months.last?.id {
                        MonthGridView(month: month, style: style, accessory: accessory)
                    } else {
                        MonthGridView(month: month, style: style)
                    }
                }
            }
        case .grid(let columns):
            VStack(alignment: .leading, spacing: style.dayFontSize * 1.5) {
                ForEach(Array(rows(columns: columns).enumerated()), id: \.offset) { _, row in
                    HStack(alignment: .top, spacing: style.monthSpacing) {
                        ForEach(row) { month in
                            MonthGridView(month: month, style: style)
                        }
                    }
                }
            }
        case .column:
            VStack(alignment: .leading, spacing: 3) {
                if let first = months.first {
                    HStack(spacing: style.columnSpacing) {
                        // Placeholder as wide as the month name column, so the
                        // weekdays line up with the days even without an accessory
                        ZStack(alignment: .leading) {
                            Color.clear.frame(width: style.sideTitleWidth, height: 1)
                            accessory()
                        }
                        .frame(width: style.sideTitleWidth, alignment: .leading)
                        WeekdayHeader(symbols: first.weekdaySymbols, style: style, leadingWidth: 0)
                    }
                }
                ForEach(Array(months.enumerated()), id: \.element.id) { index, month in
                    if index > 0 { Divider() }
                    HStack(alignment: .top, spacing: style.columnSpacing) {
                        SideTitle(month: month, style: style)
                        WeekRows(month: month, style: style)
                    }
                }
            }
        }
    }
}

extension MultiMonthView {
    /// Splits the months into rows of `columns` months each.
    func rows(columns: Int) -> [[CalendarMonth]] {
        let size = max(columns, 1)
        return stride(from: 0, to: months.count, by: size).map {
            Array(months[$0..<min($0 + size, months.count)])
        }
    }
}

extension MultiMonthView where Accessory == EmptyView {
    init(months: [CalendarMonth], layout: MultiMonthLayout, style: CalendarStyle) {
        self.init(months: months, layout: layout, style: style) { EmptyView() }
    }
}

// MARK: - Single month with title (for .row and .grid)

struct MonthGridView<Accessory: View>: View {
    let month: CalendarMonth
    let style: CalendarStyle
    let accessory: () -> Accessory

    init(month: CalendarMonth, style: CalendarStyle, @ViewBuilder accessory: @escaping () -> Accessory) {
        self.month = month
        self.style = style
        self.accessory = accessory
    }

    var body: some View {
        VStack(alignment: .leading, spacing: style.rowSpacing + 2) {
            HStack(spacing: 4) {
                Text(month.title)
                    .font(.system(size: style.titleFontSize, weight: .semibold))
                    .foregroundStyle(month.containsToday ? Color.red : Color.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                accessory()
            }

            WeekdayHeader(symbols: month.weekdaySymbols, style: style, leadingWidth: 0)
            WeekRows(month: month, style: style)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

extension MonthGridView where Accessory == EmptyView {
    init(month: CalendarMonth, style: CalendarStyle) {
        self.init(month: month, style: style) { EmptyView() }
    }
}

// MARK: - Building blocks

private struct SideTitle: View {
    let month: CalendarMonth
    let style: CalendarStyle

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(month.shortTitle)
                .font(.system(size: style.titleFontSize, weight: .semibold))
                .foregroundStyle(month.containsToday ? Color.red : Color.primary)
            Text(month.yearTitle)
                .font(.system(size: style.titleFontSize * 0.85))
                .foregroundStyle(.secondary)
        }
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .frame(width: style.sideTitleWidth, alignment: .leading)
    }
}

private struct WeekdayHeader: View {
    let symbols: [String]
    let style: CalendarStyle
    /// Leading placeholder width (month name in the .column layout), 0 = none
    let leadingWidth: CGFloat

    var body: some View {
        HStack(spacing: style.columnSpacing) {
            if leadingWidth > 0 {
                Color.clear.frame(width: leadingWidth, height: 1)
            }
            if style.showWeekNumbers {
                Text("Wk", comment: "Column header: calendar week number")
                    .font(.system(size: style.dayFontSize * 0.7, weight: .medium))
                    .foregroundStyle(.tertiary)
                    .frame(width: style.weekNumberWidth)
            }
            ForEach(Array(symbols.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.system(size: style.dayFontSize * 0.85, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

private struct WeekRows: View {
    let month: CalendarMonth
    let style: CalendarStyle

    var body: some View {
        VStack(spacing: style.rowSpacing) {
            ForEach(month.weeks) { week in
                HStack(spacing: style.columnSpacing) {
                    if style.showWeekNumbers {
                        Text(week.weekOfYear.map { String($0) } ?? " ")
                            .font(.system(size: style.dayFontSize * 0.7))
                            .monospacedDigit()
                            .foregroundStyle(.tertiary)
                            .frame(width: style.weekNumberWidth)
                    }
                    ForEach(week.days) { day in
                        DayCell(day: day, style: style)
                    }
                }
            }
        }
    }
}

// MARK: - Single day

private struct DayCell: View {
    let day: CalendarDay
    let style: CalendarStyle

    /// On the desktop, background widgets are rendered in monochrome ("vibrant").
    /// White text on a red circle would be invisible there, so "today" is
    /// drawn as a ring instead.
    @Environment(\.widgetRenderingMode) private var renderingMode

    private var isFullColor: Bool { renderingMode == .fullColor }

    var body: some View {
        Text(day.dayNumber.map { String($0) } ?? " ")
            .font(.system(size: style.dayFontSize, weight: day.isToday ? .bold : .regular))
            .monospacedDigit()
            .foregroundStyle(foreground)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .frame(maxWidth: .infinity)
            .background {
                if day.isToday {
                    let size = style.dayFontSize * (style.showWeekNumbers ? 1.6 : 1.45)
                    if isFullColor {
                        Circle().fill(Color.red).frame(width: size, height: size)
                    } else {
                        Circle().strokeBorder(lineWidth: 1.2).frame(width: size, height: size)
                    }
                }
            }
    }

    private var foreground: Color {
        if day.isToday { return isFullColor ? .white : .primary }
        if day.isWeekend { return .secondary }
        return .primary
    }
}
