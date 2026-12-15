# Privacy and security scope — 0.20.1 Alpha (introduced in 0.19.0)

- Offline structure analysis, no network feature, account access or hardware connection.
- Imported files are selected explicitly using OS file pickers. The app does not store original source JSON in its report database. Source data may remain with the file provider or in process memory.
- Import is bounded at 5 MiB, 100,000 nodes and 64 levels; reading has a 15-second idle timeout, not a total operation deadline.
- SQLite stores three aggregate counters, up to 30 rows. No separate database encryption. OS access controls apply. Secure deletion is best effort, not a promise of physical erasure.
- Android manifest disables application backup and cleartext traffic, with Android 12+ exclusion rules for cloud backup and device transfer. OEM/system behavior is not under app control.
- Debug Android builds may request INTERNET for Flutter debugging. Optimized test APKs are checked for a defined set of network and sensitive permissions. This does not certify all dependencies or all runtime behavior.
- Clipboard and user-directed document exports may be accessible to other apps or synced by a chosen cloud provider. Uninstall behavior and backup recovery differ by platform.
- No release signing credentials configured. Debug-signed APKs, unsigned desktop packages and experimental features are not production-certified.

Remaining verification: physical Android installation and backup behavior, merged permissions, file-picker timeouts, PDF rendering, SQLite persistence, desktop upgrade and signature verification.
