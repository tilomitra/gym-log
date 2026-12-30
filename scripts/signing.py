"""Validate the app and widget profiles and prepare manual App Store Connect signing."""
import datetime
import plistlib
import re
import subprocess
import sys
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1] / "GymLog.xcodeproj"


GROUP = "group.com.gymlog.carbon"


def bundle_ids():
    """The app's identifier, then the widget extension's."""
    ids = set(re.findall(r'PRODUCT_BUNDLE_IDENTIFIER\s*=\s*"?([\w.-]+)"?;',
                         (PROJECT / "project.pbxproj").read_text()))
    app = min(ids, key=len, default="")
    if ids != {app, app + ".widgets"}:
        raise ValueError("Expected one app identifier and its .widgets extension in the GymLog project.")
    return app, app + ".widgets"


def validate(profile, app):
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
    if GROUP not in entitlements.get("com.apple.security.application-groups", []):
        raise ValueError("Enable the App Group " + GROUP + " for " + app + " and regenerate its profile.")
    if not app.endswith(".widgets") and not entitlements.get("com.apple.developer.healthkit"):
        raise ValueError("Enable HealthKit for " + app + " and regenerate its profile.")
    return team, uuid, app


def read_profile(path, app):
    decoded = subprocess.check_output(["security", "cms", "-D", "-i", str(path)])
    return validate(plistlib.loads(decoded), app)


def pair(app_profile, widget_profile):
    if app_profile[0] != widget_profile[0]:
        raise ValueError("The app and widget profiles belong to different teams.")
    return app_profile[0], {app: uuid for _, uuid, app in (app_profile, widget_profile)}


def options(team, profiles):
    return {
        "method": "app-store-connect",
        "destination": "upload",
        "teamID": team,
        "signingStyle": "manual",
        "signingCertificate": "Apple Distribution",
        "provisioningProfiles": profiles,
        "manageAppVersionAndBuildNumber": False,
        "uploadSymbols": True,
    }


if __name__ == "__main__":
    app, widget = bundle_ids()
    team, profiles = pair(read_profile(sys.argv[1], app), read_profile(sys.argv[2], widget))
    Path(sys.argv[3]).write_bytes(plistlib.dumps(options(team, profiles)))
    print(team, profiles[app], profiles[widget], app)
