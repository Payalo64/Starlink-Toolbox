# Cross-platform alpha acceptance checklist

The application is an independent offline structural JSON analyzer, not a device-control application.

## Automated gate
- Flutter analyze and unit/widget tests complete successfully.
- Android debug and all three optimized ABI APKs build; full release lint and permission gate pass.
- Release integrity regression tests pass; all seven package checksums match.

## Manual device checks (partial: 0.14.0 screenshots confirm install, launch, dashboard and settings only)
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

## Beta exit criteria (not yet satisfied)

Evidence for 0.20.1: JDK 21 lint branch run 49613276771 succeeded; rehearsal run 49614063412 verified seven files and eight package tests. These do not substitute for a new 0.21.0 build or physical device acceptance. Record the actual version, commit, device, operating system, test result and any error for each manual check. Use synthetic fixtures only.
- [ ] Matching successful Android, Windows, Linux and Web workflows from the release commit; verified file hashes.
- [ ] Android optimized ABI packages built, permission checks passed, physical arm64 launch and import/export confirmed.
- [ ] Using fixtures/sample-a.json, verify 4 nodes, 1 key, depth 2; sample-b.json gives 5/1/2; delta +1/0/0.
- [ ] Malformed fixture rejected, history survives restart, clearing history survives restart.
- [ ] On-device self-check 6/6; separately test native PDF output and clipboard.
- [ ] Windows clean install/uninstall CI and interactive launch, update between versions and preservation of user data.
- [ ] Linux headless smoke and interactive launch on target distribution.
- [ ] Privacy configuration and optimized APK merged permission gate pass.
- [ ] Release draft review and signature policy documented; production signing remains unconfigured.
- [ ] Known limitations and unresolved defects reviewed before declaring beta.
