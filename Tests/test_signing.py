import datetime
import importlib.util
from pathlib import Path
import sys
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
        self.app = signing.bundle_id()
        self.uuid = "ABCDEF01-0102-0304-0506-070809ABCDEF"
        self.profile = {
            "ApplicationIdentifierPrefix": [self.team], "TeamIdentifier": [self.team],
            "Platform": ["iOS"], "UUID": self.uuid,
            "ExpirationDate": datetime.datetime(2099, 1, 1),
            "Entitlements": {"application-identifier": self.team + "." + self.app,
                             "beta-reports-active": True, "get-task-allow": False},
        }

    def test_export(self):
        options = signing.options(*signing.validate(self.profile))
        self.assertEqual(options["provisioningProfiles"], {self.app: self.uuid})
        self.assertEqual(options["destination"], "upload")
        self.assertEqual(options["method"], "app-store-connect")
        self.assertEqual(options["teamID"], self.team)

    def test_reject_invalid_profiles(self):
        for changes in [{"ExpirationDate": datetime.datetime(2000, 1, 1)},
                        {"ProvisionedDevices": ["phone"]}, {"ProvisionsAllDevices": True},
                        {"Platform": ["macOS"]}]:
            with self.assertRaises(ValueError):
                signing.validate(dict(self.profile, **changes))
        for changes in [{"application-identifier": self.team + ".other.app"},
                        {"get-task-allow": True}, {"beta-reports-active": False}]:
            with self.assertRaises(ValueError):
                signing.validate(dict(self.profile, Entitlements=dict(self.profile["Entitlements"], **changes)))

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
