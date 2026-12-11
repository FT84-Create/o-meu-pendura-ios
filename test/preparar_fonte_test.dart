import 'package:flutter_test/flutter_test.dart';

import '../tool/preparar_fonte.dart';

const _pubspec = '''name: o_meu_pendura
dependencies:
  flutter:
    sdk: flutter
  pdfrx: 2.6.6
  crypto: ^3.0.8
flutter:
  uses-material-design: true
  assets:
    - assets/inicio/
    - assets/tessdata/
''';

void main() {
  test('Regista os pesos e a licença sem alterar dependências ou imagens', () {
    final resultado = configurarFonteManrope(_pubspec);
    expect(resultado, contains('  pdfrx: 2.6.6\n  crypto: ^3.0.8'));
    expect(resultado, contains('  uses-material-design: true'));
    expect(resultado, contains('    - assets/inicio/'));
    expect(resultado, contains('    - assets/tessdata/'));
    expect(resultado, contains('    - assets/fonts/manrope/OFL.txt'));
    for (final (nome, peso) in [
      ('Regular', 400),
      ('Medium', 500),
      ('SemiBold', 600),
      ('Bold', 700),
    ]) {
      expect(
        resultado,
        contains(
          '        - asset: assets/fonts/manrope/'
          'Manrope-$nome.ttf\n          weight: $peso',
        ),
      );
    }
  });

  test('Preserva outras famílias e regista Manrope uma única vez', () {
    const anterior =
        '  fonts:\n'
        '    - family: FonteAnterior\n'
        '      fonts:\n'
        '        - asset: assets/fonte_anterior.ttf\n'
        '          weight: 400\n';
    final entrada = '$_pubspec$anterior';
    final resultado = configurarFonteManrope(entrada);
    expect(resultado, contains(anterior));
    expect(configurarFonteManrope(resultado), resultado);
    expect(RegExp(r'family: Manrope').allMatches(resultado), hasLength(1));
    expect(
      RegExp(r'- assets/fonts/manrope/OFL.txt').allMatches(resultado),
      hasLength(1),
    );
  });

  test('Atualiza apenas a família Manrope já existente', () {
    const outra =
        '    - family: Outra\n'
        '      fonts:\n'
        '        - asset: assets/outra.ttf\n';
    final entrada =
        '$_pubspec  fonts:\n'
        '    - family: "Manrope"\n'
        '      fonts:\n'
        '        - asset: assets/manrope_antiga.ttf\n'
        '$outra';
    final resultado = configurarFonteManrope(entrada);
    expect(resultado, contains(outra));
    expect(resultado, isNot(contains('assets/manrope_antiga.ttf')));
    expect(RegExp(r'family: Manrope').allMatches(resultado), hasLength(1));
    expect(configurarFonteManrope(resultado), resultado);
  });

  test('Aceita uma lista vazia e mantém os finais de linha do Windows', () {
    final entrada = '$_pubspec  fonts: [] # fontes\n'.replaceAll('\n', '\r\n');
    final resultado = configurarFonteManrope(entrada);
    expect(resultado, contains('  fonts: # fontes\r\n'));
    expect(resultado.replaceAll('\r\n', ''), isNot(contains('\n')));
    expect(resultado.endsWith('\r\n'), isTrue);
    expect(configurarFonteManrope(resultado), resultado);
  });

  test(
    'Recusa formatos inesperados e famílias repetidas antes de escrever',
    () {
      final invalidos = [
        'name: sem_bloco_flutter\n',
        '$_pubspec  fonts: [{family: Outra}]\n',
        '$_pubspec  fonts:\n  - family: Outra\n',
        '$_pubspec  fonts:\n    - family: Manrope\n'
            '      fonts:\n        - asset: a.ttf\n'
            '    - family: Manrope\n      fonts:\n        - asset: b.ttf\n',
        '$_pubspec  fonts: []\n  fonts: []\n',
        '${_pubspec}flutter:\n  uses-material-design: true\n',
      ];
      for (final conteudo in invalidos) {
        expect(() => configurarFonteManrope(conteudo), throwsFormatException);
      }
    },
  );
}
