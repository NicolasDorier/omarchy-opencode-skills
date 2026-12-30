import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch


import integrate
import skills


class SkillDiscoveryTest(unittest.TestCase):
    def test_saved_changes_take_precedence_without_overwriting_other_ids(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(skills, "SETTINGS", Path(directory) / "settings.json"):
                skills.save({"other-project": False, "one": False})
                skills.save({"one": True, "two": False})
                result = skills.rows([
                    {"id": "one", "description": "First", "autoinvoke": False},
                    {"id": "two", "description": "Second"},
                    {"id": "three", "description": "Third", "autoinvoke": False},
                    {"id": "four", "description": "Fourth"},
                ], skills.settings())
                self.assertEqual({r["key"]: (r["defaultOn"], r["override"]) for r in result},
                                 {"one": (False, True), "two": (True, False),
                                  "three": (False, None), "four": (True, None)})
                self.assertFalse(skills.settings()["other-project"])

    def test_reset_drops_only_selected_overrides_and_follows_future_defaults(self):
        with tempfile.TemporaryDirectory() as directory:
            with patch.object(skills, "SETTINGS", Path(directory) / "settings.json"):
                skills.save({"one": True, "two": False, "other": False})
                skills.save({"one": None, "two": None})
                self.assertEqual(skills.settings(), {"other": False})
                for default in (True, False):
                    row, = skills.rows([{"id": "one", "description": "First", "autoinvoke": default}],
                                       skills.settings())
                    self.assertIsNone(row["override"])
                    self.assertEqual(row["defaultOn"], default)

    def test_invalid_settings_are_preserved(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "settings.json"
            path.write_text('{"one":"false"}')
            with patch.object(skills, "SETTINGS", path), self.assertRaises(ValueError):
                skills.save({"two": True})
            self.assertEqual(json.loads(path.read_text()), {"one": "false"})

    def test_skills_without_descriptions_cannot_be_advertised(self):
        result = skills.rows([{"id": "empty", "description": "  "}], {"empty": True})
        self.assertFalse(result[0]["defaultOn"])


class IntegrationTest(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        self.root = Path(directory.name)
        env = patch.dict(os.environ, XDG_CONFIG_HOME=str(self.root / "config"),
                         XDG_DATA_HOME=str(self.root / "data"))
        env.start()
        self.addCleanup(env.stop)
        self.plugin = self.root / "config/opencode/plugins/skill-discovery.js"
        self.launcher = self.root / "data/applications/opencode-skills.desktop"

    def test_linked_applications_folder_and_safe_removal(self):
        apps = self.root / "dotfiles/apps"
        apps.mkdir(parents=True)
        self.launcher.parent.parent.mkdir()
        self.launcher.parent.symlink_to(apps)
        integrate.integrate("install")
        integrate.integrate("install")
        self.assertTrue(self.launcher.is_file())
        self.assertTrue(self.plugin.is_file())
        self.plugin.unlink()
        self.plugin.write_text("replacement")
        integrate.integrate("uninstall")
        self.assertFalse(self.launcher.is_symlink())
        self.assertEqual(self.plugin.read_text(), "replacement")

    def test_conflict_leaves_both_paths_unchanged(self):
        self.launcher.parent.mkdir(parents=True)
        self.launcher.symlink_to("another-checkout")
        with self.assertRaises(SystemExit):
            integrate.integrate("install")
        self.assertFalse(self.plugin.is_symlink())
        self.assertEqual(self.launcher.readlink(), Path("another-checkout"))
