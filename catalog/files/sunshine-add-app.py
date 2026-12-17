"""Adds (or with --remove, removes) the "Virtual Monitor" entry in Sunshine's apps.json.

  sunshine-add-app.py APPS_JSON SCRIPTS_DIR
  sunshine-add-app.py --remove APPS_JSON

The entry is Bazzite's (ujust setup-sunshine virtual-monitor; ublue-os/bazzite, Apache-2.0, see
LICENSE-bazzite-Apache-2.0), with the scripts in SCRIPTS_DIR. Other apps are kept.
"""
import json, os, sys

remove = sys.argv[1] == "--remove"
path = sys.argv[2] if remove else sys.argv[1]
data = {"env": {}, "apps": []}
if os.path.exists(path):
    with open(path) as f:
        data = json.load(f)
apps = [a for a in data.get("apps", []) if a.get("name") != "Virtual Monitor"]
if not remove:
    scripts = sys.argv[2]
    apps.append({
        "auto-detach": True, "cmd": "", "elevated": False, "exclude-global-prep-cmd": False, "exit-timeout": 5,
        "image-path": "", "name": "Virtual Monitor", "output": "", "wait-all": True,
        "prep-cmd": [{"do": f'sh -c "{scripts}/sunshine-start-vmon"', "undo": f'sh -c "{scripts}/sunshine-stop-vmon"'}],
    })
data["apps"] = apps
os.makedirs(os.path.dirname(path), exist_ok=True)
with open(path + ".new", "w") as f:
    json.dump(data, f, indent=4)
os.replace(path + ".new", path)
print(("removed from " if remove else "added to ") + path)
