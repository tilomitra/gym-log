import datetime
import importlib.util
from pathlib import Path
import sys
import subprocess
import tempfile
import unittest
from unittest.mock import patch

scripts = Path(__file__).resolve().parents[1] / "scripts"
sys.path.insert(0, str(scripts))
import signing

spec = importlib.util.spec_from_file_location("setup", scripts / "setup-testflight.py")
setup = importlib.util.module_from_spec(spec)
spec.loader.exec_module(setup)


class SigningTests(unittest.TestCase):
    def setUp(self):
        self.team = "ABCDEFGHIJ"
        self.app, self.widget = signing.bundle_ids()
        self.uuid = "ABCDEF01-0102-0304-0506-070809ABCDEF"
        self.profile = {
            "ApplicationIdentifierPrefix": [self.team], "TeamIdentifier": [self.team],
            "Platform": ["iOS"], "UUID": self.uuid,
            "ExpirationDate": datetime.datetime(2099, 1, 1),
            "Entitlements": {"application-identifier": self.team + "." + self.app,
                             "beta-reports-active": True, "get-task-allow": False,
                             "com.apple.security.application-groups": [signing.GROUP],
                             "com.apple.developer.healthkit": True},
        }

    def test_export(self):
        # Only the app uses HealthKit.
        without_health = {k: v for k, v in self.profile["Entitlements"].items() if k != "com.apple.developer.healthkit"}
        widget_uuid = self.uuid.replace("A", "B")
        widget = dict(self.profile, UUID=widget_uuid, Entitlements=dict(
            without_health, **{"application-identifier": self.team + "." + self.widget}))
        app_profile = signing.validate(self.profile, self.app)
        widget_profile = signing.validate(widget, self.widget)
        options = signing.options(*signing.pair(app_profile, widget_profile))
        self.assertEqual(options["provisioningProfiles"], {self.app: self.uuid, self.widget: widget_uuid})
        with self.assertRaises(ValueError):
            signing.validate(self.profile, self.widget)
        with self.assertRaises(ValueError):
            signing.pair(app_profile, ("ZZZZZZZZZZ",) + widget_profile[1:])
        self.assertEqual(options["destination"], "upload")
        self.assertEqual(options["method"], "app-store-connect")
        self.assertEqual(options["teamID"], self.team)

    def test_reject_invalid_profiles(self):
        for changes in [{"ExpirationDate": datetime.datetime(2000, 1, 1)},
                        {"ProvisionedDevices": ["phone"]}, {"ProvisionsAllDevices": True},
                        {"Platform": ["macOS"]}]:
            with self.assertRaises(ValueError):
                signing.validate(dict(self.profile, **changes), self.app)
        for changes in [{"application-identifier": self.team + ".other.app"},
                        {"get-task-allow": True}, {"com.apple.security.application-groups": []},
                        {"com.apple.developer.healthkit": False}, {"beta-reports-active": False}]:
            with self.assertRaises(ValueError):
                signing.validate(dict(self.profile, Entitlements=dict(self.profile["Entitlements"], **changes)), self.app)

    def test_setup_and_dispatch_order(self):
        responses = ["true", "", "", '{"deployment_branch_policy":{"custom_branch_policies":true}}',
                     '{"total_count":0}', "",
                     '{"total_count":1,"branch_policies":[{"name":"main","type":"branch"}]}']
        with tempfile.TemporaryDirectory() as directory:
            paths = [Path(directory) / name for name in ("demo.mobileprovision", "widget.mobileprovision", "demo.p12", "AuthKey_A123456789.p8")]
            for path in paths:
                path.write_text("BEGIN PRIVATE KEY (test placeholder)")
            with patch("builtins.print"), patch.object(setup.sys, "platform", "darwin"), patch.object(setup.shutil, "which", return_value="gh"), \
                    patch.object(setup, "read_profile", side_effect=lambda path, app: (self.team, self.uuid, app)), \
                    patch.object(setup.getpass, "getpass", return_value="test password"), \
                    patch("builtins.input", side_effect=[*map(str, paths), self.uuid]), \
                    patch.object(setup, "gh", side_effect=responses + [""] * 10) as cli:
                setup.main()
        calls = cli.call_args_list
        self.assertIn("name=main", calls[5].args)
        self.assertEqual(calls[7].args[-1], "false")
        for call in calls[8:15]:
            self.assertEqual(call.args[:2], ("secret", "set"))
            self.assertEqual(call.args[3:5], ("--env", "testflight"))
            self.assertTrue(call.kwargs["data"])
            self.assertNotIn("test password", call.args)
        self.assertEqual(calls[-2].args[-1], "true")
        self.assertEqual(calls[-1].args[:3], ("workflow", "run", "ios.yml"))

    def test_upload_requires_main_and_all_secrets(self):
        for ref in ("refs/pull/7/merge", "refs/heads/main"):
            result = subprocess.run(["/bin/bash", str(scripts / "upload-testflight.sh")],
                                    env={"GITHUB_REF": ref, "GITHUB_ACTIONS": "true"},
                                    capture_output=True, text=True)
            self.assertNotEqual(result.returncode, 0)
            if ref == "refs/heads/main":
                self.assertIn("Missing testflight environment secret", result.stdout)

    def test_reject_unrestricted_environment(self):
        with patch.object(setup, "gh", side_effect=["testflight", "{}"]):
            with self.assertRaises(ValueError):
                setup.protect_environment()

    def test_reject_tag_named_main(self):
        with patch.object(setup, "gh", side_effect=[
            "testflight", '{"deployment_branch_policy":{"custom_branch_policies":true}}',
            '{"total_count":1,"branch_policies":[{"name":"main","type":"tag"}]}'
        ]):
            with self.assertRaises(ValueError):
                setup.protect_environment()


if __name__ == "__main__":
    unittest.main()
