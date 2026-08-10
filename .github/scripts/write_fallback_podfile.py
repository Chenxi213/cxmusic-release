#!/usr/bin/env python3
"""扫描 Flutter plugins (从 package_config.json 推导出 podspec 路径), 创建 .symlinks/plugins, 然后手写 Podfile (不通过 Flutter podhelper)."""
import json, os, glob, sys

def main():
  root = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.getcwd())
  cfg_path = os.path.join(root, '.dart_tool', 'package_config.json')
  if not os.path.exists(cfg_path):
    print(f'[fallback_podfile] ERROR: {cfg_path} not found')
    sys.exit(1)
  with open(cfg_path) as f:
    cfg = json.load(f)
  packages = {}
  for p in cfg.get('packages', []):
    name = p['name']
    raw_root = p['rootUri'].replace('file://', '')
    if os.path.isabs(raw_root):
      abs_root = raw_root
    else:
      abs_root = os.path.normpath(os.path.join(root, raw_root))
    packages[name] = abs_root

  # 1. Create .symlinks/plugins for all plugins that have an ios/ directory with .podspec(s)
  symlinks_dir = os.path.join(root, '.symlinks', 'plugins')
  os.makedirs(symlinks_dir, exist_ok=True)
  plugin_roots = {}  # plugin_name -> abs_root (with ios podspec)
  for name, pkg_root in packages.items():
    ios_dir = os.path.join(pkg_root, 'ios')
    if not os.path.isdir(ios_dir):
      continue
    podspecs = sorted(glob.glob(os.path.join(ios_dir, '*.podspec')) + glob.glob(os.path.join(ios_dir, '*.podspec.json')))
    if not podspecs:
      continue
    plugin_roots[name] = pkg_root
    link = os.path.join(symlinks_dir, name)
    try:
      if os.path.islink(link) or os.path.exists(link):
        os.remove(link)
      os.symlink(pkg_root, link)
      print(f'[fallback_podfile] symlink {name} -> {pkg_root}')
    except Exception as e:
      print(f'[fallback_podfile] warn: {name}: {e}')

  # 2. Enumerate pods (all podspec under ios dirs of plugins), keep relative to $root/ios
  ios_dir = os.path.join(root, 'ios')
  os.makedirs(ios_dir, exist_ok=True)
  pods = {}  # podname -> relative path from ios/ to dir containing podspec
  for name, pkg_root in plugin_roots.items():
    ios = os.path.join(pkg_root, 'ios')
    for ps in sorted(glob.glob(os.path.join(ios, '*.podspec')) + glob.glob(os.path.join(ios, '*.podspec.json'))):
      podname = os.path.splitext(os.path.basename(ps))[0]
      rel = os.path.relpath(os.path.dirname(ps), ios_dir)
      pods[podname] = rel
      print(f'[fallback_podfile] POD {podname} @ {rel}')

  # 3. Write Podfile (do NOT reference pod 'Flutter' here since Flutter.xcframework lives in ios/Flutter/ and will be linked via project settings)
  podfile = f'''platform :ios, '13.0'
ENV['COCOAPODS_DISABLE_STATS'] = 'true'
project 'Runner', {{
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}}

use_frameworks!
use_modular_headers!

target 'Runner' do
'''
  for pname, ppath in pods.items():
    podfile += f"  pod '{pname}', :path => '{ppath}'\n"
  podfile += '''end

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
'''
  path = os.path.join(ios_dir, 'Podfile')
  with open(path, 'w') as f:
    f.write(podfile)
  print(f'[fallback_podfile] wrote {path}, pods={len(pods)}')

if __name__ == '__main__':
  main()
