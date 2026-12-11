import 'dart:io';

import 'preparar_historico.dart' show incluirRecursoHistorico;

const _familiaManrope = [
  '    - family: Manrope',
  '      fonts:',
  '        - asset: assets/fonts/manrope/Manrope-Regular.ttf',
  '          weight: 400',
  '        - asset: assets/fonts/manrope/Manrope-Medium.ttf',
  '          weight: 500',
  '        - asset: assets/fonts/manrope/Manrope-SemiBold.ttf',
  '          weight: 600',
  '        - asset: assets/fonts/manrope/Manrope-Bold.ttf',
  '          weight: 700',
];

String configurarFonteManrope(String conteudo) {
  // A licença acompanha também a versão instalada da aplicação.
  final comLicenca = incluirRecursoHistorico(
    conteudo,
    'assets/fonts/manrope/OFL.txt',
  );
  final quebra = comLicenca.contains('\r\n') ? '\r\n' : '\n';
  final linhas = comLicenca.split(RegExp(r'\r?\n'));
  final cabecalhos = <int>[];
  for (var i = 0; i < linhas.length; i++) {
    if (RegExp(r'^flutter:\s*(?:#.*)?$').hasMatch(linhas[i])) {
      cabecalhos.add(i);
    }
  }
  if (cabecalhos.length != 1) {
    throw const FormatException(
      'O bloco flutter: não é único. '
      'O ficheiro não foi alterado.',
    );
  }
  final inicio = cabecalhos.single;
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
  int? fontes;
  for (var i = inicio + 1; i < fim; i++) {
    if (RegExp(r'^  fonts:').hasMatch(linhas[i])) {
      if (fontes != null ||
          !RegExp(r'^  fonts:\s*(?:\[\]\s*)?(?:#.*)?$').hasMatch(linhas[i])) {
        throw const FormatException(
          'O bloco fonts: usa outro formato. '
          'Consulta LEIA-ME_FONTE.md. O ficheiro não foi alterado.',
        );
      }
      fontes = i;
    }
  }
  if (fontes == null) {
    linhas.insertAll(inicio + 1, ['  fonts:', ..._familiaManrope]);
    return linhas.join(quebra);
  }
  final vazio = linhas[fontes].contains('[]');
  if (vazio) {
    final comentario = linhas[fontes].indexOf('#');
    linhas[fontes] = comentario < 0
        ? '  fonts:'
        : '  fonts: ${linhas[fontes].substring(comentario)}';
  }
  var fimFontes = fontes + 1;
  final familias = <(int, String)>[];
  while (fimFontes < fim) {
    final linha = linhas[fimFontes];
    if (linha.trim().isEmpty || linha.trimLeft().startsWith('#')) {
      fimFontes++;
      continue;
    }
    if (linha.contains('\t')) {
      throw const FormatException(
        'O bloco fonts: contém tabulações. '
        'Consulta LEIA-ME_FONTE.md. O ficheiro não foi alterado.',
      );
    }
    final indentacao = linha.length - linha.trimLeft().length;
    if (indentacao == 2 && !linha.trimLeft().startsWith('-')) {
      break;
    }
    if (indentacao < 4 ||
        (indentacao == 4 && !linha.startsWith('    - family:'))) {
      throw const FormatException(
        'A lista fonts: usa outra indentação. '
        'Consulta LEIA-ME_FONTE.md. O ficheiro não foi alterado.',
      );
    }
    if (indentacao == 4) {
      final valor = linha.substring('    - family:'.length).trim();
      final nome = RegExp(r'''^(?:"([^"]+)"|'([^']+)'|([^#]+?))\s*(?:#.*)?$''')
          .firstMatch(valor);
      if (nome == null) {
        throw const FormatException(
          'Nome de família de fonte inválido. '
          'O ficheiro não foi alterado.',
        );
      }
      familias.add((fimFontes, (nome[1] ?? nome[2] ?? nome[3]!).trim()));
    } else if (familias.isEmpty) {
      throw const FormatException(
        'A lista fonts: está incompleta. '
        'O ficheiro não foi alterado.',
      );
    }
    fimFontes++;
  }
  if (vazio && familias.isNotEmpty) {
    throw const FormatException(
      'O bloco fonts: mistura formatos. '
      'O ficheiro não foi alterado.',
    );
  }
  final manrope = familias.where((f) => f.$2 == 'Manrope').toList();
  if (manrope.length > 1) {
    throw const FormatException(
      'A fonte Manrope está repetida. '
      'O ficheiro não foi alterado.',
    );
  }
  if (manrope.isEmpty) {
    var inserir = fimFontes;
    while (inserir > fontes + 1 && linhas[inserir - 1].trim().isEmpty) {
      inserir--;
    }
    linhas.insertAll(inserir, _familiaManrope);
  } else {
    final posicao = familias.indexOf(manrope.single);
    final inicioFamilia = manrope.single.$1;
    var fimFamilia = posicao + 1 < familias.length
        ? familias[posicao + 1].$1
        : fimFontes;
    while (fimFamilia > inicioFamilia + 1 &&
        (linhas[fimFamilia - 1].trim().isEmpty ||
            linhas[fimFamilia - 1].trimLeft().startsWith('#'))) {
      fimFamilia--;
    }
    linhas.replaceRange(inicioFamilia, fimFamilia, _familiaManrope);
  }
  return linhas.join(quebra);
}

void main() {
  final pubspec = File('pubspec.yaml');
  if (!pubspec.existsSync()) {
    stderr.writeln('Executa o comando na pasta G:\\Projetos\\o_meu_pendura.');
    exitCode = 1;
    return;
  }
  for (final nome in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    if (!File('assets/fonts/manrope/Manrope-$nome.ttf').existsSync()) {
      stderr.writeln(
        'Falta a fonte Manrope-$nome.ttf. Extrai primeiro todo o ZIP.',
      );
      exitCode = 1;
      return;
    }
  }
  if (!File('assets/fonts/manrope/OFL.txt').existsSync()) {
    stderr.writeln('Falta a licença da fonte. Extrai primeiro todo o ZIP.');
    exitCode = 1;
    return;
  }
  try {
    final antes = pubspec.readAsStringSync();
    final depois = configurarFonteManrope(antes);
    if (antes == depois) {
      stdout.writeln('A fonte Manrope já está configurada.');
      return;
    }
    final copia = File('pubspec.yaml.antes_fonte');
    if (!copia.existsSync()) {
      copia.writeAsStringSync(antes, flush: true);
    }
    pubspec.writeAsStringSync(depois, flush: true);
    stdout.writeln(
      'Fonte Manrope configurada. Foi guardada uma cópia em '
      'pubspec.yaml.antes_fonte. Executa agora flutter pub get.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível configurar a fonte: ${erro.message}');
    exitCode = 1;
  }
}
