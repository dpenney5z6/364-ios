# 364 — Every Day Your Way
Native SwiftUI local prototype. Requires Xcode and iOS 17+.

## Run
1. On a Mac, create a new Xcode iOS App project named App364, SwiftUI interface, Swift language, no storage template.
2. Delete the generated App and ContentView Swift files from the target. Add Sources/App364.swift to the app target.
3. Set deployment target to iOS 17 or later. Select your signing team for physical-device testing.
4. Run on an iPhone simulator first, then a device. Archive and upload to TestFlight only after testing.

## Implemented in source
Calendar or custom start date, 13 x 28 tracking days, daily binary or numeric entries, historical edits, goal editing and archiving, weekly/monthly/year statistics with prorated targets, local persistence, light/dark/system appearance.

## Limitations and next work
Syntax parsed on Linux only; SwiftUI type checking, compilation and device testing require Xcode. No authentication, iCloud, reminders, subscription, annual rollover, or reflection-day entry yet. Data stored locally in UserDefaults; not production-grade storage. Goal target edits recalculate prior results; implement effective-dated goal revisions before launch. Numerical goals aggregate amounts without unit labels. Calendar weeks are relative to start date, not necessarily Monday. Goals created midyear start on creation day. Future days cannot be logged. No explicit missed-vs-unlogged distinction. Add accessibility, localization, privacy disclosures, account deletion, secure backend and automated tests before release.

## Smoke test checklist
Start each calendar mode; confirm day 28 to next month and day 364 boundary; create daily binary and weekly numeric goals; edit prior eligible days; verify future entries blocked; archive a goal and verify historical entries remain; change target and verify recalculation; relaunch and confirm persistence; switch themes; verify statistics against hand calculations.

## Windows / Codemagic
Upload the extracted contents to the root of a private GitHub repository. The included codemagic.yaml generates the Xcode project using XcodeGen and attempts an unsigned simulator compile. No Apple credentials are needed for this check. It does not produce a TestFlight build. After successful compilation, configure a unique bundle identifier (the current com.example.app364 is a placeholder), Apple signing, app icon and a signed distribution workflow. The cloud workflow has not been executed or verified on macOS.
