"""Disable lintVital tasks in a generated Flutter Android project.

Release builds run lintVitalAnalyzeRelease in every Android module, including
plugins. Lint crashes with NoSuchMethodError while parsing FileUtils.java in
file_selector_android (a lint defect, not an application error), which aborts
`flutter build apk --release`. Debug builds do not run these tasks.

The snippet is valid in both Groovy and Kotlin DSL and is appended once.
"""
from pathlib import Path
import sys

MARKER = "// starlink-toolbox: lintVital workaround"
SNIPPET = (
    "\n" + MARKER + "\n"
    "subprojects {\n"
    "    tasks.matching { it.name.startsWith(\"lintVital\") }.configureEach { enabled = false }\n"
    "}\n"
)


def patch(project):
    android = Path(project) / "android"
    for name in ("build.gradle.kts", "build.gradle"):
        script = android / name
        if script.is_file():
            text = script.read_text(encoding="utf-8")
            if MARKER not in text:
                script.write_text(text.rstrip("\n") + "\n" + SNIPPET, encoding="utf-8")
            return script
    raise FileNotFoundError("Root Android Gradle script not found")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit("Usage: lint_workaround.py /path/to/flutter/project")
    patch(sys.argv[1])
