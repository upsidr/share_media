Pod::Spec.new do |s|
  s.name             = 'share_media_extension'
  s.version          = '0.0.1'
  s.summary          = 'Share media extension support without Flutter dependency.'
  s.description      = <<-DESC
Share media extension support for App Extensions (no Flutter dependency).
                       DESC
  s.homepage         = 'https://github.com/upsidr/share_media'
  s.license          = { :type => 'MIT' }
  s.author           = { 'UPSIDER Inc.' => 'app@up-sider.com' }
  s.source           = { :path => '.' }
  s.source_files = 'Classes/BaseShareViewController.swift', 'Classes/ShareMediaUtils.swift'
  s.platform = :ios, '16.0'
  s.swift_version = '5.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
