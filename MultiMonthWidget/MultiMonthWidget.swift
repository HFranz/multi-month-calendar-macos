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
//  MultiMonthWidget.swift
//  Widget: previous, current and next month, with month navigation.
//

import AppIntents
import OSLog
import SwiftUI
import WidgetKit

/// Log output in the Console app: filter by "Subsystem: io.github.hfranz.MultiMonthCalendar"
let widgetLog = Logger(subsystem: "io.github.hfranz.MultiMonthCalendar", category: "Widget")

// MARK: - Navigation: stored month offset

/// Stores how many months the user has navigated away from the current month.
/// The offset is only valid on the day it was set: from midnight onwards
/// `offset(for:)` returns 0 again.
///
/// The intent runs in the widget extension's process, so the extension's
/// UserDefaults are sufficient (no App Group required).
enum MonthOffsetStore {
    private static let offsetKey = "monthOffset"
    private static let dayKey = "monthOffsetDay"
    private static var defaults: UserDefaults { .standard }

    static func offset(for date: Date = Date(), calendar: Calendar = .autoupdatingCurrent) -> Int {
        guard
            let day = defaults.object(forKey: dayKey) as? Date,
            calendar.isDate(day, inSameDayAs: date)
        else { return 0 }
        return defaults.integer(forKey: offsetKey)
    }

    /// `delta == 0` jumps back to today.
    static func shift(by delta: Int, calendar: Calendar = .autoupdatingCurrent) {
        let now = Date()
        let newOffset = delta == 0 ? 0 : offset(for: now, calendar: calendar) + delta
        defaults.set(newOffset, forKey: offsetKey)
        defaults.set(now, forKey: dayKey)
        widgetLog.debug("Offset stored: \(newOffset, privacy: .public)")
    }
}

struct ShiftMonthIntent: AppIntent {
    static var title: LocalizedStringResource = "Change Month"
    static var isDiscoverable: Bool = false

    @Parameter(title: "Months")
    var delta: Int

    init() {}

    init(delta: Int) {
        self.delta = delta
    }

    func perform() async throws -> some IntentResult {
        widgetLog.debug("ShiftMonthIntent performed, delta = \(delta, privacy: .public)")
        MonthOffsetStore.shift(by: delta)
        // No extra reloadTimelines(): WidgetKit reloads after a button intent
        // anyway, and a second reload only adds latency.
        return .result()
    }
}

// MARK: - Timeline

struct MonthsEntry: TimelineEntry {
    /// Render date, also used as "today"
    let date: Date
    /// Months navigated relative to the current month
    var monthOffset: Int = 0
}

struct MonthsProvider: TimelineProvider {

    func placeholder(in context: Context) -> MonthsEntry {
        MonthsEntry(date: Date())
    }

    func getSnapshot(in context: Context, completion: @escaping (MonthsEntry) -> Void) {
        let now = Date()
        completion(MonthsEntry(date: now, monthOffset: MonthOffsetStore.offset(for: now)))
    }

    /// One entry for now (with the current navigation offset) plus one per
    /// midnight for the next seven days with offset 0. This makes the widget
    /// return to the current month at midnight on its own.
    func getTimeline(in context: Context, completion: @escaping (Timeline<MonthsEntry>) -> Void) {
        let calendar = Calendar.autoupdatingCurrent
        let now = Date()

        let offset = MonthOffsetStore.offset(for: now)
        widgetLog.debug("Timeline created, offset = \(offset, privacy: .public)")

        var entries = [MonthsEntry(date: now, monthOffset: offset)]
        var day = calendar.startOfDay(for: now)
        for _ in 0..<7 {
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            entries.append(MonthsEntry(date: next, monthOffset: 0))
            day = next
        }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}

// MARK: - Widget

struct MultiMonthWidget: Widget {
    static let kind = "MultiMonthWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: Self.kind, provider: MonthsProvider()) { entry in
            MultiMonthWidgetView(entry: entry)
        }
        .configurationDisplayName("Three Months")
        .description("Previous, current and next month at a glance, with month navigation.")
        .supportedFamilies([.systemMedium, .systemLarge, .systemExtraLarge])
    }
}

