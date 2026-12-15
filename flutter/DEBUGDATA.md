# DebugData viewer — first functional increment

Reference: [Star Debug](https://github.com/ertong/star-debug), Copyright 2023 Ihor Lytvynenko; [BSD-like license](https://github.com/ertong/star-debug/blob/main/LICENSE.md). No endorsement or affiliation. The new parser is independently implemented from documented JSON layouts, not a copy of the upstream parser.

Reference files reviewed: README.md, docs/architecture.md and star.debug/lib/space/space_parser.dart.

Supported input: JSON object, optional debugData wrapper, dish/router direct, status and rawStatus layouts. Extracts hardwareVersion and softwareVersion plus explicit boolean maintenance alert fields. Missing, invalid and unrecognized fields remain unknown. No binary protobuf decoder yet. No live connection, account access, activation check or equipment-health verdict.

The imported device details are session-only, separated from legacy structural reports, and are not written to the history database or old export path. Use synthetic or sanitized civilian equipment reports for testing.

Next: verify with sanitized examples from each format, improve field coverage and maintenance explanations, add dedicated reports. Seven parser regression tests are included; CI and physical-device results are pending.

Second increment: explicit nullable-map guard fixes the analysis errors reported by Android run 49630069573. Maintenance text report and two-file hardware/firmware label comparison are implemented; comparison does not identify devices or determine upgrade order. Reports remain session-only unless explicitly copied or saved. Four additional synthetic regression tests. Native UI and new test results remain pending.
