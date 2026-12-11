import 'package:flutter_test/flutter_test.dart';

import '../tool/preparar_inicio.dart';

void main() {
  test(
    'Acrescenta imagens sem alterar as dependências ou o desenho existente',
    () {
      const pubspec =
          'name: o_meu_pendura\n'
          'dependencies:\n  flutter:\n    sdk: flutter\n'
          '  shared_preferences: ^2.5.6\n'
          'flutter:\n  uses-material-design: true\n';
      expect(
        incluirImagensInicio(pubspec),
        pubspec.replaceFirst(
          'flutter:\n  uses-material-design:',
          'flutter:\n  assets:\n    - assets/inicio/\n  uses-material-design:',
        ),
      );
    },
  );

  test(
    'Mantém imagens e fontes já existentes e não duplica a configuração',
    () {
      const pubspec =
          'flutter:\n  uses-material-design: true\n'
          '  assets:\n    - assets/logo.png\n'
          '  fonts:\n    - family: Exemplo\n      fonts:\n'
          '        - asset: assets/fonte.ttf\n';
      final alterado = incluirImagensInicio(pubspec);
      expect(alterado, contains('    - assets/logo.png\n'));
      expect(alterado, contains('  fonts:\n    - family: Exemplo\n'));
      expect(incluirImagensInicio(alterado), alterado);
      expect('assets/inicio/'.allMatches(alterado), hasLength(1));
    },
  );

  test('Reconhece uma pasta já configurada com aspas e preserva CRLF', () {
    const pubspec =
        'flutter:\r\n  assets:\r\n'
        '    - "assets/inicio/" # fotografias\r\n';
    expect(incluirImagensInicio(pubspec), pubspec);
    final novo = incluirImagensInicio(
      'flutter:\r\n  uses-material-design: true\r\n',
    );
    expect(novo, contains('  assets:\r\n    - assets/inicio/\r\n'));
  });

  test('Recusa formatos não reconhecidos antes de escrever', () {
    expect(
      () => incluirImagensInicio('flutter:\n  assets: [assets/logo.png]\n'),
      throwsFormatException,
    );
    expect(
      () => incluirImagensInicio('flutter:\n  assets:\n  - assets/logo.png\n'),
      throwsFormatException,
    );
  });

  test('Não confunde a dependência flutter com a secção de configuração', () {
    expect(
      () =>
          incluirImagensInicio('dependencies:\n  flutter:\n    sdk: flutter\n'),
      throwsFormatException,
    );
  });
}
