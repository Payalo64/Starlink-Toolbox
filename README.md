# STARLINK TOOLBOX — ПАЯЛЬНИК TECH 🇺🇦

Independent offline JSON structure analysis prototype; not affiliated with SpaceX.

- Web 0.7: open [web/index.html](web/index.html) locally, no external connections.
- Android 0.20.1 alpha: adapted Flutter source, five tabs, UA/EN, local preferences and manually saved summary history, structural JSON comparison and clipboard reports.
- [Android build instructions](flutter/README.md)
- [GitHub Actions](../../actions): automated checks and debug APK artifact if the Android workflow succeeds.

No device connectivity, account access, activation checks or equipment health diagnosis. Aggregate summaries may still be sensitive.
TEST-RESULTS.txt records prior local archive testing, not a new GitHub Actions run. The 0.7.3 build passed Android CI and 24 Flutter tests. User screenshots confirm 0.7.3 launches and opens settings on Android. Import and persistence across restart remain unverified.

## Last confirmed APK
0.20.1 from commit 4a494a1, Android run 49604629141 (64 Flutter tests, permission gate passed), all four workflows green. Artifacts expire 2026-12-29.
- [Debug APK ZIP](https://github.com/Payalo64/Starlink-Toolbox/actions/runs/49604629141/artifacts/16911752266): universal, debug signing.
- [Optimized APK ZIP](https://github.com/Payalo64/Starlink-Toolbox/actions/runs/49604629141/artifacts/16911521788): arm64-v8a 19 MB, armeabi-v7a 17 MB, x86_64 20 MB; release mode with test signing, not production signed.

Each ZIP contains SHA256SUMS.txt and BUILD-INFO.txt. ZIP SHA-256: debug `56064899228e6076fcf90faf1d2a2f9dedbfcfcbe5fed4389d7f5fabc48e93e6`, optimized `680ef32c379df52c7b196fa5ae36d11b4c57061016c462c564b72d96c8500ace`.


Alpha 0.8.1 adds an adaptive offline overview, quick navigation and clearer empty states. It does not display synthetic device telemetry as real data.

Alpha 0.8.2 gives each tab its own scroll widget identity and corrects the dashboard shortcut widget test to require a visible, hit-testable control. Alpha 0.8.1 passed 26 of 27 tests; no APK was generated. Await CI confirmation for 0.8.2.

Alpha 0.8.3 adds native Android launch branding with a static vector mark and consistent dark background before the first Flutter frame, including API 31+ day/night splash resources. Four Python fixture tests run during bootstrap; actual splash rendering and APK compilation require CI/device verification. No artificial startup delay.

Alpha 0.8.3 passed 27 Flutter and four Python tests but failed Android resource linking: a literal color was assigned to a drawable reference. Alpha 0.8.4 replaces it with a shape drawable resource and adds a regression test. CI pending.

Alpha 0.9.0 introduces SQLite for aggregate report history (30 records), transactional writes and one-time legacy migration. No raw JSON or identifiers are retained in the database. Seven SQLite unit tests are added; CI and actual Android migration remain unverified. Database failure uses session-only history instead of reviving stale records. Database is local, not separately encrypted.

Alpha 0.10.0 introduces local file export via Android's system document picker: JSON/TXT/PDF summary and CSV history. Only three aggregate counters are written, and there is no new storage permission. Native file saving and PDF rendering require device testing; CI pending.

Alpha 0.11.0 adds a deterministic local assistant: definitions, three-counter explanations, signed comparison differences and explicit limitations. No AI model, external API or equipment-health inference. Six Dart tests added; CI pending.

## Windows 0.12.0 alpha
Windows x64 Flutter build with local SQLite FFI, system file dialogs and JSON/TXT/CSV exports. PDF remains Android-only. CI generates an unsigned release-mode executable plus DLLs, assets, and checksums; extract the whole ZIP, not just EXE. Visual C++ runtime may be required. No MSI or confirmed Windows execution yet. CI pending.

## Windows MSI 0.13.0 alpha
Adds unsigned WiX 4.0.6 per-machine x64 installer, Start Menu and desktop shortcuts, stable component IDs, major-upgrade metadata, and CI clean install/uninstall checks. Administrator permission required. User data in LOCALAPPDATA is left intact. Upgrade testing and Windows launch pending. Portable ZIP remains separate.

## Alpha 0.14.0 audit pass 1
Independent error tracking for report and preference writes, queued history status and explicit retry of the current snapshot. Four regression tests. This is a targeted audit of persistence, not a complete security or release certification. Windows and Android CI pending.

## Linux 0.15.0 alpha
Linux x64 Ubuntu 24.04 build workflow, XDG-aware SQLite directory, native desktop file export, four path-selection tests and Xvfb startup/database smoke test. Packaging uses tar.gz to retain executable permissions. PDF remains Android-only. Linux CI is unverified; other distributions are not certified.

Confirmed Windows 0.12.0 portable bundle: https://github.com/Payalo64/Starlink-Toolbox/actions/runs/49596763668/artifacts/16907197510 (expires 2026-12-29). Build passed; actual interactive Windows launch not confirmed.

## Alpha 0.16.0 release preparation
Manual workflow dispatch creates an unpublished prerelease draft only after successful Android, Windows, Linux and Web push runs from the same main-branch commit. It verifies CI file hashes, packages portable Windows ZIP, debug APK, MSI and Linux tar.gz, and adds SHA256SUMS.txt. Review and publish manually. No signing credentials configured. The workflow itself has not yet been executed.

## Alpha 0.17.0 mobile UI and package size
Compact dashboard and navigation, separate About dialog, two widget tests and Android release-mode ABI split APKs in a separate test artifact. Universal debug artifact is retained for release-draft compatibility. Optimized APKs use generated debug signing, not production signing; actual sizes and compatibility require CI and device checks. User screenshots establish 0.14.0 installation, dashboard and settings, but not persistence, PDF export or full acceptance.

## Alpha 0.18.0 local module self-check
Settings includes six synthetic checks: JSON parsing, invalid input rejection, comparison, report payload generation, local assistant and isolated in-memory SQLite. Reports pass/fail/skip; no source JSON or history records accessed by the self-check. Does not certify file picker, PDF, durable persistence or equipment. Three regression tests. CI pending.

## Alpha 0.19.0 privacy pass
Explicit Android backup and cleartext configuration, Android 12+ backup exclusions, optimized APK permission checks, bounded byte buffer and 15-second idle read timeout. See [privacy scope](flutter/PRIVACY.md). Three new tests across Dart and Python. CI pending. This is not a full security certification.

## Alpha 0.20.0
Bilingual in-app guide, [Ukrainian user manual](flutter/USER-GUIDE-UA.md), synthetic fixtures and [beta acceptance checklist](flutter/TESTING.md). Android build now uses Gradle cache and bounded retries for HTTP 429 only (0.18.0 failure was dependency rate limiting, not a test failure). Three guide tests added. Release approval still pending.

## Alpha 0.20.1 fixes
- Android CI: 0.17.0, 0.19.0 and 0.20.0 failed in the optimized release build because Android lint crashed on file_selector_android (`lintVitalAnalyzeRelease`, NoSuchMethodError); only 0.18.0 was HTTP 429. Tests and the debug APK had passed. `lintVital*` tasks were temporarily disabled in 0.20.1; the JDK 21 fix restores release lint in subsequent builds.
- Version comes from pubspec.yaml in CI and from one Dart constant in the app.
- Web: printing keeps the report until the browser reports `afterprint` (mobile browsers may return from `print()` early); clearing history needs confirmation and is disabled when history is empty.
- Flutter: no permanently disabled retry button when the database failed to open; Copy CSV matches the CSV file.


## Alpha 0.21.0 stabilization
- JDK 21 replaces the temporary Android release lint workaround (verified on dab2f29, run 49613276771).
- Release rehearsal 49614063412 passed eight package integrity tests and all seven SHA-256 checks for 0.20.1.
- Release integrity tests now run in Web checks CI on each change.
- Version 0.21.0 requires fresh CI and physical acceptance; 0.20.1 remains the previously verified test package. No production signing or public release implied.
