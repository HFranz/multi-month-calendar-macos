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
//  ContentView.swift
//  Six months: two back, the current month, three ahead (3 × 2 grid).
//  Navigation moves by one month at a time.
//

import SwiftUI

struct ContentView: View {
    @State private var center = Date()

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            MultiMonthView(
                months: CalendarBuilder.months(around: center, offsets: -2...3),
                layout: .grid(columns: 3),
                style: .large
            )
            .padding(16)
            .background(.background.secondary, in: RoundedRectangle(cornerRadius: 16))

            HStack(spacing: 8) {
                Button { shift(by: -1) } label: {
                    Image(systemName: "chevron.left")
                }
                .keyboardShortcut(.leftArrow, modifiers: [])
                .help(Text("Previous month"))
                .accessibilityLabel(Text("Previous month"))

                Button("Today") { center = Date() }
                    .keyboardShortcut("t", modifiers: .command)

                Button { shift(by: 1) } label: {
                    Image(systemName: "chevron.right")
                }
                .keyboardShortcut(.rightArrow, modifiers: [])
                .help(Text("Next month"))
                .accessibilityLabel(Text("Next month"))

                Spacer()
            }

            Text("To add the widget: right-click the desktop → “Edit Widgets…” → search for “Multi-Month Calendar” and choose Medium, Large or Extra Large.")
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Divider()

            // License notice (GPLv3, section 5d: "Appropriate Legal Notices")
            HStack(spacing: 4) {
                Text(verbatim: "© 2026 Heinrich Franz ·")
                Text("Free software under the GNU General Public License v3 or later, without any warranty.")
                Link("License", destination: URL(string: "https://www.gnu.org/licenses/gpl-3.0.html")!)
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(width: 820)
        // Widget clicked while the app is already open: jump back to today
        .onOpenURL { _ in center = Date() }
    }

    private func shift(by months: Int) {
        center = Calendar.autoupdatingCurrent.date(byAdding: .month, value: months, to: center) ?? center
    }
}

#Preview {
    ContentView()
}
