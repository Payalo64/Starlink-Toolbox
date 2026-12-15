# STARLINK TOOLBOX — ПАЯЛЬНИК TECH 🇺🇦

Independent offline JSON structure analysis prototype; not affiliated with SpaceX.

- Web 0.7: open [web/index.html](web/index.html) locally, no external connections.
- Android 0.8.1 alpha (CI pending): adapted Flutter source, five tabs, UA/EN, local preferences and manually saved summary history, structural JSON comparison and clipboard reports.
- [Android build instructions](flutter/README.md)
- [GitHub Actions](../../actions): automated checks and debug APK artifact if the Android workflow succeeds.

No device connectivity, account access, activation checks or equipment health diagnosis. Aggregate summaries may still be sensitive.
TEST-RESULTS.txt records prior local archive testing, not a new GitHub Actions run. The 0.7.3 build passed Android CI and 24 Flutter tests. User screenshots confirm 0.7.3 launches and opens settings on Android. Import and persistence across restart remain unverified.

## Last confirmed APK
[0.7.3 debug ZIP](https://github.com/Payalo64/Starlink-Toolbox/actions/runs/49588535226/artifacts/16903553396) (GitHub artifact expires 2026-12-29). Debug signing only. ZIP SHA-256: `4a3b7dca6da9396e1b7f9e0f6612dbd0ffedddf0f5cf2db9d133f329eee4a541`.

Alpha 0.8.1 adds an adaptive offline overview, quick navigation and clearer empty states. It does not display synthetic device telemetry as real data.
