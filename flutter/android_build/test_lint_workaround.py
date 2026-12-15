import tempfile
import unittest
from pathlib import Path
from lint_workaround import patch, MARKER


class LintWorkaroundTests(unittest.TestCase):
    def make(self, name):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        android = Path(temp.name) / "android"
        android.mkdir()
        (android / name).write_text('subprojects {\n    project.evaluationDependsOn(":app")\n}\n', encoding="utf-8")
        return Path(temp.name), android / name

    def test_kotlin_dsl_patched_once(self):
        project, script = self.make("build.gradle.kts")
        self.assertEqual(patch(project), script)
        patch(project)
        text = script.read_text(encoding="utf-8")
        self.assertEqual(text.count(MARKER), 1)
        self.assertIn('startsWith("lintVital")', text)
        self.assertIn('evaluationDependsOn(":app")', text)

    def test_groovy_dsl(self):
        project, script = self.make("build.gradle")
        patch(project)
        self.assertIn("enabled = false", script.read_text(encoding="utf-8"))

    def test_missing_script(self):
        with tempfile.TemporaryDirectory() as temp:
            (Path(temp) / "android").mkdir()
            with self.assertRaises(FileNotFoundError):
                patch(temp)


if __name__ == "__main__":
    unittest.main()
