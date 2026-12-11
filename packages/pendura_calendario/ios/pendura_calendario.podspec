Pod::Spec.new do |s|
  s.name = 'pendura_calendario'
  s.version = '0.1.0'
  s.summary = 'Editor de eventos de calendário do O Meu Pendura.'
  s.description = 'Abre o editor do sistema para confirmar eventos de veículos.'
  s.homepage = 'https://flutter.dev'
  s.license = { :type => 'Proprietary' }
  s.author = 'O Meu Pendura'
  s.source = { :path => '.' }
  s.source_files = 'pendura_calendario/Sources/pendura_calendario/**/*.swift'
  s.dependency 'Flutter'
  s.platform = :ios, '13.0'
  s.frameworks = 'EventKit', 'EventKitUI'
  s.swift_version = '5.0'
end
