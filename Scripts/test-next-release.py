"""CLI integration tests: python3 -B Scripts/test-next-release.py -v."""

import os
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest


SCRIPT = Path(__file__).resolve().with_name("next-release.py")


class NextReleaseTests(unittest.TestCase):
    def setUp(self):
        tempdir = tempfile.TemporaryDirectory(prefix="next-release-test-")
        self.addCleanup(tempdir.cleanup)
        self.repo = Path(tempdir.name) / "repo"
        self.repo.mkdir()
        self.env = {
            "PATH": os.environ.get("PATH", os.defpath),
            "HOME": tempdir.name,
            "LC_ALL": "C",
            "GIT_CONFIG_NOSYSTEM": "1",
            "GIT_CONFIG_GLOBAL": os.devnull,
            "GIT_AUTHOR_NAME": "Release Test",
            "GIT_AUTHOR_EMAIL": "release@example.test",
            "GIT_AUTHOR_DATE": "2000-01-01T00:00:00+00:00",
            "GIT_COMMITTER_NAME": "Release Test",
            "GIT_COMMITTER_EMAIL": "release@example.test",
            "GIT_COMMITTER_DATE": "2000-01-01T00:00:00+00:00",
        }
        self.git("init", "--quiet", "--initial-branch=main", "--template=")

    def git(self, *args):
        result = subprocess.run(
            ["git", *args], cwd=self.repo, env=self.env, capture_output=True, text=True
        )
        self.assertEqual(result.returncode, 0, f"Fixture git {args}: {result.stderr}")

    def commit(self, message):
        self.git("commit", "--quiet", "--allow-empty", "-m", message)

    def run_calculator(self, *published_tags):
        stdin = "".join(f"{tag}\n" for tag in published_tags)
        return subprocess.run(
            [sys.executable, "-B", str(SCRIPT)],
            cwd=self.repo,
            env=self.env,
            input=stdin,
            capture_output=True,
            text=True,
        )

    def assert_release(self, result, tag, previous=""):
        self.assertEqual(result.returncode, 0, f"Expected {tag}: {result.stderr}")
        self.assertEqual(result.stdout, f"tag={tag}\nprevious={previous}\n")

    def assert_refused(self, result, reason):
        diagnostic = f"{result.stderr}\n{result.stdout}"
        self.assertNotEqual(result.returncode, 0, f"Expected refusal: {diagnostic!r}")
        self.assertNotRegex(result.stdout, r"(?m)^tag=")
        self.assertNotIn("Traceback (most recent call last):", diagnostic)
        self.assertRegex(diagnostic, reason)

    def test_first_release_is_v0_1_0_even_with_a_breaking_commit(self):
        self.commit("feat!: introduce the new interface")
        self.assert_release(self.run_calculator(), "v0.1.0")

    def test_uses_highest_numeric_published_tag_and_excludes_its_commit(self):
        self.commit("chore: prepare the old release")
        self.git("tag", "v0.10.9")
        self.commit("feat: already included in the release")
        self.git("tag", "-a", "v0.10.10", "-m", "Published release")
        self.commit("fix: correct a typo")
        self.git("tag", "v0.9.99")
        self.commit("docs: clarify usage")
        self.git("tag", "v0.11.0")  # Local tag, not published.

        result = self.run_calculator("v0.10.9", "v0.10.10", "v0.9.99")
        self.assert_release(result, "v0.10.11", "v0.10.10")

    def test_ignores_prerelease_nonversion_and_leading_zero_tags(self):
        self.commit("chore: prepare a regular release")
        self.git("tag", "v0.2.3")
        self.commit("fix: correct a typo")
        ignored = ("v0.9.0-beta.1", "nightly", "v00.9.0", "v0.09.0", "v0.9.01")
        for tag in ignored:
            self.git("tag", tag)

        self.assert_release(self.run_calculator(*ignored, "v0.2.3"), "v0.2.4", "v0.2.3")

    def test_scoped_and_unscoped_features_take_precedence_over_patch_commits(self):
        self.commit("chore: prepare the release")
        self.git("tag", "v0.4.2")
        for feature in ("feat: add a shortcut", "feat(ui): add a shortcut"):
            with self.subTest(feature=feature):
                self.git("switch", "--quiet", "--detach", "v0.4.2")
                self.commit(feature)
                self.commit("fix: correct a typo")
                self.commit("docs: clarify usage")
                self.assert_release(self.run_calculator("v0.4.2"), "v0.5.0", "v0.4.2")

    def test_bumps_patch_when_new_first_parent_commits_are_not_features(self):
        self.commit("chore: prepare the release")
        self.git("tag", "v0.4.9")
        self.git("switch", "--quiet", "--create", "topic")
        self.commit("feat: add a shortcut on the side branch")
        self.git("switch", "--quiet", "main")
        self.commit("fix: correct a typo")
        self.commit("docs: clarify usage")
        self.git("merge", "--quiet", "--no-ff", "topic", "-m", "Merge topic")

        self.assert_release(self.run_calculator("v0.4.9"), "v0.4.10", "v0.4.9")

    def test_refuses_a_major_release_for_breaking_headers_or_footers(self):
        self.commit("chore: prepare the release")
        self.git("tag", "v0.4.2")
        for breaking in (
            "feat!: remove the old shortcut",
            "fix(ui)!: remove the old shortcut",
            "fix: rename the shortcut\n\nBREAKING CHANGE: the old shortcut is gone",
            "fix: rename the shortcut\n\nBREAKING-CHANGE: the old shortcut is gone",
        ):
            with self.subTest(commit=breaking):
                self.git("switch", "--quiet", "--detach", "v0.4.2")
                self.commit(breaking)
                self.commit("feat: add a different shortcut")
                self.assert_refused(
                    self.run_calculator("v0.4.2"),
                    r"(?i)\b(?:v1\.0\.0|major|ad[- ]hoc)\b",
                )

    def test_refuses_a_patch_release_when_previous_release_is_already_v1(self):
        self.commit("chore: prepare the release")
        self.git("tag", "v1.0.0")
        self.commit("fix: correct a typo")

        self.assert_refused(
            self.run_calculator("v1.0.0"), r"(?i)\b(?:v1\.0\.1|major|ad[- ]hoc)\b"
        )

    def test_refuses_when_head_is_already_released(self):
        self.commit("feat: already released")
        self.git("tag", "v0.4.2")

        self.assert_refused(
            self.run_calculator("v0.4.2"),
            r"(?i)\b(?:no\b[^\n]*\b(?:commits?|changes)"
            r"|nothing to release|already released)\b",
        )

    def test_refuses_a_published_tag_on_a_merged_side_branch(self):
        self.commit("chore: prepare the branches")
        self.git("switch", "--quiet", "--create", "topic")
        self.commit("fix: correct a typo on the side branch")
        self.git("tag", "v0.4.2")
        self.git("switch", "--quiet", "main")
        self.commit("docs: clarify usage")
        self.git("merge", "--quiet", "--no-ff", "topic", "-m", "Merge topic")

        self.assert_refused(
            self.run_calculator("v0.4.2"),
            r"(?i)\b(?:not|outside)\b[^\n]*\bfirst[- ]parent\b",
        )


if __name__ == "__main__":
    unittest.main()
