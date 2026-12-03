<p align="center">
  <img src="docs/social-preview.png" alt="Multi-Month Calendar: macOS widget showing the previous, current and next month" width="100%">
</p>

<h1 align="center">Multi-Month Calendar for macOS</h1>

<p align="center">
  <a href="https://github.com/HFranz/multi-month-calendar-macos/actions/workflows/build.yml"><img src="https://github.com/HFranz/multi-month-calendar-macos/actions/workflows/build.yml/badge.svg" alt="Build"></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-GPLv3-blue.svg" alt="License: GPL v3"></a>
  <img src="https://img.shields.io/badge/macOS-14%2B-lightgrey.svg" alt="macOS 14+">
</p>

A desktop and Notification Center widget for macOS that shows the **previous, current and next month** at a glance, with month navigation. The companion app shows six months.

Requires macOS 14 or later. The layout was designed for macOS 27.

## Screenshots

<p>
  <img src="docs/screenshots/widget-large.png" alt="Large widget with three stacked months and week numbers" width="340">
  &nbsp;
  <img src="docs/screenshots/widget-medium.png" alt="Medium widget with three months side by side" width="340">
</p>

<p>
  <img src="docs/screenshots/app.png" alt="Companion app showing six months" width="700">
</p>

## Contents

```
MultiMonthCalendar.xcodeproj
MultiMonthCalendar/        Container app (six-month view, app icon, URL scheme multimonthcalendar://)
Shared/                    Calendar logic and SwiftUI views, included in both targets
  CalendarModel.swift      Month grid, week numbers, weekends, "today"
  MonthViews.swift         MonthGridView, MultiMonthView, size styles
  Localizable.xcstrings    UI strings in English (source language) and German
MultiMonthWidget/          WidgetKit extension
  MultiMonthWidget.swift   Timeline provider, widget, navigation intent, previews
```

## Widget sizes

| Size        | Layout                                                    |
|-------------|-----------------------------------------------------------|
| Medium      | Three months side by side, compact, no week numbers       |
| Large       | Three months stacked vertically (chronological), with week numbers |
| Extra Large | Three months side by side, large, with week numbers       |

The first day of the week, week numbering (ISO 8601 in Germany) and month names follow the system's region settings.
The timeline contains one entry per midnight for the next seven days, so the "today" marker moves on time without the widget having to reload.
When macOS renders the widget in monochrome (desktop in the background), "today" is shown as a ring instead of a filled red circle.

## Month navigation

At the bottom of the widget there are three buttons, just like in the app: ‹ (previous month), **Today**, › (next month).
"Today" is dimmed while the widget shows the current month.

How it works (all in `MultiMonthWidget.swift`):

- `ShiftMonthIntent` (an `AppIntent`) is triggered via `Button(intent:)` and runs inside the widget extension.
- `MonthOffsetStore` stores the month offset together with the day it was set (in the extension's `UserDefaults`).
- The offset is only valid for that day. Timeline entries from midnight onwards use offset 0, so the widget automatically returns to the current month.
- The red highlight (month title, today's date) only appears while the actual current month is visible.
- Animations are disabled and the content is dimmed immediately on click (`invalidatableContent()`). The remaining delay of roughly half a second to a second is caused by WidgetKit itself.

## App

The app shows six months in a 3 × 2 grid: two months back, the current month and three months ahead.
‹ / › (or the arrow keys) move by one month, **Today** (⌘T) jumps back.
Clicking the widget outside its buttons opens the app on the current month.
Closing the window quits the app.

## Languages

English is the source language, German is translated (String Catalogs `Localizable.xcstrings` and `InfoPlist.xcstrings`).
Month names, weekdays, the first day of the week and week numbers follow the system settings anyway.
Any other system language falls back to English.

## Privacy

The app and the widget do not use the network, do not read your calendars and collect no data.
Both run in the macOS App Sandbox without any additional entitlements.
The only stored value is the widget's month offset, kept locally in the extension's `UserDefaults`.

## Building and installing

1. Open `MultiMonthCalendar.xcodeproj` in Xcode.
2. Select your team for **both** targets under *Signing & Capabilities* (a free Personal Team is sufficient).
   Without a valid signature, macOS often does not show the widget in the gallery.
3. Change the bundle identifiers to your own namespace, e.g. `com.example.MultiMonthCalendar` and `com.example.MultiMonthCalendar.Widget`. The widget's identifier must start with the app's identifier.
4. Run the **MultiMonthCalendar** scheme (⌘R) once.
5. Right-click the desktop → "Edit Widgets…" → search for "Multi-Month Calendar".

For permanent use, create an archive via *Product → Archive* and export it:

- with a paid Apple Developer account: *Distribute App → Direct Distribution* (signed with Developer ID and notarized),
- with a free Personal Team: *Distribute App → Debugging*.

Then move the app to `/Applications` and launch it once.

## Updating

1. Increase the build number (*General → Identity → Build*) in both targets.
2. Build, replace the app in `/Applications` and launch it once.
3. If the widget still shows the old version: `killall NotificationCenter chronod`, or remove the widget and add it again.

To check which version of the extension is registered:

```bash
pluginkit -mAvvv -p com.apple.widgetkit-extension | grep -A4 MultiMonth
```

Old copies (e.g. in `~/Library/Developer/Xcode/DerivedData`) can confuse macOS and should be deleted.

### Missing icon in the widget gallery

The widget extension needs its own app icon (`ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` and `Assets.xcassets` in its resources). Both are already set in this project.
If the gallery still shows no icon, macOS is most likely using a cached image. Re-register the app and clear the icon caches:

```bash
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f -R -trusted /Applications/MultiMonthCalendar.app
sudo rm -rf /Library/Caches/com.apple.iconservices.store
sudo find /private/var/folders/ \( -name com.apple.dock.iconcache -o -name com.apple.iconservices \) -exec rm -rf {} + 2>/dev/null
killall Dock NotificationCenter chronod
```

Then restart the Mac.

## Changelog

See [`CHANGELOG.md`](CHANGELOG.md).

## Contributing

Bug reports and feature requests are welcome via [GitHub Issues](https://github.com/HFranz/multi-month-calendar-macos/issues).
When adding user-facing text, please add the German translation to `Localizable.xcstrings` as well.
By contributing, you agree that your contributions are licensed under GPL-3.0-or-later.

## License

Copyright (C) 2026 Heinrich Franz

This program is free software: you can redistribute it and/or modify
it under the terms of the GNU General Public License as published by
the Free Software Foundation, either version 3 of the License, or
(at your option) any later version.

This program is distributed in the hope that it will be useful,
but WITHOUT ANY WARRANTY; without even the implied warranty of
MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
GNU General Public License for more details.

The full license text is in [`LICENSE`](LICENSE)
(see also <https://www.gnu.org/licenses/gpl-3.0.html>).

SPDX-License-Identifier: `GPL-3.0-or-later`
