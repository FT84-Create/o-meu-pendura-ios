import 'dart:io';

Future<void> main() async {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln(
      'Executa este comando na pasta do projeto, ao lado de pubspec.yaml.',
    );
    exitCode = 1;
    return;
  }
  final origem = File('flutter_launcher_icons.pendura.yaml');
  const imagens = [
    'assets/icone/pendura.png',
    'assets/icone/pendura_frente.png',
    'assets/icone/pendura_monocromatico.png',
  ];
  if (!origem.existsSync() || imagens.any((nome) => !File(nome).existsSync())) {
    stderr.writeln(
      'Copia também flutter_launcher_icons.pendura.yaml e assets/icone do ZIP.',
    );
    exitCode = 1;
    return;
  }

  final android = File('android/app/src/main/AndroidManifest.xml').existsSync();
  final ios = Directory('ios/Runner/Assets.xcassets').existsSync();
  final web = File('web/manifest.json').existsSync();
  if (!android && !ios && !web) {
    stderr.writeln(
      'Não encontrei as pastas Android, iOS ou web do projeto Flutter.',
    );
    exitCode = 1;
    return;
  }

  // O gerador só é ativado para plataformas que já existem no projeto.
  // O ficheiro de configuração guardado no ZIP mantém-se inalterado.
  var configuracao = origem.readAsStringSync().replaceAll('\r\n', '\n');
  if (!android) {
    configuracao = configuracao.replaceFirst(
      RegExp(r'^  android: true$', multiLine: true),
      '  android: false',
    );
  }
  if (!ios) {
    configuracao = configuracao.replaceFirst(
      RegExp(r'^  ios: true$', multiLine: true),
      '  ios: false',
    );
  }
  if (!web) {
    configuracao = configuracao.replaceFirst(
      RegExp(r'^    generate: true$', multiLine: true),
      '    generate: false',
    );
  }

  final temporario = File(
    'flutter_launcher_icons.pendura_${DateTime.now().microsecondsSinceEpoch}.yaml',
  );
  try {
    temporario.writeAsStringSync(configuracao, flush: true);
    stdout.writeln('A preparar os ícones da app.');
    final processo = await Process.start(Platform.resolvedExecutable, [
      'run',
      'flutter_launcher_icons',
      '-f',
      temporario.path,
    ], mode: ProcessStartMode.inheritStdio);
    exitCode = await processo.exitCode;
    if (exitCode == 0) {
      if (android) {
        final aviso = File(
          'tool/recursos_notificacoes/ic_pendura_notificacao.xml',
        );
        if (aviso.existsSync()) {
          final destino = File(
            'android/app/src/main/res/drawable/ic_pendura_notificacao.xml',
          );
          final novo = aviso.readAsStringSync();
          if (!destino.existsSync() || destino.readAsStringSync() != novo) {
            final copia = File(
              'tool/copias_icone/ic_pendura_notificacao.xml.antes_icone',
            );
            if (destino.existsSync() && !copia.existsSync()) {
              copia.parent.createSync(recursive: true);
              destino.copySync(copia.path);
            }
            destino.parent.createSync(recursive: true);
            destino.writeAsStringSync(novo, flush: true);
          }
        }
      }
      stdout.writeln(
        'Ícones preparados. Volta a compilar a Web ou o APK para os aplicar.',
      );
    } else {
      stderr.writeln(
        'A geração não terminou. Consulta o erro apresentado acima.',
      );
    }
  } on ProcessException {
    stderr.writeln('Não foi possível iniciar o gerador de ícones.');
    stderr.writeln(
      'Instala-o com: flutter pub add --dev flutter_launcher_icons',
    );
    exitCode = 1;
  } on FileSystemException {
    stderr.writeln(
      'Não foi possível gravar os recursos. Confirma o acesso à pasta do projeto.',
    );
    exitCode = 1;
  } finally {
    if (temporario.existsSync()) temporario.deleteSync();
  }
}
