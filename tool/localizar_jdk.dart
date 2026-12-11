import 'dart:convert';
import 'dart:io';

typedef ConsultaFlutter = Future<ProcessResult> Function(
  List<String> argumentos,
);

String normalizarPastaJdk(String caminho) {
  var pasta = caminho.trim();
  if (pasta.length >= 2 &&
      ((pasta.startsWith('"') && pasta.endsWith('"')) ||
          (pasta.startsWith("'") && pasta.endsWith("'")))) {
    pasta = pasta.substring(1, pasta.length - 1).trim();
  }
  pasta = pasta.replaceFirst(RegExp(r'[\\/]+$'), '');
  return pasta.replaceFirst(
    RegExp(
      r'[\\/]bin(?:[\\/](?:java|keytool)(?:\.exe)?)?$',
      caseSensitive: false,
    ),
    '',
  );
}

Iterable<String> pastasJdkDoFlutter(String saida) sync* {
  final texto = saida.replaceAll(RegExp(r'\x1B\[[0-9;]*[A-Za-z]'), '');
  final inicio = texto.indexOf('{');
  final fim = texto.lastIndexOf('}');
  if (inicio >= 0 && fim > inicio) {
    try {
      final dados = jsonDecode(texto.substring(inicio, fim + 1));
      if (dados is Map) {
        final jdk = dados['jdk-dir'];
        if (jdk is String && jdk.isNotEmpty) {
          yield jdk;
        }
        final studio = dados['android-studio-dir'];
        if (studio is String && studio.isNotEmpty) {
          yield '$studio/jbr';
          yield '$studio/jre';
          yield '$studio/Contents/jbr/Contents/Home';
        }
      }
    } on FormatException {
      // Versões antigas ou texto de arranque: tenta os formatos abaixo.
    }
  }
  for (final m in RegExp(
    r'^\s*jdk-dir:\s*(.+)$',
    multiLine: true,
  ).allMatches(texto)) {
    final valor = m.group(1)!.trim();
    if (valor.toLowerCase() != '(not set)' && valor.toLowerCase() != 'null') {
      yield valor;
    }
  }
  for (final m in RegExp(
    r'^\s*android-studio-dir:\s*(.+)$',
    multiLine: true,
  ).allMatches(texto)) {
    final studio = normalizarPastaJdk(m.group(1)!);
    yield '$studio/jbr';
    yield '$studio/jre';
  }
  for (final m in RegExp(
    r'Java binary at:\s*([^\r\n]+)',
    caseSensitive: false,
  ).allMatches(texto)) {
    yield m.group(1)!;
  }
}

/// Consulta o próprio Flutter, incluindo instalações Java fora do caminho habitual.
/// Os argumentos opcionais permitem testar a deteção sem executar Flutter ou Java.
Future<String> localizarJdk({
  Map<String, String>? ambiente,
  bool? windows,
  ConsultaFlutter? consultarFlutter,
  bool Function(String pasta)? verificarPasta,
  void Function(String mensagem)? informar,
}) async {
  final variaveis = ambiente ?? Platform.environment;
  final emWindows = windows ?? Platform.isWindows;
  final sufixo = emWindows ? '.exe' : '';
  final verificar =
      verificarPasta ??
      (String pasta) =>
          File('$pasta/bin/java$sufixo').existsSync() &&
          File('$pasta/bin/keytool$sufixo').existsSync();
  final consultar =
      consultarFlutter ??
      (List<String> argumentos) => Process.run(
        'flutter',
        argumentos,
        runInShell: emWindows,
        environment: ambiente,
      );
  String? escolher(Iterable<String> candidatos) {
    for (final caminho in candidatos) {
      final pasta = normalizarPastaJdk(caminho);
      if (pasta.isNotEmpty && verificar(pasta)) {
        return pasta;
      }
    }
    return null;
  }

  Future<String?> perguntar(List<String> argumentos) async {
    try {
      final resposta = await consultar(argumentos);
      // doctor pode indicar um Java válido e terminar com erro de outra verificação.
      return escolher(
        pastasJdkDoFlutter('${resposta.stdout}\n${resposta.stderr}'),
      );
    } on ProcessException {
      return null;
    }
  }

  informar?.call('A consultar o JDK indicado pelo Flutter…');
  final configurado = await perguntar(['config', '--machine']);
  if (configurado != null) {
    return configurado;
  }
  final lista = await perguntar(['config', '--list']);
  if (lista != null) {
    return lista;
  }
  final habitual = escolher([
    ?variaveis['JAVA_HOME'],
    for (final chave in ['ProgramFiles', 'ProgramW6432'])
      if (variaveis[chave] case final pasta?) ...[
        '$pasta/Android/Android Studio/jbr',
        '$pasta/Android/Android Studio/jre',
      ],
    if (variaveis['LOCALAPPDATA'] case final pasta?)
      '$pasta/Programs/Android Studio/jbr',
    ...((variaveis['PATH'] ?? variaveis['Path'] ?? '').split(
      emWindows ? ';' : ':',
    )),
  ]);
  if (habitual != null) {
    return habitual;
  }
  informar?.call('A consultar flutter doctor -v para localizar o Java…');
  final diagnosticado = await perguntar(['doctor', '-v']);
  if (diagnosticado != null) {
    return diagnosticado;
  }
  throw const FormatException(
    'Não encontrei um JDK completo com java e keytool. '
    'Executa flutter doctor -v e envia apenas a linha "Java binary at". '
    'Também podes definir JAVA_HOME para a pasta que contém bin/java e bin/keytool.',
  );
}
