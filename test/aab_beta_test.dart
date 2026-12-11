import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/apoio_aab_beta.dart';
import '../tool/apoio_apk_beta.dart';
import '../tool/preparar_protecao.dart';

void main() {
  test('APK continua a ser o formato por omissão; AAB é explícito', () {
    expect(lerFormatoDistribuicaoBeta([]), FormatoDistribuicaoBeta.apk);
    expect(lerFormatoDistribuicaoBeta(['--aab']), FormatoDistribuicaoBeta.aab);
    expect(
      () => lerFormatoDistribuicaoBeta(['--outro']),
      throwsFormatException,
    );
    expect(
      () => lerFormatoDistribuicaoBeta(['--aab', '--aab']),
      throwsFormatException,
    );
    expect(proximaCompilacao('version: $versaoPublica+8', 12), 13);
  });

  test('Retira assinaturas antigas e preserva todos os módulos e recursos', () {
    final conteudos = <String, List<int>>{
      'BundleConfig.pb': [1, 2, 3],
      'base/manifest/AndroidManifest.xml': [4, 5, 6],
      'base/dex/classes.dex': [7, 8],
      'base/assets/flutter_assets/AssetManifest.bin': [9, 10],
      'META-INF/services/exemplo.RSA': [11],
      'META-INF/NOTICE': utf8.encode('Licença preservada'),
      'META-INF/MANIFEST.MF': utf8.encode('Manifest-Version: 1.0\r\n\r\n'),
    };
    final arquivo = Archive();
    for (final entry in conteudos.entries) {
      arquivo.addFile(ArchiveFile(entry.key, entry.value.length, entry.value));
    }
    for (final nome in [
      'DEBUG.SF',
      'DEBUG.RSA',
      'OUTRO.EC',
      'OUTRO.DSA',
      'SIG-OUTRO',
    ]) {
      arquivo.addFile(ArchiveFile('META-INF/$nome', 1, [12]));
    }
    final limpo = ZipDecoder().decodeBytes(
      prepararAabParaAssinar(ZipEncoder().encode(arquivo)),
      verify: true,
    );
    expect(limpo.files.map((f) => f.name).toSet(), conteudos.keys.toSet());
    for (final entry in conteudos.entries) {
      expect(limpo.findFile(entry.key)!.content, entry.value);
    }
  });

  test('Um ZIP que não seja um bundle completo é recusado', () {
    final arquivo = Archive()..addFile(ArchiveFile('apenas.txt', 1, [1]));
    expect(
      () => prepararAabParaAssinar(ZipEncoder().encode(arquivo)),
      throwsFormatException,
    );
  });

  const manifesto =
      '<manifest xmlns:a="http://schemas.android.com/apk/res/android" '
      'package="pt.exemplo.pendura" a:versionCode="13" a:versionName="$versaoPublica">'
      '<uses-permission a:name="android.permission.INTERNET"/>'
      '<application a:debuggable="false"/></manifest>';

  test(
    'Verifica a versão no manifesto compilado e respeita o namespace Android',
    () {
      expect(validarManifestoAab(manifesto, 13), 'pt.exemplo.pendura');
      expect(
        validarManifestoAab(
          manifesto.replaceAll(' a:debuggable="false"', ''),
          13,
        ),
        'pt.exemplo.pendura',
      );
      expect(() => validarManifestoAab(manifesto, 14), throwsFormatException);
      expect(
        () => validarManifestoAab(
          manifesto.replaceAll(versaoPublica, '0.2.1'),
          13,
        ),
        throwsFormatException,
      );
      expect(
        () => validarManifestoAab(
          manifesto.replaceAll('pt.exemplo.pendura', ''),
          13,
        ),
        throwsFormatException,
      );
      expect(
        () => validarManifestoAab(
          manifesto.replaceAll(
            'http://schemas.android.com/apk/res/android',
            'http://exemplo.invalid',
          ),
          13,
        ),
        throwsFormatException,
      );
    },
  );

  test('Recusa depuração, aplicação ausente ou ambígua e Internet só em comentários', () {
    expect(
      () => validarManifestoAab(manifesto.replaceAll('"false"', '"true"'), 13),
      throwsFormatException,
    );
    expect(
      () => validarManifestoAab(
        manifesto.replaceAll('<application a:debuggable="false"/>', ''),
        13,
      ),
      throwsFormatException,
    );
    expect(
      () => validarManifestoAab(
        manifesto.replaceAll('</manifest>', '<application/></manifest>'),
        13,
      ),
      throwsFormatException,
    );
    expect(
      () => validarManifestoAab(
        manifesto
            .replaceAll('<uses-permission', '<!-- <uses-permission')
            .replaceAll('INTERNET"/>', 'INTERNET"/> -->'),
        13,
      ),
      throwsFormatException,
    );
  });

  test('A localização recusa saídas ausentes ou ambíguas e aceita os dois nomes Flutter', () {
    final pasta = Directory.systemTemp.createTempSync('pendura_aab_');
    addTearDown(() => pasta.deleteSync(recursive: true));
    expect(() => localizarAabGerado(pasta), throwsFormatException);
    final primeiro = File('${pasta.path}/app-release.aab')
      ..writeAsBytesSync([1]);
    expect(localizarAabGerado(pasta).path, primeiro.path);
    final segundo = File('${pasta.path}/app.aab')..writeAsBytesSync([2]);
    expect(() => localizarAabGerado(pasta), throwsFormatException);
    primeiro.deleteSync();
    expect(localizarAabGerado(pasta).path, segundo.path);
  });

  test(
    'O bundletool fornecido pelo utilizador é validado antes de execução',
    () async {
      final pasta = Directory.systemTemp.createTempSync('pendura_bundletool_');
      addTearDown(() => pasta.deleteSync(recursive: true));
      final errado = File('${pasta.path}/bundletool.jar')
        ..writeAsStringSync('inválido');
      await expectLater(
        obterBundletool(pasta, fornecido: errado),
        throwsFormatException,
      );
      await expectLater(
        obterBundletool(pasta, fornecido: File('${pasta.path}/ausente.jar')),
        throwsFormatException,
      );
    },
  );

  test('Declara xml diretamente e preserva versões explícitas e a preparação idempotente', () {
    const original =
        'name: teste\ndependencies:\n  flutter:\n    sdk: flutter\n';
    final preparado = prepararDependenciasProtecao(original);
    expect(preparado, contains("  xml: '^6.6.1'"));
    expect(prepararDependenciasProtecao(preparado), preparado);
    final manual = prepararDependenciasProtecao(
      'name: teste\ndependencies:\n  xml: ^6.6.1 # manual\n',
    );
    expect(manual, contains('  xml: ^6.6.1 # manual'));
  });
}
