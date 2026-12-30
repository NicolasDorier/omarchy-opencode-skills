"""Link the OpenCode plugin and desktop launcher to this checkout."""

import argparse
import os
from pathlib import Path


def integrate(action):
    root = Path(__file__).resolve().parent
    config = Path(os.getenv("XDG_CONFIG_HOME") or Path.home() / ".config")
    data = Path(os.getenv("XDG_DATA_HOME") or Path.home() / ".local/share")
    links = {
        config / "opencode/plugins/skill-discovery.js": root / "opencode/skill-discovery.js",
        data / "applications/opencode-skills.desktop": root / "opencode-skills.desktop",
    }
    if action == "install":
        for target, source in links.items():
            if target.is_symlink() and target.resolve() == source:
                continue
            if target.exists() or target.is_symlink():
                raise SystemExit(f"Refusing to replace {target}")
        for target, source in links.items():
            if not target.is_symlink():
                target.parent.mkdir(parents=True, exist_ok=True)
                target.symlink_to(os.path.relpath(source, target.parent.resolve()))
                print(f"Linked {target}")
    else:
        for target, source in links.items():
            if target.is_symlink() and target.resolve() == source:
                target.unlink()
                print(f"Removed {target}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", choices=["install", "uninstall"])
    integrate(parser.parse_args().action)
