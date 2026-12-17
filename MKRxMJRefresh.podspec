Pod::Spec.new do |s|
  s.name = 'MKRxMJRefresh'
  s.version = '1.0.0'
  s.summary = 'MJRefresh 的 RxSwift 状态观察和绑定'
  s.homepage = 'https://github.com/Fushanshui-j/MKRxMJRefresh'
  s.author = 'Fushanshui'
  s.license = { :type => 'Proprietary', :file => 'LICENSE' }
  s.source = { :git => 'https://github.com/Fushanshui-j/MKRxMJRefresh.git', :tag => s.version.to_s }
  s.ios.deployment_target = '16.0'
  s.swift_version = '6.0'
  s.source_files = 'Sources/MKRxMJRefresh/**/*.swift'
  s.dependency 'MJRefresh', '~> 3.7.9'
  s.dependency 'RxSwift', '~> 6.9'
  s.dependency 'RxCocoa', '~> 6.9'
end
