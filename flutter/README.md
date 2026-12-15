# Flutter alpha (Android, Windows, Linux)

Current version: see `version` in pubspec.yaml and `lib/app_version.dart`. Sections below are the change history, oldest first.

Adapted Flutter source from the offline 0.7 prototype. The UI has been simplified for the first build; structural analysis, comparison, manually saved summary history, local preferences, and clipboard exports are retained. No network connection or hardware APIs.

Run `bash flutter/bootstrap.sh /path/to/new/project` at the repository root, then `cd /path/to/new/project && flutter build apk --debug`. The generated Android application ID is ua.payalnik.starlink_toolbox. This is a debug build, not a release-signed APK.

GitHub Actions runs analyzer and tests before building. Native execution and real Android storage still require verification.

## Build fix 0.7.2
First Android run failed in file_picker:checkDebugAarMetadata: old picker uses compileSdk 34, lifecycle plugin requires 36+. Upgraded picker to 11.0.3, migrated to its static API, and pinned the Flutter version observed in the first run. CI resolved the SDK metadata conflict but failed to compile GeneratedPluginRegistrant.java because FilePickerPlugin could not be found. No changes to hardware support.

## Build fix 0.7.3
Replace file_picker with flutter.dev file_selector 1.1.0 and XFile streaming API. Keep strict UTF-8 and the 5 MiB limit. Add five stream-input tests. Android CI run 49588535226 passed all 24 tests and built the APK.

## Alpha 0.8.0
Adds confirmation before clearing history, localized structure labels and privacy guidance. CI packages SHA256SUMS.txt and BUILD-INFO.txt with the APK. Await CI and physical-device testing.

## Alpha 0.8.1
Adds an adaptive offline overview with actual report and history counts, local storage status, empty-state help, and shortcuts. No fabricated telemetry. Adds three widget tests. Android CI pending. User screenshots confirm 0.7.3 starts and opens settings; import and persistence across restart remain unverified.

## Alpha 0.8.2
Android 0.8.0 built successfully (run 49590254664). Alpha 0.8.1 passed 26/27 tests; the shortcut test tapped an off-screen widget. Use ensureVisible and verify hit testing before tapping; isolate tab scroll state using ValueKey. CI pending.

## Alpha 0.8.3
Native Android splash resources for pre-31 and API 31+ day/night modes; no added startup delay or new dependencies. Four Python fixture tests for resource generation, manifest preservation and idempotence. CI pending. Actual platform rendering requires physical device checks.

## Alpha 0.8.4
Run 49592312304 passed 27 Flutter and four Python tests, but failed :app:processDebugResources because the splash layer's android:drawable was a literal #0B1422. Use a separate rectangular shape drawable and reference it from both legacy layer lists. Add a regression test for reference types and the shape color. Five Python tests expected; Android CI pending.

## Alpha 0.9.0
Use sqflite 2.4.7 with transactional snapshots and atomic one-time migration of the legacy three-counter history. Keep preferences for language/theme. Add seven SQLite FFI tests. No raw imported values, keys, or filenames stored. SQLite is not independently encrypted. CI pending.

## Alpha 0.10.0
Android document picker export of three-counter summaries as JSON, TXT and PDF, plus CSV history. Uses Android PdfDocument and system fonts without new storage permissions or cloud APIs. Users choose their destination; cloud document providers may sync files. Five Dart payload tests; Android picker, PDF rendering, and write behavior require device verification. Native export is Android-only for now.

## Alpha 0.11.0
Rule-based local assistant with selectable help topics, aggregate summaries and comparison explanations. It is not a generative AI system. Six unit tests added. Android CI pending.

## Alpha 0.12.0
Windows x64 bootstrap and CI, per-user SQLite in LOCALAPPDATA/PayalnikTech/StarlinkToolbox, native desktop save dialog for JSON/TXT/CSV. Android PDF export unchanged. From PowerShell with Flutter and Visual Studio desktop C++ tools: `./flutter/bootstrap-windows.ps1 -Destination C:/temp/toolbox-win`, then `flutter build windows --release` in the generated project. Keep the entire output directory. CI and desktop launch pending.

## Alpha 0.13.0
Windows MSI generator with four Python fixture tests, embedded cabinet, stable component identities, major-upgrade metadata and shortcuts. Windows CI builds and attempts clean install/uninstall before publishing MSI. MSI is unsigned and per-machine. User data is not deleted by uninstall. Upgrade and launch validation pending.

## Alpha 0.14.0
Fix a shared persistence error flag that allowed a successful preference write to obscure a failed history write. Track queued history writes and allow retry when SQLite is open. Four unit tests. Remaining checks: physical-device file import/export, process interruption, Windows installation/upgrade and release signing.

## Alpha 0.15.0
Linux desktop build via bootstrap-linux.sh and CI. Store SQLite under absolute XDG_DATA_HOME or HOME/.local/share/payalnik-tech/starlink-toolbox. Linux ZIP artifact contains a tar.gz bundle and checksum. CI checks shared libraries and attempts Xvfb launch with an isolated home and database path. Four path tests. Desktop file export is JSON/TXT/CSV; PDF remains Android-only. CI pending.

## Alpha 0.16.0
Manual release-draft workflow requires source commit SHA and four matching successful run IDs. It downloads artifacts, validates checksums, assembles versioned assets and creates an unpublished prerelease draft. No overwrite, no automatic public release. Android debug signing and unsigned Windows binaries remain explicit limitations.

## Alpha 0.17.0
Compact dashboard, smaller status banner and navigation bar, separate About dialog. Two new widget tests. Android CI additionally builds split release-mode APKs for arm64-v8a, armeabi-v7a and x86_64 using test signing only. Size measurements pending. Debug APK remains the release draft input. Device screenshots of 0.14.0 confirm launch and settings only.

## Alpha 0.18.0
Settings self-check runs synthetic fixtures and an isolated in-memory SQLite round trip. It never modifies the real history. Six checks and three automated tests. Native device results remain unverified.

## Alpha 0.19.0
Privacy hardening: Android backup/transfer exclusions and cleartext restriction, release-mode APK permission inspection, file stream idle timeout and bounded byte buffer. Two Dart tests and one Android XML fixture test. Debug builds may have network permission for tooling; actual merged optimized APK permissions require CI. See PRIVACY.md.

## Alpha 0.20.0
Bilingual guide, synthetic sample files, documented acceptance gates, Gradle caching and bounded retry for repository HTTP 429. Three guide tests. No claim of beta readiness until acceptance checks are actually complete.

## Alpha 0.20.1
Android CI had failed since 0.17.0 (except 0.18.0, which hit HTTP 429): the debug APK and all tests succeeded, but the optimized release build stopped in `:file_selector_android:lintVitalAnalyzeRelease` because Android lint crashed with NoSuchMethodError while parsing the plugin's FileUtils.java. This is a lint defect, not an application error. Bootstrap now disables only `lintVital*` tasks in the generated project (`android_build/lint_workaround.py`, three Python tests). Version is read from pubspec.yaml by all CI workflows and shown in the app from `lib/app_version.dart`; a Dart test checks they match. History retry is shown only when the database is open; otherwise the app explains that history is session-only until restart. Copy CSV uses the same validated export as the CSV file.

