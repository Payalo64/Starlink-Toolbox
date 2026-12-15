# Android alpha acceptance checklist

The application is an independent offline structural JSON analyzer, not a device-control application.

## Automated gate
- Flutter analyze and unit/widget tests complete successfully.
- Android debug APK builds and artifact is uploaded.

## Manual device checks (not yet performed)
- Install only the APK from this repository's successful workflow; verify version and source commit.
- Confirm launcher label and icon appear correctly.
- Open application with airplane mode enabled.
- Import a small synthetic JSON object and an array. Compare their structural counts.
- Cancel file selection; confirm no crash.
- Reject malformed JSON and files exceeding the size cap.
- Save a structural summary and restart the app. Confirm only counts are retained.
- Delete individual history records and clear history; restart and verify persistence.
- Switch Ukrainian/English and light/dark theme.
- Copy JSON, CSV and TXT summaries and inspect them for unintended values.
- Check compact and landscape layouts, accessibility scaling, and system back navigation.

Do not use real sensitive diagnostic files for testing. Debug builds are not release-signed or suitable for production distribution.
