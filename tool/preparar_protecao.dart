import 'dart:io';

String prepararDependenciaAppCheck(String original) {
  return _prepararDependencia(original, 'firebase_app_check', '>=0.4.8 <0.6.0');
}

String prepararDependenciasProtecao(String original) => _prepararDependencia(
  _prepararDependencia(
    prepararDependenciaAppCheck(original),
    'archive',
    '4.0.9',
    manterVersaoExistente: true,
  ),
  'xml',
  '^6.6.1',
  manterVersaoExistente: true,
);

String _prepararDependencia(
  String original,
  String nome,
  String versao, {
  bool manterVersaoExistente = false,
}) {
  final quebra = original.contains('\r\n') ? '\r\n' : '\n';
  final linhas = original.split(RegExp(r'\r?\n'));
  final cabecalhos = <int>[
    for (var i = 0; i < linhas.length; i++)
      if (RegExp(r'^dependencies:[ \t]*(?:#.*)?$').hasMatch(linhas[i])) i,
  ];
  if (cabecalhos.length != 1) {
    throw const FormatException('É necessário um único bloco dependencies.');
  }
  final inicio = cabecalhos.single;
  var fim = linhas.length;
  for (var i = inicio + 1; i < linhas.length; i++) {
    if (RegExp(r'^[A-Za-z_]').hasMatch(linhas[i])) {
      fim = i;
      break;
    }
  }
  final existentes = <int>[
    for (var i = inicio + 1; i < fim; i++)
      if (RegExp('^  ${RegExp.escape(nome)}:').hasMatch(linhas[i])) i,
  ];
  if (existentes.length > 1) {
    throw const FormatException('Dependência repetida.');
  }
  final linha = "  $nome: '$versao'";
  if (existentes.isEmpty) {
    linhas.insert(inicio + 1, linha);
  } else {
    final indice = existentes.single;
    final valor = linhas[indice]
        .substring(linhas[indice].indexOf(':') + 1)
        .trim();
    if (valor.isEmpty || valor.startsWith('{') || valor.startsWith('#')) {
      throw FormatException(
        'Preserva a configuração manual de $nome antes de alterar.',
      );
    }
    if (!manterVersaoExistente) linhas[indice] = linha;
  }
  return linhas.join(quebra);
}

/// Declara as dependências usadas diretamente pelas ferramentas. O pub get
/// resolve App Check com firebase_core e mantém versões archive/xml explícitas.
/// Não altera Gradle nem assinaturas.
void main() {
  try {
    final ficheiro = File('pubspec.yaml');
    final original = ficheiro.readAsStringSync();
    final atualizado = prepararDependenciasProtecao(original);
    if (atualizado != original) {
      final copia = File('pubspec.yaml.antes_protecao_v1');
      if (!copia.existsSync()) copia.writeAsStringSync(original);
      ficheiro.writeAsStringSync(atualizado, flush: true);
    }
    stdout.writeln(
      'Dependências App Check, archive e xml preparadas. Executa flutter pub get.',
    );
  } catch (_) {
    stderr.writeln(
      'Não foi possível preparar a proteção. Executa na pasta do projeto completo e verifica pubspec.yaml.',
    );
    exitCode = 1;
  }
}
