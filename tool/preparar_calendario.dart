import 'dart:io';

String configurarDependenciaCalendario(String original) {
  final quebra = original.contains('\r\n') ? '\r\n' : '\n';
  final linhas = original.split(RegExp(r'\r?\n'));
  final inicios = <int>[
    for (var i = 0; i < linhas.length; i++)
      if (RegExp(r'^dependencies:\s*(?:#.*)?$').hasMatch(linhas[i])) i,
  ];
  if (inicios.length != 1) {
    throw const FormatException(
      'Não encontrei um bloco dependencies: normal. O ficheiro não foi alterado.',
    );
  }
  final inicio = inicios.single;
  var fim = inicio + 1;
  while (fim < linhas.length) {
    final l = linhas[fim];
    if (l.trim().isNotEmpty &&
        !l.startsWith(' ') &&
        !l.trimLeft().startsWith('#')) {
      break;
    }
    fim++;
  }
  final existentes = <int>[
    for (var i = inicio + 1; i < fim; i++)
      if (RegExp(r'^  pendura_calendario:').hasMatch(linhas[i])) i,
  ];
  if (existentes.isNotEmpty) {
    if (existentes.length != 1) {
      throw const FormatException('Dependência pendura_calendario repetida.');
    }
    final i = existentes.single;
    if (linhas[i].trim() != 'pendura_calendario:' ||
        i + 1 >= fim ||
        linhas[i + 1].trim() != 'path: packages/pendura_calendario') {
      throw const FormatException(
        'A dependência do calendário usa outra configuração. Consulta o LEIA-ME_CALENDARIO.md.',
      );
    }
    return original;
  }
  linhas.insertAll(inicio + 1, [
    '  pendura_calendario:',
    '    path: packages/pendura_calendario',
  ]);
  return linhas.join(quebra);
}

String configurarPlistCalendario(String original) {
  if (!original.contains('<plist') ||
      !original.contains('</plist>') ||
      !original.contains('</dict>')) {
    throw const FormatException(
      'O Info.plist não está no formato XML esperado.',
    );
  }
  final quebra = original.contains('\r\n') ? '\r\n' : '\n';
  var s = original.replaceAll('\r\n', '\n');
  final novos = <String>[];
  const valores = {
    'NSCalendarsUsageDescription': 'Permite abrir o editor para guardares os prazos dos teus veículos no calendário.',
    'NSContactsUsageDescription': 'Permite ao editor de calendário completar contactos e locais quando os introduzires.',
  };
  for (final item in valores.entries) {
    final chave = '<key>${item.key}</key>';
    final encontrados = chave.allMatches(s).length;
    if (encontrados > 1) {
      throw FormatException('Chave ${item.key} repetida no Info.plist.');
    }
    if (encontrados == 0) {
      novos.add('\t$chave\n\t<string>${item.value}</string>');
    }
  }
  const localizacoes = '<key>CFBundleLocalizations</key>';
  if (!s.contains(localizacoes)) {
    novos.add(
      '\t$localizacoes\n\t<array>\n\t\t<string>pt-PT</string>\n\t</array>',
    );
  } else {
    final m = RegExp(
      r'<key>CFBundleLocalizations</key>\s*<array>([\s\S]*?)</array>',
    ).firstMatch(s);
    if (m == null) {
      throw const FormatException('CFBundleLocalizations usa outro formato.');
    }
    if (!m[1]!.contains('<string>pt-PT</string>')) {
      final pos = s.indexOf('</array>', m.start);
      s = s.replaceRange(pos, pos, '\t<string>pt-PT</string>\n\t');
    }
  }
  if (novos.isNotEmpty) {
    final pos = s.lastIndexOf('</dict>');
    s = s.replaceRange(pos, pos, '${novos.join('\n')}\n');
  }
  return quebra == '\r\n' ? s.replaceAll('\n', '\r\n') : s;
}

void main() {
  try {
    const recursos = [
      'packages/pendura_calendario/pubspec.yaml',
      'packages/pendura_calendario/lib/pendura_calendario.dart',
      'packages/pendura_calendario/android/src/main/java/pt/omeupendura/calendario/PenduraCalendarioPlugin.java',
      'packages/pendura_calendario/ios/pendura_calendario/Sources/pendura_calendario/PenduraCalendarioPlugin.swift',
    ];
    for (final recurso in recursos) {
      if (!File(recurso).existsSync()) {
        throw FormatException(
          'Falta $recurso. Extrai o ZIP completo na pasta do projeto.',
        );
      }
    }
    final pubspec = File('pubspec.yaml');
    if (!pubspec.existsSync()) {
      throw const FormatException(
        'Executa o comando na pasta G:\\Projetos\\o_meu_pendura.',
      );
    }
    final antes = {'pubspec.yaml': pubspec.readAsStringSync()};
    final depois = {
      'pubspec.yaml': configurarDependenciaCalendario(antes['pubspec.yaml']!),
    };
    final plist = File('ios/Runner/Info.plist');
    if (plist.existsSync()) {
      antes[plist.path] = plist.readAsStringSync();
      depois[plist.path] = configurarPlistCalendario(antes[plist.path]!);
    }
    final escritos = <String>[];
    try {
      for (final item in depois.entries) {
        if (antes[item.key] == item.value) {
          continue;
        }
        final copia = File('${item.key}.antes_calendario');
        if (!copia.existsSync()) {
          copia.writeAsStringSync(antes[item.key]!, flush: true);
        }
        escritos.add(item.key);
        File(item.key).writeAsStringSync(item.value, flush: true);
      }
    } catch (_) {
      for (final caminho in escritos.reversed) {
        File(caminho).writeAsStringSync(antes[caminho]!, flush: true);
      }
      rethrow;
    }
    stdout.writeln(
      'Calendário configurado. ${escritos.length} ficheiros atualizados. '
      'As cópias anteriores terminam em .antes_calendario.',
    );
    if (!plist.existsSync()) {
      stdout.writeln(
        'O projeto iOS ainda não tem Info.plist; volta a executar este script quando o adicionares.',
      );
    }
    stdout.writeln(
      'Executa flutter pub get, flutter analyze e flutter test. Depois para e volta a executar a app.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível preparar o calendário: ${erro.message}');
    exitCode = 1;
  }
}
