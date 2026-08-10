#!/usr/bin/env python3
"""生成 ios/Podfile (使用 Flutter podhelper) 到 ios/Podfile"""
import os, sys
PODFILE = r'''# Uncomment this line to define a global platform for your project
platform :ios, '13.0'

ENV['COCOAPODS_DISABLE_STATS'] = 'true'

project 'Runner', {
  'Debug' => :debug,
  'Profile' => :release,
  'Release' => :release,
}

def flutter_root
  gen = File.expand_path(File.join('..', 'Flutter', 'Generated.xcconfig'), __FILE__)
  raise "#{gen} must exist. Make sure flutter pub get is executed first" unless File.exist?(gen)
  File.foreach(gen) do |line|
    m = line.match(/FLUTTER_ROOT\=(.*)/)
    return m[1].strip if m
  end
  raise "FLUTTER_ROOT not found in #{gen}"
end

require File.expand_path(File.join('packages', 'flutter_tools', 'bin', 'podhelper'), flutter_root)
flutter_ios_podfile_setup

target 'Runner' do
  use_frameworks!
  use_modular_headers!
  flutter_install_all_ios_pods File.dirname(File.realpath(__FILE__))
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    flutter_additional_ios_build_settings(target)
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '13.0'
      config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
      config.build_settings['CODE_SIGNING_REQUIRED'] = 'NO'
      config.build_settings['EXPANDED_CODE_SIGN_IDENTITY'] = ''
    end
  end
end
'''
def main():
  root = sys.argv[1] if len(sys.argv) > 1 else os.getcwd()
  ios_dir = os.path.join(root, 'ios')
  os.makedirs(ios_dir, exist_ok=True)
  path = os.path.join(ios_dir, 'Podfile')
  with open(path, 'w') as f:
    f.write(PODFILE)
  print(f'[write_podfile] wrote {path} size={os.path.getsize(path)}')

if __name__ == '__main__':
  main()
