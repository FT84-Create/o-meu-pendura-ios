import 'package:flutter_test/flutter_test.dart';

import '../tool/apoio_apk_beta.dart';

void main() {
  test(
    'A versão pública sobe o número da última distribuição sem o reutilizar',
    () {
      expect(proximaCompilacao('version: 0.2.1+1\n', 0), 2);
      expect(proximaCompilacao('version: 0.2.1+1\n', 7), 8);
      expect(proximaCompilacao('version: 0.2.1+20\n', 7), 21);
    },
  );

  test('O manifesto release mantém serviços e torna a Internet efetiva fora de comentários', () {
    const manifesto =
        '<manifest xmlns:android="http://schemas.android.com/apk/res/android">\n'
        '<!-- <uses-permission android:name="android.permission.INTERNET"/> </manifest> -->\n'
        '<application android:name="\x24{applicationName}" android:label="Antigo">'
        '<service android:name="ServicoExistente"/></application></manifest>';
    final novo = prepararManifestoBeta(manifesto);
    expect(novo, contains('android:name="\x24{applicationName}"'));
    expect(novo, contains('<service android:name="ServicoExistente"/>'));
    expect(novo, contains('android:label="O Meu Pendura BETA"'));
    expect(
      RegExp('android.permission.INTERNET').allMatches(novo),
      hasLength(2),
    );
    expect(prepararManifestoBeta(novo), novo);
  });

  test('Um manifesto não reconhecido é recusado antes da alteração', () {
    expect(
      () => prepararManifestoBeta(
        '<manifest><application/><application/></manifest>',
      ),
      throwsFormatException,
    );
  });

  test('As propriedades Java conservam caminhos Windows e palavras-passe escapadas', () {
    final dados = lerPropriedadesJava(
      r'sdk.dir=C:\\Users\\Fernando\\AppData\\Local\\Android\\Sdk'
      '\n'
      r'storePassword = espa\u00e7o\:a\=b\\c'
      '\nkeyAlias=pendura\n',
    );
    expect(dados['sdk.dir'], r'C:\Users\Fernando\AppData\Local\Android\Sdk');
    expect(dados['storePassword'], 'espaço:a=b\\c');
    expect(dados['keyAlias'], 'pendura');
    expect(
      () => lerPropriedadesJava('storeFile=quebra\\'),
      throwsFormatException,
    );
  });

  final valido =
      "package: name='pt.exemplo.pendura' versionCode='2' versionName='$versaoPublica'\n"
      "uses-permission: name='android.permission.INTERNET'\n";
  test('O APK final tem de corresponder à versão pedida e ter Internet', () {
    expect(validarManifestoCompilado(valido, 2), 'pt.exemplo.pendura');
    expect(() => validarManifestoCompilado(valido, 3), throwsFormatException);
    expect(
      () => validarManifestoCompilado(
        valido.replaceAll(versaoPublica, '0.1.0'),
        2,
      ),
      throwsFormatException,
    );
    expect(
      () => validarManifestoCompilado(valido.split('\n').first, 2),
      throwsFormatException,
    );
  });

  test('Mesmo com assinatura release, um APK depurável é recusado', () {
    expect(
      () => validarManifestoCompilado('${valido}application-debuggable\n', 2),
      throwsFormatException,
    );
  });

  test(
    'Só é aceite um assinante com o certificado esperado e sem Android Debug',
    () {
      final digest = List.filled(64, 'a').join();
      final outro = List.filled(64, 'b').join();
      final linha = 'Signer #1 certificate SHA-256 digest: $digest\n';
      expect(() => validarCertificadoApk(linha, digest), returnsNormally);
      expect(() => validarCertificadoApk(linha, outro), throwsFormatException);
      expect(
        () => validarCertificadoApk(
          '$linha${linha.replaceFirst('#1', '#2')}',
          digest,
        ),
        throwsFormatException,
      );
      expect(
        () => validarCertificadoApk(
          '${linha}Signer #1 certificate DN: CN=Android Debug',
          digest,
        ),
        throwsFormatException,
      );
    },
  );
}