struct MultiMonthWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: MonthsEntry

    var body: some View {
        let calendar = Calendar.autoupdatingCurrent
        let center = calendar.date(byAdding: .month, value: entry.monthOffset, to: entry.date) ?? entry.date

        // Stacked months (large widget) use only as many week rows as needed
        let months = CalendarBuilder.months(
            around: center,
            today: entry.date,
            fixedSixRows: family != .systemLarge
        )

        VStack(alignment: .leading, spacing: 6) {
            content(for: months)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .clipped()
                // Immediate feedback: the area is dimmed on click until
                // the new content is ready.
                .invalidatableContent()
                // No cross-fade or numeric animations when navigating
                .contentTransition(.identity)
                .transaction { transaction in
                    transaction.disablesAnimations = true
                    transaction.animation = nil
                }

            // Navigation at the bottom, as in the app. It takes priority over
            // the calendar so it is never clipped when space is tight.
            MonthNavigation(isAtToday: entry.monthOffset == 0, size: navigationSize)
                .layoutPriority(1)
        }
        .containerBackground(.fill.tertiary, for: .widget)
        // Clicking outside the buttons opens the app on the current month
        .widgetURL(URL(string: "multimonthcalendar://today"))
    }

    private var navigationSize: CGFloat {
        switch family {
        case .systemExtraLarge: return 14
        case .systemLarge: return 11
        default: return 10
        }
    }

    @ViewBuilder
    private func content(for months: [CalendarMonth]) -> some View {
        switch family {
        case .systemLarge:
            MultiMonthView(months: months, layout: .column, style: .stacked)
        case .systemExtraLarge:
            MultiMonthView(months: months, layout: .row, style: .large)
        default:
            MultiMonthView(months: months, layout: .row, style: .compact)
        }
    }
}

/// ‹  Today  ›  (as in the app, left-aligned).
/// Circle and capsule backgrounds keep the buttons visible in dark mode
/// and in the monochrome desktop rendering.
private struct MonthNavigation: View {
    let isAtToday: Bool
    /// Font size; buttons are 1.5 × as tall
    let size: CGFloat

    var body: some View {
        HStack(spacing: size * 0.4) {
            Button(intent: ShiftMonthIntent(delta: -1)) {
                Image(systemName: "chevron.left")
                    .font(.system(size: size * 0.8, weight: .bold))
                    .frame(width: size * 1.5, height: size * 1.5)
                    .background(Circle().fill(.quaternary))
                    .contentShape(Circle())
            }
            .accessibilityLabel(Text("Previous month"))

            Button(intent: ShiftMonthIntent(delta: 0)) {
                Text("Today")
                    .font(.system(size: size * 0.9, weight: .semibold))
                    .lineLimit(1)
                    .padding(.horizontal, size * 0.7)
                    .frame(height: size * 1.5)
                    .background(Capsule().fill(.quaternary))
                    .contentShape(Capsule())
            }
            .opacity(isAtToday ? 0.45 : 1)

            Button(intent: ShiftMonthIntent(delta: 1)) {
                Image(systemName: "chevron.right")
                    .font(.system(size: size * 0.8, weight: .bold))
                    .frame(width: size * 1.5, height: size * 1.5)
                    .background(Circle().fill(.quaternary))
                    .contentShape(Circle())
            }
            .accessibilityLabel(Text("Next month"))

            Spacer(minLength: 0)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.primary)
    }
}

// MARK: - Previews

#Preview("Medium", as: .systemMedium) {
    MultiMonthWidget()
} timeline: {
    MonthsEntry(date: .now)
}

#Preview("Large", as: .systemLarge) {
    MultiMonthWidget()
} timeline: {
    MonthsEntry(date: .now)
    MonthsEntry(date: .now, monthOffset: 2)
}

#Preview("Extra Large", as: .systemExtraLarge) {
    MultiMonthWidget()
} timeline: {
    MonthsEntry(date: .now)
}
