# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- Large widget: larger day font and navigation buttons to make better use
  of the available space.
- Medium widget: slightly smaller "today" circle so it no longer touches
  the neighboring dates.

### Fixed

- Medium widget: two-digit dates no longer run together. Smaller day font,
  added column spacing and tighter spacing between months.

## [1.0.0] - 2026-12-03

### Added

- Widget showing the previous, current and next month in three sizes:
  Medium (side by side, compact), Large (stacked, with week numbers) and
  Extra Large (side by side, with week numbers).
- Month navigation in the widget (‹ Today ›) using App Intents. The widget
  returns to the current month automatically at midnight.
- Companion app with a six-month view (two months back, the current month,
  three months ahead), navigation buttons and keyboard shortcuts
  (← / →, ⌘T).
- Clicking the widget opens the app on the current month.
- English and German localization. First weekday, week numbering and
  month names follow the system's region settings.
- Monochrome-friendly rendering of "today" on the desktop.
- App icon.

[Unreleased]: https://github.com/HFranz/multi-month-calendar-macos/compare/v1.0.0...HEAD
[1.0.0]: https://github.com/HFranz/multi-month-calendar-macos/releases/tag/v1.0.0
