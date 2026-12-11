// © 2026 Fernando M. Trindade · TriniSat Solutions.
import 'dart:async';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:xml/xml.dart';

import 'apoio_apk_beta.dart' show versaoPublica;

const versaoBundletool = '1.18.3';
const sha256Bundletool =
    'a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29';
const _tamanhoBundletool = 32520401;
const urlBundletool =
    'https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar';

/// Nunca executa um JAR transferido ou fornecido sem confirmar o hash fixado.
Future<void> validarBundletool(File ficheiro) async {
  if (!ficheiro.existsSync() ||
      await ficheiro.length() != _tamanhoBundletool ||
      (await sha256.bind(ficheiro.openRead()).first).toString() !=
          sha256Bundletool) {
    throw const FormatException(
      'O bundletool não corresponde à versão oficial verificada 1.18.3. '
      'Volta a obter o ficheiro indicado no guia.',
    );
  }
}

Future<File> obterBundletool(Directory privado, {File? fornecido}) async {
  final destino =
      fornecido ??
      File('${privado.path}/ferramentas/bundletool-all-$versaoBundletool.jar');
  if (fornecido != null || destino.existsSync()) {
    await validarBundletool(destino);
    return destino;
  }
  destino.parent.createSync(recursive: true);
  final temporario = destino.parent.createTempSync('transferencia_');
  final parcial = File('${temporario.path}/bundletool.jar');
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final pedido = await cliente
        .getUrl(Uri.parse(urlBundletool))
        .timeout(const Duration(seconds: 30));
    final resposta = await pedido.close().timeout(const Duration(seconds: 45));
    if (resposta.statusCode != HttpStatus.ok ||
        resposta.redirects.any((r) => r.location.scheme != 'https')) {
      throw const HttpException('Transferência oficial indisponível.');
    }
    final saida = parcial.openWrite();
    try {
      var tamanho = 0;
      await for (final bloco in resposta.timeout(const Duration(seconds: 30))) {
        tamanho += bloco.length;
        if (tamanho > _tamanhoBundletool) {
          throw const HttpException('Transferência com tamanho inesperado.');
        }
        saida.add(bloco);
      }
      await saida.flush();
    } finally {
      await saida.close();
    }
    await validarBundletool(parcial);
    // O nome aleatório mantém transferências incompletas fora do caminho usado.
    parcial.renameSync(destino.path);
    return destino;
  } on SocketException {
    throw const FormatException(_ajudaTransferencia);
  } on HandshakeException {
    throw const FormatException(_ajudaTransferencia);
  } on HttpException {
    throw const FormatException(_ajudaTransferencia);
  } on TimeoutException {
    throw const FormatException(_ajudaTransferencia);
  } finally {
    cliente.close(force: true);
    try {
      temporario.deleteSync(recursive: true);
    } on FileSystemException {
      // Não substitui o erro original por uma falha de limpeza do download.
    }
  }
}

const _ajudaTransferencia =
    'Não foi possível obter o bundletool oficial. No browser, transfere '
    '$urlBundletool e define PENDURA_BUNDLETOOL para o caminho do JAR. '
    'O script confirmará o SHA-256 antes de o executar. Consulta o guia.';

bool assinaturaJar(String nome) => RegExp(
  r'^META-INF/(?:[^/]+\.(?:SF|RSA|DSA|EC)|SIG-[^/]+)$',
  caseSensitive: false,
).hasMatch(nome);

/// Retira apenas as assinaturas JAR anteriores, incluindo a assinatura debug
/// que alguns projetos Flutter usam por omissão. Preserva os módulos e recursos.
List<int> prepararAabParaAssinar(List<int> bytes) {
  final original = ZipDecoder().decodeBytes(bytes, verify: true);
  final nomes = <String>{};
  for (final ficheiro in original) {
    final nome = ficheiro.name;
    if (!nomes.add(nome) ||
        nome.startsWith('/') ||
        nome.contains(r'\') ||
        nome.split('/').contains('..')) {
      throw const FormatException('O AAB contém caminhos ambíguos.');
    }
  }
  for (final nome in ['BundleConfig.pb', 'base/manifest/AndroidManifest.xml']) {
    final ficheiro = original.findFile(nome);
    if (ficheiro == null || !ficheiro.isFile || ficheiro.size == 0) {
      throw const FormatException('O Flutter não produziu um AAB completo.');
    }
  }
  final limpo = Archive();
  for (final ficheiro in original) {
    if (!assinaturaJar(ficheiro.name)) limpo.addFile(ficheiro);
  }
  return ZipEncoder().encode(limpo);
}

/// XML do manifesto binário convertido pelo bundletool; respeita namespaces,
/// mesmo que a ferramenta altere o prefixo habitual android.
String validarManifestoAab(String texto, int compilacao) {
  final documento = XmlDocument.parse(texto);
  final manifesto = documento.rootElement;
  const android = 'http://schemas.android.com/apk/res/android';
  final identificador = manifesto.getAttribute('package');
  if (manifesto.name.local != 'manifest' ||
      identificador == null ||
      !RegExp(r'^[A-Za-z][A-Za-z0-9_]*(?:\.[A-Za-z][A-Za-z0-9_]*)+$')
          .hasMatch(identificador) ||
      manifesto.getAttribute('versionCode', namespace: android) !=
          '$compilacao' ||
      manifesto.getAttribute('versionName', namespace: android) !=
          versaoPublica) {
    throw const FormatException(
      'A identidade ou versão do AAB não corresponde à compilação pedida.',
    );
  }
  final aplicacoes = manifesto.findElements('application').toList();
  final depuracao = aplicacoes.length == 1
      ? aplicacoes.single.getAttribute('debuggable', namespace: android)
      : 'invalida';
  if (depuracao != null && depuracao != 'false') {
    throw const FormatException(
      'O AAB permite depuração ou tem um manifesto inesperado.',
    );
  }
  if (!manifesto
      .findElements('uses-permission')
      .any(
        (p) =>
            p.getAttribute('name', namespace: android) ==
            'android.permission.INTERNET',
      )) {
    throw const FormatException('O AAB final não tem a permissão de Internet.');
  }
  return identificador;
}

File localizarAabGerado(Directory pasta) {
  final encontrados = [
    for (final nome in ['app-release.aab', 'app.aab'])
      if (File('${pasta.path}/$nome').existsSync()) File('${pasta.path}/$nome'),
  ];
  if (encontrados.length != 1) {
    throw const FormatException(
      'Não encontrei um único AAB release. Limpa os ficheiros app-release.aab '
      'e app.aab em build/app/outputs/bundle/release e volta a executar.',
    );
  }
  return encontrados.single;
}
