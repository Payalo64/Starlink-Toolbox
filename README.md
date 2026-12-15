# STARLINK TOOLBOX — ПАЯЛЬНИК TECH 🇺🇦

Independent offline JSON structure analysis prototype; not affiliated with SpaceX.

- Web 0.7: open [web/index.html](web/index.html) locally, no external connections.
- Android 0.8.3 alpha (CI pending): adapted Flutter source, five tabs, UA/EN, local preferences and manually saved summary history, structural JSON comparison and clipboard reports.
- [Android build instructions](flutter/README.md)
- [GitHub Actions](../../actions): automated checks and debug APK artifact if the Android workflow succeeds.

No device connectivity, account access, activation checks or equipment health diagnosis. Aggregate summaries may still be sensitive.
TEST-RESULTS.txt records prior local archive testing, not a new GitHub Actions run. The 0.7.3 build passed Android CI and 24 Flutter tests. User screenshots confirm 0.7.3 launches and opens settings on Android. Import and persistence across restart remain unverified.

## Last confirmed APK
[0.8.0 debug ZIP](https://github.com/Payalo64/Starlink-Toolbox/actions/runs/49590254664/artifacts/16903804646) (GitHub artifact expires 2026-12-29). Debug signing only. ZIP SHA-256: `221a3aa2e7ee77810360453967809a6433b8fd70bd206cff8252be6e527be6ba`. Includes APK checksum and build information.


Alpha 0.8.1 adds an adaptive offline overview, quick navigation and clearer empty states. It does not display synthetic device telemetry as real data.

Alpha 0.8.2 gives each tab its own scroll widget identity and corrects the dashboard shortcut widget test to require a visible, hit-testable control. Alpha 0.8.1 passed 26 of 27 tests; no APK was generated. Await CI confirmation for 0.8.2.

Alpha 0.8.3 adds native Android launch branding with a static vector mark and consistent dark background before the first Flutter frame, including API 31+ day/night splash resources. Four Python fixture tests run during bootstrap; actual splash rendering and APK compilation require CI/device verification. No artificial startup delay.
