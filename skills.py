"""Pass only skill metadata to the panel. Store changes separately from SKILL.md."""

import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile


HOME = Path.home()
SETTINGS = Path(os.getenv("XDG_CONFIG_HOME") or HOME / ".config") / "opencode/skill-discovery.json"
# A location that never receives prompts sees the original skill registry,
# even when the home session has already applied discovery overrides.
CATALOG = Path(os.getenv("XDG_CACHE_HOME") or HOME / ".cache") / "opencode/skill-discovery"


def validate(values, *, allow_reset=False):
    if not isinstance(values, dict) or any(
        not key or len(key) > 512 or not (isinstance(value, bool) or (allow_reset and value is None))
        for key, value in values.items()
    ):
        raise ValueError("Invalid skill discovery settings")
    return values


def settings():
    try:
        return validate(json.loads(SETTINGS.read_text()))
    except FileNotFoundError:
        return {}


def save(changes):
    values = settings()
    for key, value in validate(changes, allow_reset=True).items():
        if value is None:
            values.pop(key, None)
        else:
            values[key] = value
    SETTINGS.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.NamedTemporaryFile("w", dir=SETTINGS.parent, delete=False) as tmp:
        try:
            json.dump(values, tmp, indent=2, sort_keys=True)
            tmp.write("\n")
            tmp.close()
            os.replace(tmp.name, SETTINGS)
        finally:
            Path(tmp.name).unlink(missing_ok=True)


def rows(skills, values):
    result = []
    for skill in skills:
        key = skill["id"]
        if not key or len(key) > 512:
            continue
        description = " ".join((skill.get("description") or "").split())
        result.append({
            "key": key,
            "description": description[:2048],
            "defaultOn": bool(description) and skill.get("autoinvoke") is not False,
            "override": values.get(key),
        })
    return sorted(result, key=lambda row: row["key"].casefold())


def api(operation):
    output = subprocess.check_output(
        ["opencode", "api", operation, "--param", f"location[directory]={CATALOG}"],
        cwd=HOME, timeout=8,
    )
    return json.loads(output)["data"]


def catalog():
    CATALOG.mkdir(parents=True, exist_ok=True)
    # During startup skill.list may return only the built-ins.
    for _ in range(6):
        if any(p["id"] == "opencode.config.skill" and p["state"]["status"] == "active"
               for p in api("plugin.list")):
            return rows(api("skill.list"), settings())
    raise RuntimeError("OpenCode skill discovery did not start")


if __name__ == "__main__":
    if sys.argv[1:] == ["list"]:
        print(json.dumps(catalog()))
    elif sys.argv[1:] == ["save"]:
        save(json.loads(sys.stdin.readline()))
    else:
        sys.exit("Expected list or save")
