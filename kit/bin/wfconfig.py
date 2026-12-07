import os
import sys

ROOT = os.path.expanduser(os.environ.get("WF_ROOT", "~/.claude-dev-workflow"))
CONFIG_PATH = os.path.join(ROOT, "config.env")


def read_config():
    if not os.path.exists(CONFIG_PATH):
        sys.exit("no config at %s: run install.sh first" % CONFIG_PATH)
    values = {}
    with open(CONFIG_PATH) as source:
        for line in source:
            line = line.strip()
            if not line or line.startswith("#") or "=" not in line:
                continue
            key, value = line.split("=", 1)
            values[key.strip()] = os.path.expanduser(value.strip().strip('"'))
    return values


def split_names(text):
    return {name.strip() for name in text.split(",") if name.strip()}


CONFIG = read_config()
