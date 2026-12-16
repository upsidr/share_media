Pod::Spec.new do |s|
  s.name             = 'share_media'
  s.version          = '1.0.0'
  s.summary          = 'Flutter plugin for receiving shared media from other apps.'
  s.description      = <<-DESC
Flutter plugin for receiving shared media (images/PDFs) via share extensions and intents.
                       DESC
  s.homepage         = 'https://github.com/upsidr/share_media'
  s.license          = { :type => 'MIT' }
  s.author           = { 'UPSIDER Inc.' => 'app@up-sider.com' }
  s.source           = { :path => '.' }
  s.source_files = 'share_media/Sources/share_media/**/*.swift'
  s.exclude_files = 'share_media/Sources/share_media/BaseShareViewController.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '16.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version = '5.0'
end
