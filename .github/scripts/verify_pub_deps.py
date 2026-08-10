#!/usr/bin/env python3
"""检查 .dart_tool/package_config.json 是否包含给定包名，用于 CI 验证 flutter pub get 成功。"""
import json
import os
import sys


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    required = set(sys.argv[2:]) or {"just_audio", "http"}
    cfg_path = os.path.join(root, ".dart_tool", "package_config.json")
    with open(cfg_path) as f:
        cfg = json.load(f)
    names = {p["name"] for p in cfg.get("packages", [])}
    print(f"[check] total packages = {len(names)}")
    for r in sorted(required):
        marker = "✓ present" if r in names else "✗ MISSING"
        print(f"  {r}: {marker}")
    missing = required - names
    if missing:
        print(f"ERROR: missing packages: {sorted(missing)}", file=sys.stderr)
        sys.exit(2)


if __name__ == "__main__":
    main()
