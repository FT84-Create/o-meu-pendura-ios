import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/localizar_jdk.dart';

String normal(String pasta) => pasta.replaceAll(r'\', '/');

void main() {
  test(
    'Usa o JDK do Flutter numa instalação personalizada, com espaços',
    () async {
      const pasta = r'G:\Ferramentas\Java 21';
      final comandos = <List<String>>[];
      final jdk = await localizarJdk(
        ambiente: {'JAVA_HOME': r'C:\Java\outro'},
        windows: true,
        consultarFlutter: (args) async {
          comandos.add(args);
          return ProcessResult(1, 0, jsonEncode({'jdk-dir': pasta}), '');
        },
        verificarPasta: (p) => normal(p) == normal(pasta),
      );
      expect(jdk, pasta);
      expect(comandos, [
        ['config', '--machine'],
      ]);
    },
  );

  test('Usa o JBR de um Android Studio fora de Program Files', () async {
    final jdk = await localizarJdk(
      ambiente: {},
      windows: true,
      consultarFlutter: (_) async => ProcessResult(
        1,
        0,
        jsonEncode({'android-studio-dir': r'D:\Programas\Android Studio'}),
        '',
      ),
      verificarPasta: (p) => normal(p) == 'D:/Programas/Android Studio/jbr',
    );
    expect(normal(jdk), 'D:/Programas/Android Studio/jbr');
  });

  test(
    'Aceita a configuração textual se o Flutter não devolver JSON',
    () async {
      final jdk = await localizarJdk(
        ambiente: {},
        windows: true,
        consultarFlutter: (args) async => ProcessResult(
          1,
          args.last == '--machine' ? 1 : 0,
          args.last == '--list'
              ? 'All Settings:\n  jdk-dir: "G:\\Java com espaços"\n'
              : '',
          '',
        ),
        verificarPasta: (p) => normal(p) == 'G:/Java com espaços',
      );
      expect(jdk, r'G:\Java com espaços');
    },
  );

  test(
    'Aceita JAVA_HOME entre aspas ou a pasta bin no PATH sem executar doctor',
    () async {
      Future<ProcessResult> consultar(List<String> args) async {
        expect(args.first, 'config');
        throw const ProcessException('flutter', [], 'Indisponível');
      }

      final jdk = await localizarJdk(
        ambiente: {'JAVA_HOME': r'"D:\Java\jdk-21\bin"'},
        windows: true,
        consultarFlutter: consultar,
        verificarPasta: (p) => normal(p) == 'D:/Java/jdk-21',
      );
      expect(normal(jdk), 'D:/Java/jdk-21');
      final doPath = await localizarJdk(
        ambiente: {'Path': r'C:\Windows;D:\Java\jdk-21\bin;C:\OutraPasta'},
        windows: true,
        consultarFlutter: consultar,
        verificarPasta: (p) => normal(p) == 'D:/Java/jdk-21',
      );
      expect(normal(doPath), 'D:/Java/jdk-21');
    },
  );

  test('Encontra instalações Android Studio por utilizador', () async {
    final jdk = await localizarJdk(
      ambiente: {'LOCALAPPDATA': r'C:\Users\José\AppData\Local'},
      windows: true,
      consultarFlutter: (_) async => ProcessResult(1, 0, '{}', ''),
      verificarPasta: (p) =>
          normal(p) ==
          'C:/Users/José/AppData/Local/Programs/Android Studio/jbr',
    );
    expect(
      normal(jdk),
      'C:/Users/José/AppData/Local/Programs/Android Studio/jbr',
    );
  });

  test(
    'Lê Java binary at mesmo com cores ANSI e doctor a devolver outro erro',
    () async {
      final jdk = await localizarJdk(
        ambiente: {},
        windows: true,
        consultarFlutter: (args) async => ProcessResult(
          1,
          1,
          args.first == 'doctor'
              ? '\x1B[32m    • Java binary at: G:\\Java\\jdk-21\\bin\\java.exe\x1B[0m\n'
              : '',
          'Outra verificação falhou.',
        ),
        verificarPasta: (p) => normal(p) == 'G:/Java/jdk-21',
      );
      expect(normal(jdk), 'G:/Java/jdk-21');
    },
  );

  test(
    'A falta de JDK mantém uma mensagem útil sem publicar a saída bruta',
    () async {
      await expectLater(
        localizarJdk(
          ambiente: {},
          windows: true,
          consultarFlutter: (_) async =>
              ProcessResult(1, 1, 'informação privada', ''),
          verificarPasta: (_) => false,
        ),
        throwsA(
          isA<FormatException>()
              .having((e) => e.message, 'mensagem', contains('Java binary at'))
              .having(
                (e) => e.message,
                'saída privada',
                isNot(contains('informação privada')),
              ),
        ),
      );
    },
  );

  test('Uma pasta só com java é recusada; também precisa de keytool', () async {
    final pasta = Directory.systemTemp.createTempSync('pendura_jdk_test_');
    addTearDown(() => pasta.deleteSync(recursive: true));
    final sufixo = Platform.isWindows ? '.exe' : '';
    Directory('${pasta.path}/bin').createSync();
    File('${pasta.path}/bin/java$sufixo').writeAsStringSync('fixture');
    Future<ProcessResult> consultar(List<String> _) async =>
        ProcessResult(1, 0, jsonEncode({'jdk-dir': pasta.path}), '');
    await expectLater(
      localizarJdk(ambiente: {}, consultarFlutter: consultar),
      throwsFormatException,
    );
    File('${pasta.path}/bin/keytool$sufixo').writeAsStringSync('fixture');
    expect(
      await localizarJdk(ambiente: {}, consultarFlutter: consultar),
      pasta.path,
    );
  });
}
