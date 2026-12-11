import 'dart:io';

// Acrescenta apenas a pasta de imagens, mantendo as dependências existentes.
String incluirImagensInicio(String conteudo) {
  final quebra = conteudo.contains('\r\n') ? '\r\n' : '\n';
  final linhas = conteudo.split(RegExp(r'\r?\n'));
  final inicio = linhas.indexWhere(
    (linha) => RegExp(r'^flutter:\s*(?:#.*)?$').hasMatch(linha),
  );
  if (inicio < 0) {
    throw const FormatException(
      'Não encontrei o bloco flutter: habitual. '
      'O ficheiro não foi alterado.',
    );
  }
  var fim = inicio + 1;
  while (fim < linhas.length) {
    final linha = linhas[fim];
    if (linha.trim().isNotEmpty &&
        !linha.trimLeft().startsWith('#') &&
        !linha.startsWith(' ')) {
      break;
    }
    fim++;
  }
  int? indiceAssets;
  for (var i = inicio + 1; i < fim; i++) {
    if (RegExp(r'^  assets:').hasMatch(linhas[i])) {
      if (indiceAssets != null ||
          !RegExp(r'^  assets:\s*(?:#.*)?$').hasMatch(linhas[i])) {
        throw const FormatException(
          'O bloco assets: usa outro formato. '
          'O ficheiro não foi alterado; consulta LEIA-ME_INICIO.md.',
        );
      }
      indiceAssets = i;
    }
  }
  if (indiceAssets == null) {
    linhas.insertAll(inicio + 1, ['  assets:', '    - assets/inicio/']);
  } else {
    var primeiroItem = true;
    for (var i = indiceAssets + 1; i < fim; i++) {
      final linha = linhas[i];
      if (linha.trim().isEmpty || linha.trimLeft().startsWith('#')) continue;
      if (linha.startsWith('  -')) {
        throw const FormatException(
          'O bloco assets: usa outra indentação. '
          'O ficheiro não foi alterado; consulta LEIA-ME_INICIO.md.',
        );
      }
      if (!linha.startsWith('    ')) break;
      if (primeiroItem && !RegExp(r'^    -\s').hasMatch(linha)) {
        throw const FormatException(
          'Não reconheci a lista de imagens. '
          'O ficheiro não foi alterado.',
        );
      }
      primeiroItem = false;
      final item = linha.trim();
      if (RegExp(r'''^-\s*['"]?assets/inicio/['"]?\s*(?:#.*)?$''')
          .hasMatch(item)) {
        return conteudo;
      }
    }
    linhas.insert(indiceAssets + 1, '    - assets/inicio/');
  }
  return linhas.join(quebra);
}

void main() {
  final pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) {
    stderr.writeln('Executa este comando na pasta o_meu_pendura.');
    exitCode = 1;
    return;
  }
  for (final nome in [
    'citadino.png',
    'desportivo.jpeg',
    'jipe.png',
    'moto.png',
    'trotinete.png',
  ]) {
    if (!File('assets/inicio/$nome').existsSync()) {
      stderr.writeln(
        'Falta assets/inicio/$nome. Extrai primeiro o ZIP completo.',
      );
      exitCode = 1;
      return;
    }
  }
  try {
    final anterior = pubspec.readAsStringSync();
    final atualizado = incluirImagensInicio(anterior);
    if (atualizado == anterior) {
      stdout.writeln('As imagens de entrada já estão configuradas.');
      return;
    }
    final copia = File('pubspec.yaml.antes_inicio');
    if (!copia.existsSync()) copia.writeAsStringSync(anterior, flush: true);
    pubspec.writeAsStringSync(atualizado, flush: true);
    stdout.writeln(
      'Imagens configuradas. Foi guardada uma cópia em '
      'pubspec.yaml.antes_inicio. Executa agora flutter pub get.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível atualizar pubspec.yaml: ${erro.message}');
    exitCode = 1;
  }
}
