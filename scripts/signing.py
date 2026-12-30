"""Validate the single iOS target and prepare manual App Store Connect signing."""
import datetime
import plistlib
import re
import subprocess
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1] / "GymLog.xcodeproj"


def bundle_id():
    ids = set(re.findall(r'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*"?([\w.-]+)"?;',
                         (PROJECT / "project.pbxproj").read_text()))
    if len(ids) != 1:
        raise ValueError("Expected one explicit bundle identifier in the GymLog project.")
    return ids.pop()


def validate(profile):
    app = bundle_id()
    entitlements = profile["Entitlements"]
    prefixes = profile["ApplicationIdentifierPrefix"]
    team = profile["TeamIdentifier"][0]
    uuid = profile["UUID"]
    if not re.fullmatch("[A-Z0-9]{10}", team) or not re.fullmatch("[A-Fa-f0-9-]{36}", uuid):
        raise ValueError("Invalid team or profile identifier.")
    if profile["ExpirationDate"] <= datetime.datetime.now(datetime.timezone.utc).replace(tzinfo=None):
        raise ValueError("The provisioning profile has expired.")
    if ("iOS" not in profile["Platform"] or "ProvisionedDevices" in profile
            or profile.get("ProvisionsAllDevices") or entitlements.get("get-task-allow")
            or not entitlements.get("beta-reports-active")):
        raise ValueError("Choose an iOS App Store Connect distribution profile.")
    if entitlements["application-identifier"] not in [prefix + "." + app for prefix in prefixes]:
        raise ValueError("Choose the profile for " + app + " or update the project bundle ID.")
    return team, uuid, app


def read_profile(path):
    decoded = subprocess.check_output(["security", "cms", "-D", "-i", str(path)])
    return validate(plistlib.loads(decoded))


def options(team, uuid, app):
    return {
        "method": "app-store-connect",
        "destination": "upload",
        "teamID": team,
        "signingStyle": "manual",
        "signingCertificate": "Apple Distribution",
        "provisioningProfiles": {app: uuid},
        "manageAppVersionAndBuildNumber": False,
        "uploadSymbols": True,
    }


if __name__ == "__main__":
    team, uuid, app = read_profile(sys.argv[1])
    Path(sys.argv[2]).write_bytes(plistlib.dumps(options(team, uuid, app)))
    print(team, uuid, app)
