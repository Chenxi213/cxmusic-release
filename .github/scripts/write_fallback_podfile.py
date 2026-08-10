#!/usr/bin/env python3
"""扫描 Flutter plugins (从 package_config.json 推导出 podspec 路径), 创建 .symlinks/plugins, 然后手写 Podfile (不通过 Flutter podhelper)."""
import json
import os
import glob
import sys


def main():
    root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
    cfg_path = os.path.join(root, ".dart_tool", "package_config.json")
    if not os.path.exists(cfg_path):
        print(f"[fallback_podfile] ERROR: {cfg_path} not found", file=sys.stderr)
        sys.exit(1)
    with open(cfg_path) as f:
        cfg = json.load(f)

    packages: dict[str, str] = {}
    for p in cfg.get("packages", []):
        name = p["name"]
        raw_root = p["rootUri"].replace("file://", "")
        if os.path.isabs(raw_root):
            abs_root = raw_root
        else:
            abs_root = os.path.normpath(os.path.join(root, raw_root))
        packages[name] = abs_root

    # 1. 遍历所有包: 找 ios/ 目录里有 .podspec 的包 -> 视为 Flutter 插件
    symlinks_dir = os.path.join(root, ".symlinks", "plugins")
    os.makedirs(symlinks_dir, exist_ok=True)

    # 清除旧 symlink
    if os.path.isdir(symlinks_dir):
        for entry in os.listdir(symlinks_dir):
            p = os.path.join(symlinks_dir, entry)
            try:
                if os.path.islink(p) or os.path.isfile(p):
                    os.remove(p)
            except Exception:
                pass

    plugin_roots: dict[str, str] = {}
    for name, pkg_root in packages.items():
        candidates = [
            os.path.join(pkg_root, "ios"),
            os.path.join(pkg_root, "packages", name, "ios"),
            os.path.join(pkg_root, "packages", "ios"),
        ]
        found_dir = None
        for ios_dir in candidates:
            if not os.path.isdir(ios_dir):
                continue
            podspecs = sorted(
                glob.glob(os.path.join(ios_dir, "*.podspec"))
                + glob.glob(os.path.join(ios_dir, "*.podspec.json"))
            )
            if podspecs:
                found_dir = ios_dir
                break
        if found_dir is None:
            continue

        plugin_roots[name] = pkg_root
        link = os.path.join(symlinks_dir, name)
        try:
            if os.path.islink(link) or os.path.exists(link):
                os.remove(link)
            os.symlink(pkg_root, link)
            print(f"[fallback_podfile] symlink {name} -> {pkg_root}")
        except Exception as e:
            print(f"[fallback_podfile] warn: {name}: {e}")

    # 2. 收集 podspecs, 计算相对 ios/ 目录路径
    ios_dir = os.path.join(root, "ios")
    os.makedirs(ios_dir, exist_ok=True)
    pods: dict[str, str] = {}
    for name, pkg_root in plugin_roots.items():
        candidates = [
            os.path.join(pkg_root, "ios"),
            os.path.join(pkg_root, "packages", name, "ios"),
            os.path.join(pkg_root, "packages", "ios"),
        ]
        for ios_cand in candidates:
            if not os.path.isdir(ios_cand):
                continue
            for ps in sorted(
                glob.glob(os.path.join(ios_cand, "*.podspec"))
                + glob.glob(os.path.join(ios_cand, "*.podspec.json"))
            ):
                podname = os.path.splitext(os.path.basename(ps))[0]
                rel = os.path.relpath(os.path.dirname(ps), ios_dir)
                pods[podname] = rel
                print(f"[fallback_podfile] POD {podname} @ {rel}")

    # 3. 生成 Podfile (不包含 pod Flutter)
    podfile = f"""platform :ios, '13.0'
ENV['COCOAPODS_DISABLE_STATS'] = 'true'
project 'Runner', {{
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}}

use_frameworks!
use_modular_headers!

target 'Runner' do
"""
    for pname, ppath in pods.items():
        podfile += f"  pod '{pname}', :path => '{ppath}'\n"
    podfile += """end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
      config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
      config.build_settings['CODE_SIGNING_REQUIRED'] = 'NO'
      config.build_settings['EXPANDED_CODE_SIGN_IDENTITY'] = ''
      config.build_settings.delete 'IPHONEOS_DEPLOYMENT_TARGET_SDK' rescue nil
      config.build_settings['ONLY_ACTIVE_ARCH'] = 'NO'
    end
  end
end
"""
    path = os.path.join(ios_dir, "Podfile")
    with open(path, "w") as f:
        f.write(podfile)
    print(f"[fallback_podfile] wrote {path}, pods={len(pods)}")


if __name__ == "__main__":
    main()
