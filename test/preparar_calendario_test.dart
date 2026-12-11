import 'package:flutter_test/flutter_test.dart';

import '../tool/preparar_calendario.dart';

void main() {
  const pubspec = '''name: o_meu_pendura
dependencies:
  flutter:
    sdk: flutter
  pdfrx: 2.6.6
dev_dependencies:
  flutter_test:
    sdk: flutter
flutter:
  uses-material-design: true
  fonts:
    - family: Manrope
      fonts:
        - asset: assets/fonts/manrope/Manrope-Regular.ttf
''';
  test('Regista o plugin local sem alterar dependências e fontes', () {
    final s = configurarDependenciaCalendario(pubspec);
    expect(
      s,
      contains(
        '  pendura_calendario:\n    path: packages/pendura_calendario\n',
      ),
    );
    expect(s, contains('  pdfrx: 2.6.6'));
    expect(s, contains('family: Manrope'));
    expect(configurarDependenciaCalendario(s), s);
  });
  test('Mantém CRLF e não insere a dependência em dev_dependencies', () {
    final s = configurarDependenciaCalendario(pubspec.replaceAll('\n', '\r\n'));
    expect(s, contains('\r\n'));
    expect(
      s.indexOf('pendura_calendario:'),
      lessThan(s.indexOf('dev_dependencies:')),
    );
    expect(configurarDependenciaCalendario(s), s);
  });
  test('Prepara as descrições iOS sem pedir acesso completo no iOS 17', () {
    const plist =
        '<?xml version="1.0"?><plist version="1.0"><dict>'
        '<key>CFBundleDisplayName</key><string>O Meu Pendura</string>'
        '</dict></plist>';
    final s = configurarPlistCalendario(plist);
    expect(s, contains('<key>NSCalendarsUsageDescription</key>'));
    expect(s, contains('<key>NSContactsUsageDescription</key>'));
    expect(s, contains('<string>pt-PT</string>'));
    expect(s, isNot(contains('NSCalendarsFullAccessUsageDescription')));
    expect(configurarPlistCalendario(s), s);
  });
  test(
    'Preserva as descrições e idiomas existentes ao acrescentar português',
    () {
      const plist =
          '<plist><dict>'
          '<key>NSCalendarsUsageDescription</key><string>Descrição existente</string>'
          '<key>CFBundleLocalizations</key><array><string>en</string></array>'
          '</dict></plist>';
      final s = configurarPlistCalendario(plist);
      expect(s, contains('Descrição existente'));
      expect(s, contains('<string>en</string>'));
      expect(configurarPlistCalendario(s), s);
    },
  );
  test(
    'Rejeita configurações ambíguas ou incompletas antes de as escrever',
    () {
      expect(
        () => configurarDependenciaCalendario('dependencies: {}'),
        throwsFormatException,
      );
      expect(
        () => configurarDependenciaCalendario(
          'dependencies:\n  pendura_calendario: 1.0.0\n',
        ),
        throwsFormatException,
      );
      expect(
        () => configurarPlistCalendario('dados incompletos'),
        throwsFormatException,
      );
    },
  );
}
