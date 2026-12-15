# Android 0.7.1 Alpha

Adapted Flutter source from the offline 0.7 prototype. The UI has been simplified for the first build; structural analysis, comparison, manually saved summary history, local preferences, and clipboard exports are retained. No network connection or hardware APIs.

Run `bash flutter/bootstrap.sh /path/to/new/project` at the repository root, then `cd /path/to/new/project && flutter build apk --debug`. The generated Android application ID is ua.payalnik.starlink_toolbox. This is a debug build, not a release-signed APK.

GitHub Actions runs analyzer and tests before building. Native execution and real Android storage still require verification.
