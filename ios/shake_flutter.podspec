require 'fileutils'
require 'open3'
require 'tmpdir'

# Used only when the app installs this plugin with CocoaPods; with Swift Package Manager
# Package.swift brings in the Shake iOS SDK instead.
# CocoaPods Trunk is read-only since December 2nd 2026, so Shake iOS releases are
# published only on GitHub. This plugin release works with every Shake iOS 18.2.x.
shake_ios_minor = '18.2'
# Bitrise replaces this placeholder with Shake or Shake-Staging before publishing to pub.dev.
ios_dependency = "#{ENV['IOS_SHAKE_COCOAPOD_PACKAGE']}"

if ios_dependency.include?('Staging')
  # Release candidates: the newest 18.2.x-rc.N from the private staging repo (needs SSH access).
  shake_ios_repo = 'git@github.com:shakebugs/shake-ios-staging.git'
  shake_ios_tag = /\A#{Regexp.escape(shake_ios_minor)}\.\d+-rc\.\d+\z/
else
  shake_ios_repo = 'https://github.com/shakebugs/shake-ios.git'
  shake_ios_tag = /\A#{Regexp.escape(shake_ios_minor)}\.\d+\z/
end
shake_ios_dir = 'shake-ios-framework'

shake_ios_log = lambda { |message| Pod::UI.puts("[shake_flutter] #{message}") if defined?(Pod::UI) }
shake_ios_fail = lambda do |message|
  error = "[shake_flutter] #{message}"
  raise(defined?(Pod::Informative) ? Pod::Informative.new(error) : error)
end
shake_ios_git = lambda do |*args|
  output, status = Open3.capture2e('git', '-c', 'advice.detachedHead=false', *args)
  [output, status.success?]
end

# Downloads Shake.xcframework from the newest tag matching shake_ios_tag into shake_ios_dir,
# next to this podspec, once per version. Works offline with an earlier download.
# CocoaPods evaluates a podspec several times per install, so the result is kept.
shake_ios_prepare = lambda do
  return $shake_flutter_ios_version if $shake_flutter_ios_version

  dir = File.join(__dir__, shake_ios_dir)
  framework = File.join(dir, 'Shake.xcframework')
  version_file = File.join(dir, 'VERSION')
  cached = File.exist?(version_file) && File.directory?(framework) ? File.read(version_file).strip : nil
  cached = nil unless cached.to_s.match?(shake_ios_tag)

  output, ok = shake_ios_git.call('ls-remote', '--tags', '--refs', shake_ios_repo, "refs/tags/#{shake_ios_minor}.*")
  latest = ok ? output.lines
    .map { |line| line.split('refs/tags/').last.to_s.strip }
    .select { |tag| tag.match?(shake_ios_tag) }
    .max_by { |tag| Gem::Version.new(tag) } : nil

  if latest.nil?
    unless cached
      shake_ios_fail.call("Couldn't find Shake iOS #{shake_ios_minor}.x on #{shake_ios_repo}. " \
        'Check that this machine can reach GitHub and run pod install again')
    end
    shake_ios_log.call("GitHub unreachable, using the downloaded Shake iOS #{cached}")
    return $shake_flutter_ios_version = cached
  end
  return $shake_flutter_ios_version = cached if cached == latest

  shake_ios_log.call("Downloading Shake iOS #{latest} from GitHub")
  Dir.mktmpdir('shake-ios-') do |tmp|
    checkout = File.join(tmp, 'shake-ios')
    output, ok = shake_ios_git.call('clone', '--quiet', '--depth', '1', '--branch', latest, shake_ios_repo, checkout)
    shake_ios_fail.call("Downloading Shake iOS #{latest} failed:\n#{output}") unless ok

    downloaded = File.join(checkout, 'Sources', 'Shake.xcframework')
    shake_ios_fail.call("Shake iOS #{latest} on GitHub has no Sources/Shake.xcframework") unless File.directory?(downloaded)

    FileUtils.rm_rf(dir)
    FileUtils.mkdir_p(dir)
    FileUtils.mv(downloaded, framework)
    File.write(version_file, "#{latest}\n")
  end

  $shake_flutter_ios_version = latest
end

Pod::Spec.new do |s|
  s.name             = 'shake_flutter'
  s.version          = '0.0.1'
  s.summary          = 'Shake SDK Flutter plugin'
  s.description      = <<-DESC
Shake SDK Flutter plugin
                       DESC
  s.homepage         = 'https://www.shakebugs.com'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'Shake' => 'friends@shakebugs.com' }
  s.source           = { :path => '.' }
  s.source_files = 'shake_flutter/Sources/shake_flutter/**/*.{h,m,swift}'
  s.public_header_files = 'shake_flutter/Sources/shake_flutter/include/**/*.h'
  s.dependency 'Flutter'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice. Only x86_64 simulators are supported.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'VALID_ARCHS[sdk=iphonesimulator*]' => 'x86_64' }
  s.swift_version = '5.0'

  # Same settings as Shake.podspec in shakebugs/shake-ios.
  shake_ios_prepare.call
  s.vendored_frameworks = "#{shake_ios_dir}/Shake.xcframework"
  s.weak_frameworks = 'MessageUI', 'Security', 'SystemConfiguration'
  s.libraries = 'c++', 'iconv', 'z'
end
