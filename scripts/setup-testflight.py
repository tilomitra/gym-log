"""Configure TestFlight from the developer's Mac using the signed-in GitHub CLI."""
import base64
import getpass
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

from signing import bundle_ids, pair, read_profile

REPO = "tilomitra/gym-log"
ENV = "testflight"
API = f"repos/{REPO}/environments/{ENV}"


def gh(*args, data=None):
    result = subprocess.run(["gh", *args], input=data, text=True, stdout=subprocess.PIPE, check=True)
    return result.stdout.strip()


def path_for(prompt, suffix):
    raw = input(prompt).strip().strip("\"'").replace("\\ ", " ")
    path = Path(raw).expanduser().resolve(strict=True)
    if not path.is_file() or path.suffix.lower() != suffix:
        raise ValueError("Choose a " + suffix + " file.")
    return path


def encode(path):
    value = base64.b64encode(path.read_bytes()).decode("ascii")
    if not value or len(value) > 48 * 1024:
        raise ValueError("File is empty or too large for a GitHub secret.")
    return value


def protect_environment():
    names = gh("api", "--paginate", f"repos/{REPO}/environments",
               "--jq", ".environments[].name").lower().splitlines()
    if ENV not in names:
        policy = {"deployment_branch_policy": {"protected_branches": False,
                                               "custom_branch_policies": True}}
        gh("api", "--method", "PUT", API, "--input", "-", data=json.dumps(policy))
    policy = json.loads(gh("api", API)).get("deployment_branch_policy") or {}
    if not policy.get("custom_branch_policies"):
        raise ValueError("Restrict the testflight environment to the main branch in GitHub Settings → Environments, then retry.")
    endpoint = API + "/deployment-branch-policies"
    rules = json.loads(gh("api", endpoint))
    if rules["total_count"] == 0:
        gh("api", "--method", "POST", endpoint, "-f", "name=main", "-f", "type=branch")
        rules = json.loads(gh("api", endpoint))
    if rules["total_count"] != 1 or not any(
        rule["name"] == "main" and rule["type"] == "branch" for rule in rules["branch_policies"]
    ):
        raise ValueError("Only the main branch may deploy to testflight. Check the environment rules.")


def main():
    if sys.platform != "darwin" or not shutil.which("gh"):
        raise ValueError("Use your Mac with the GitHub CLI installed and authenticated.")
    if gh("api", f"repos/{REPO}", "--jq", ".permissions.admin") != "true":
        raise ValueError(f"Sign in to gh with administrator access to {REPO}.")
    print(f"Setting up {REPO} → {ENV}. Drag each file into Terminal and press Return.")
    app, widget = bundle_ids()
    profile = path_for(f"App Store Connect profile for {app} (.mobileprovision) > ", ".mobileprovision")
    widget_profile = path_for(f"App Store Connect profile for {widget} (.mobileprovision) > ", ".mobileprovision")
    team, _ = pair(read_profile(profile, app), read_profile(widget_profile, widget))
    print(f"Profiles match {app} and its widgets for team {team}.")
    cert = path_for("Apple Distribution identity (.p12) > ", ".p12")
    password = getpass.getpass("Export password for the .p12 > ")
    if not password:
        raise ValueError("Use a password-protected .p12 export.")
    key = path_for("Team API key (AuthKey_XXXXXXXXXX.p8) > ", ".p8")
    key_id = key.stem[8:] if key.stem.startswith("AuthKey_") else input("Key ID > ").strip()
    issuer = input("App Store Connect Issuer ID > ").strip()
    if not re.fullmatch("[A-Z0-9]{10}", key_id) or not re.fullmatch("[a-fA-F0-9-]{36}", issuer):
        raise ValueError("Check the API key ID and team Issuer ID.")
    if b"BEGIN PRIVATE KEY" not in key.read_bytes():
        raise ValueError("Select the unmodified App Store Connect .p8 file.")
    values = {"IOS_DISTRIBUTION_P12": encode(cert), "IOS_P12_PASSWORD": password,
              "IOS_APP_STORE_PROFILE": encode(profile),
              "IOS_WIDGET_PROFILE": encode(widget_profile), "ASC_KEY_ID": key_id,
              "ASC_ISSUER_ID": issuer, "ASC_PRIVATE_KEY": encode(key)}
    protect_environment()
    # Keep uploads off during first setup or credential rotation.
    gh("variable", "set", "TESTFLIGHT_ENABLED", "--repo", REPO, "--body", "false")
    for name, value in values.items():
        gh("secret", "set", name, "--env", ENV, "--repo", REPO, data=value)
    gh("variable", "set", "TESTFLIGHT_ENABLED", "--repo", REPO, "--body", "true")
    print("Enabled automatic TestFlight uploads for pushes to main.")
    gh("workflow", "run", "ios.yml", "--repo", REPO, "--ref", "main")
    print(f"First release requested. Follow it at https://github.com/{REPO}/actions/workflows/ios.yml")


if __name__ == "__main__":
    try:
        main()
    except (OSError, ValueError, KeyError, subprocess.CalledProcessError) as error:
        sys.exit(f"Setup stopped. {error}")
