import 'dart:io';

String incluirRecursoHistorico(String conteudo, String recurso) {
  final quebra = conteudo.contains('\r\n') ? '\r\n' : '\n';
  final linhas = conteudo.split(RegExp(r'\r?\n'));
  final inicio = linhas.indexWhere(
    (l) => RegExp(r'^flutter:\s*(?:#.*)?$').hasMatch(l),
  );
  if (inicio < 0) {
    throw const FormatException(
      'Não encontrei o bloco flutter:. O ficheiro não foi alterado.',
    );
  }
  var fim = inicio + 1;
  while (fim < linhas.length) {
    final l = linhas[fim];
    if (l.trim().isNotEmpty &&
        !l.trimLeft().startsWith('#') &&
        !l.startsWith(' ')) {
      break;
    }
    fim++;
  }
  int? assets;
  for (var i = inicio + 1; i < fim; i++) {
    if (RegExp(r'^  assets:').hasMatch(linhas[i])) {
      if (assets != null ||
          !RegExp(r'^  assets:\s*(?:#.*)?$').hasMatch(linhas[i])) {
        throw const FormatException(
          'O bloco assets: usa outro formato. '
          'Consulta LEIA-ME_HISTORICO.md. O ficheiro não foi alterado.',
        );
      }
      assets = i;
    }
  }
  if (assets == null) {
    linhas.insertAll(inicio + 1, ['  assets:', '    - $recurso']);
  } else {
    for (var i = assets + 1; i < fim; i++) {
      final linha = linhas[i];
      if (linha.trim().isEmpty || linha.trimLeft().startsWith('#')) continue;
      if (!linha.startsWith('    ')) {
        if (linha.startsWith('  -')) {
          throw const FormatException(
            'A lista assets: usa outra indentação. '
            'Consulta LEIA-ME_HISTORICO.md. O ficheiro não foi alterado.',
          );
        }
        break;
      }
      if (!RegExp(r'^    -\s').hasMatch(linha)) {
        throw const FormatException(
          'A lista assets: usa outro formato. '
          'Consulta LEIA-ME_HISTORICO.md. O ficheiro não foi alterado.',
        );
      }
      final padrao = RegExp(
        '^-\\s*[\'"]?${RegExp.escape(recurso)}[\'"]?\\s*(?:#.*)?\$',
      );
      if (padrao.hasMatch(linha.trim())) return conteudo;
    }
    linhas.insert(assets + 1, '    - $recurso');
  }
  return linhas.join(quebra);
}

String configurarHistorico(String conteudo) {
  var resultado = incluirRecursoHistorico(
    conteudo,
    'assets/tessdata_config.json',
  );
  resultado = incluirRecursoHistorico(resultado, 'assets/tessdata/');
  return resultado;
}

void main() {
  final pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) {
    stderr.writeln('Executa o comando na pasta G:\\Projetos\\o_meu_pendura.');
    exitCode = 1;
    return;
  }
  for (final recurso in [
    'assets/tessdata_config.json',
    'assets/tessdata/por.traineddata',
    'assets/tessdata/eng.traineddata',
  ]) {
    if (!File(recurso).existsSync()) {
      stderr.writeln('Falta $recurso. Extrai primeiro todo o ZIP.');
      exitCode = 1;
      return;
    }
  }
  try {
    final antes = pubspec.readAsStringSync();
    final depois = configurarHistorico(antes);
    if (antes == depois) {
      stdout.writeln('A leitura de documentos já está configurada.');
      return;
    }
    final copia = File('pubspec.yaml.antes_historico');
    if (!copia.existsSync()) copia.writeAsStringSync(antes, flush: true);
    pubspec.writeAsStringSync(depois, flush: true);
    stdout.writeln(
      'Histórico configurado. Foi guardada uma cópia do pubspec.yaml. '
      'Executa agora flutter pub get.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível configurar: ${erro.message}');
    exitCode = 1;
  }
}
