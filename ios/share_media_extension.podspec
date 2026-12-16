Pod::Spec.new do |s|
  s.name             = 'share_media_extension'
  s.version          = '1.0.0'
  s.summary          = 'Share media extension support without Flutter dependency.'
  s.description      = <<-DESC
Share media extension support for App Extensions (no Flutter dependency).
                       DESC
  s.homepage         = 'https://github.com/upsidr/share_media'
  s.license          = { :type => 'MIT' }
  s.author           = { 'UPSIDER Inc.' => 'app@up-sider.com' }
  s.source           = { :path => '.' }
  s.source_files = 'share_media/Sources/share_media/BaseShareViewController.swift', 'share_media/Sources/share_media/ShareMediaUtils.swift'
  s.platform = :ios, '16.0'
  s.swift_version = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
