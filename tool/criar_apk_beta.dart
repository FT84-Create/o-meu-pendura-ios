// © 2026 Fernando M. Trindade · TriniSat Solutions.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'apoio_apk_beta.dart';
import 'apoio_aab_beta.dart';
import 'localizar_jdk.dart';
import 'desenvolvimento_privado.dart';

Never falhar(String mensagem) => throw FormatException(mensagem);

Future<ProcessResult> capturar(
  String executavel,
  List<String> argumentos, {
  Map<String, String>? ambiente,
  bool binario = false,
}) async {
  final resultado = await Process.run(
    executavel,
    argumentos,
    environment: ambiente,
    stdoutEncoding: binario ? null : utf8,
  );
  if (resultado.exitCode != 0) {
    falhar(
      'Uma ferramenta Android terminou com erro (${resultado.exitCode}). '
      'Confirma a instalação do JDK e dos Android SDK Build-Tools. '
      'Nenhum ficheiro novo foi aprovado para distribuição.',
    );
  }
  return resultado;
}

Future<void> executarDart(
  String ficheiro, [
  List<String> argumentos = const [],
]) async {
  final processo = await Process.start(Platform.resolvedExecutable, [
    ficheiro,
    ...argumentos,
  ], mode: ProcessStartMode.inheritStdio);
  if (await processo.exitCode != 0) {
    falhar('O passo $ficheiro não terminou. Corrige o erro apresentado.');
  }
}

Future<void> flutter(List<String> argumentos) async {
  final processo = await Process.start(
    'flutter',
    argumentos,
    runInShell: Platform.isWindows,
    mode: ProcessStartMode.inheritStdio,
  );
  if (await processo.exitCode != 0) {
    falhar('O comando Flutter não terminou. Corrige o erro apresentado.');
  }
}

Directory localizarSdk() {
  final local = File('android/local.properties');
  final propriedades = local.existsSync()
      ? lerPropriedadesJava(local.readAsStringSync())
      : <String, String>{};
  final candidatos = <String?>[
    propriedades['sdk.dir'],
    Platform.environment['ANDROID_HOME'],
    Platform.environment['ANDROID_SDK_ROOT'],
    if (Platform.environment['LOCALAPPDATA'] case final pasta?)
      '$pasta/Android/Sdk',
  ];
  for (final pasta in candidatos) {
    if (pasta != null && Directory('$pasta/build-tools').existsSync()) {
      return Directory(pasta);
    }
  }
  falhar(
    'Não encontrei o Android SDK. Confirma sdk.dir em android/local.properties '
    'e os SDK Build-Tools no Android Studio.',
  );
}

Directory localizarBuildTools(Directory sdk) {
  final pastas = Directory('${sdk.path}/build-tools')
      .listSync()
      .whereType<Directory>()
      .where(
        (p) =>
            RegExp(r'^\d+\.\d+\.\d+$')
                .hasMatch(p.uri.pathSegments.where((s) => s.isNotEmpty).last),
      )
      .toList();
  List<int> numeros(Directory p) => p.uri.pathSegments
      .where((s) => s.isNotEmpty)
      .last
      .split('.')
      .map(int.parse)
      .toList();
  pastas.sort((a, b) {
    final x = numeros(a), y = numeros(b);
    for (var i = 0; i < 3; i++) {
      if (x[i] != y[i]) {
        return y[i].compareTo(x[i]);
      }
    }
    return 0;
  });
  final sufixo = Platform.isWindows ? '.exe' : '';
  for (final pasta in pastas) {
    if (File('${pasta.path}/lib/apksigner.jar').existsSync() &&
        File('${pasta.path}/aapt2$sufixo').existsSync() &&
        File('${pasta.path}/zipalign$sufixo').existsSync()) {
      return pasta;
    }
  }
  falhar(
    'Instala uma versão estável recente dos Android SDK Build-Tools no Android Studio.',
  );
}

class ChaveBeta {
  const ChaveBeta(this.ficheiro, this.alias, this.senha, this.senhaChave);
  final String ficheiro, alias, senha, senhaChave;
  Map<String, String> get ambiente => {
    'PENDURA_STORE_PASS': senha,
    'PENDURA_KEY_PASS': senhaChave,
  };
}

ChaveBeta lerChave(Map<String, dynamic> dados) {
  final campos = ['storeFile', 'keyAlias', 'storePassword', 'keyPassword'];
  if (campos.any((c) => dados[c] is! String || (dados[c] as String).isEmpty)) {
    falhar(
      'A configuração privada de assinatura está incompleta. Restaura a tua cópia de segurança.',
    );
  }
  final caminho = dados['storeFile'] as String;
  final alias = dados['keyAlias'] as String;
  if (alias.toLowerCase() == 'androiddebugkey' ||
      caminho.replaceAll(r'\', '/').toLowerCase().endsWith('/debug.keystore')) {
    falhar(
      'Foi encontrada uma chave de depuração. Usa uma chave de distribuição.',
    );
  }
  if (!File(caminho).existsSync()) {
    falhar(
      'A chave de assinatura indicada não existe. Restaura-a; não cries outra para a mesma BETA.',
    );
  }
  return ChaveBeta(
    caminho,
    alias,
    dados['storePassword'] as String,
    dados['keyPassword'] as String,
  );
}

Future<ChaveBeta> prepararChave(Directory privado, String keytool) async {
  final configurada = File('android/key.properties');
  if (configurada.existsSync()) {
    final dados = <String, dynamic>{
      ...lerPropriedadesJava(configurada.readAsStringSync()),
    };
    final caminho = dados['storeFile'];
    if (caminho is String &&
        !RegExp(r'^(?:[A-Za-z]:[\\/]|\\\\|/)').hasMatch(caminho)) {
      dados['storeFile'] = File('android/app/$caminho').absolute.path;
    }
    stdout.writeln('A reutilizar a chave existente de android/key.properties.');
    return lerChave(dados);
  }
  final registo = File('${privado.path}/assinatura.json');
  if (registo.existsSync()) {
    return lerChave(
      (jsonDecode(registo.readAsStringSync()) as Map).cast<String, dynamic>(),
    );
  }
  final chave = File('${privado.path}/pendura-release.jks');
  if (chave.existsSync() ||
      File('${privado.path}/ultima_publicacao.json').existsSync()) {
    falhar(
      'Já há uma assinatura ou publicação anterior. Restaura assinatura.json da cópia privada.',
    );
  }
  final aleatorio = Random.secure();
  final senha = base64Url.encode(
    List.generate(36, (_) => aleatorio.nextInt(256)),
  );
  final dados = <String, String>{
    'storeFile': chave.absolute.path,
    'keyAlias': 'pendura',
    'storePassword': senha,
    'keyPassword': senha,
  };
  // Guarda primeiro a senha aleatória: uma interrupção nunca perde a senha da chave.
  registo.writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(dados),
    flush: true,
  );
  await capturar(
    keytool,
    [
      '-genkeypair',
      '-keystore',
      chave.absolute.path,
      '-alias',
      'pendura',
      '-storetype',
      'JKS',
      '-keyalg',
      'RSA',
      '-keysize',
      '3072',
      '-validity',
      '10000',
      '-dname',
      'CN=TriniSat Solutions, OU=O Meu Pendura, C=PT',
      '-storepass:env',
      'PENDURA_STORE_PASS',
      '-keypass:env',
      'PENDURA_KEY_PASS',
      '-noprompt',
    ],
    ambiente: {'PENDURA_STORE_PASS': senha, 'PENDURA_KEY_PASS': senha},
  );
  stdout.writeln(
    'Chave de distribuição criada. Faz uma cópia privada da pasta TriniSat_Privado.',
  );
  return lerChave(dados);
}

Future<void> main(List<String> argumentos) async {
  Directory? temporario;
  var etapa = 'Verificar os ficheiros do projeto e as opções Firebase';
  try {
    final formato = lerFormatoDistribuicaoBeta(argumentos);
    final bundle = formato == FormatoDistribuicaoBeta.aab;
    final extensao = bundle ? 'aab' : 'apk';
    final rotulo = bundle ? 'AAB' : 'APK';
    final pubspec = File('pubspec.yaml');
    final manifesto = File('android/app/src/main/AndroidManifest.xml');
    final opcoes = File('lib/firebase_options.dart');
    if (!pubspec.existsSync() || !manifesto.existsSync()) {
      falhar(
        'Executa na pasta do projeto Flutter completo: G:\\Projetos\\o_meu_pendura.',
      );
    }
    if (!opcoes.existsSync() ||
        !RegExp(r'\bFirebaseOptions\s+android\s*=')
            .hasMatch(opcoes.readAsStringSync())) {
      falhar(
        'Faltam opções Firebase para Android. Executa:\n'
        'dart pub global run flutterfire_cli:flutterfire configure '
        '--project=o-meu-pendura --platforms=web,android',
      );
    }
    for (final nome in [
      'trinisat_solutions.png',
      'trinisat_simbolo_mono.png',
    ]) {
      if (!File('assets/inicio/$nome').existsSync()) {
        falhar('Falta o logótipo. Extrai o ZIP completo.');
      }
    }
    etapa = 'Localizar o JDK';
    final jdk = await localizarJdk(informar: stdout.writeln);
    stdout.writeln('JDK encontrado: $jdk');
    final sufixo = Platform.isWindows ? '.exe' : '';
    final keytool = '$jdk/bin/keytool$sufixo';
    final java = '$jdk/bin/java$sufixo';
    final perfil =
        Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
    if (perfil == null || perfil.isEmpty) {
      falhar('Não encontrei a pasta pessoal para guardar a assinatura.');
    }
    etapa = 'Abrir a pasta privada e ler a última publicação';
    final privado = Directory('$perfil/TriniSat_Privado/O_Meu_Pendura')
      ..createSync(recursive: true);
    File? bundletool;
    if (bundle) {
      etapa = 'Obter e verificar o bundletool oficial';
      stdout.writeln(
        'A preparar o bundletool oficial; a primeira transferência tem cerca de 33 MB.',
      );
      final fornecido = Platform.environment['PENDURA_BUNDLETOOL'];
      bundletool = await obterBundletool(
        privado,
        fornecido: fornecido == null || fornecido.isEmpty
            ? null
            : File(fornecido),
      );
    }
    final ultima = File('${privado.path}/ultima_publicacao.json');
    final anterior = ultima.existsSync()
        ? (jsonDecode(ultima.readAsStringSync()) as Map).cast<String, dynamic>()
        : <String, dynamic>{};
    final numero = proximaCompilacao(
      pubspec.readAsStringSync(),
      (anterior['compilacao'] as int?) ?? 0,
    );
    etapa = 'Preparar o manifesto Android';
    final novoManifesto = prepararManifestoBeta(manifesto.readAsStringSync());
    if (novoManifesto != manifesto.readAsStringSync()) {
      final copia = File('${manifesto.path}.antes_beta');
      if (!copia.existsSync()) {
        manifesto.copySync(copia.path);
      }
      manifesto.writeAsStringSync(novoManifesto, flush: true);
    }
    etapa = 'Preparar as dependências e atualizar a versão no pubspec.yaml';
    await executarDart('tool/preparar_protecao.dart');
    final origemPubspec = pubspec.readAsStringSync();
    final linhaVersao = RegExp(r'^version:[^\r\n]*', multiLine: true);
    if (!linhaVersao.hasMatch(origemPubspec)) {
      falhar('Falta o campo version no pubspec.yaml.');
    }
    pubspec.writeAsStringSync(
      origemPubspec.replaceFirst(
        linhaVersao,
        'version: $versaoPublica+$numero',
      ),
      flush: true,
    );
    etapa = 'Obter dependências e preparar os documentos e as contas';
    await flutter(['pub', 'get']);
    await executarDart('tool/preparar_documentos_legais.dart');
    await executarDart('tool/preparar_inicio.dart');
    await executarDart('tool/preparar_contas.dart', ['--web']);
    etapa = 'Analisar o projeto e executar os testes Flutter';
    await flutter(['analyze']);
    await flutter(['test']);
    etapa = 'Guardar a cópia privada do desenvolvimento';
    await prepararExclusoesPrivadas(Directory.current);
    final copiaPrivada = await guardarDesenvolvimentoPrivado(Directory.current);
    stdout.writeln('Desenvolvimento guardado em privado: ${copiaPrivada.path}');
    etapa = 'Ler ou preparar a configuração privada App Check';
    final configProtecao = File('${privado.path}/app_check.json');
    if (!configProtecao.existsSync()) {
      configProtecao.writeAsStringSync(
        const JsonEncoder.withIndent('  ').convert({
          'PENDURA_APP_CHECK': false,
          'PENDURA_RECAPTCHA_SITE_KEY': '',
        }),
        flush: true,
      );
    }
    final protecao = jsonDecode(configProtecao.readAsStringSync());
    if (protecao is! Map ||
        protecao['PENDURA_APP_CHECK'] is! bool ||
        protecao['PENDURA_RECAPTCHA_SITE_KEY'] is! String ||
        protecao.keys.any(
          (k) => k != 'PENDURA_APP_CHECK' && k != 'PENDURA_RECAPTCHA_SITE_KEY',
        )) {
      falhar(
        'O ficheiro privado app_check.json só pode conter as duas opções públicas previstas.',
      );
    }
    final appCheck = protecao['PENDURA_APP_CHECK'] as bool;
    final chaveRecaptcha = protecao['PENDURA_RECAPTCHA_SITE_KEY'] as String;
    if (chaveRecaptcha.isNotEmpty &&
        !RegExp(r'^[A-Za-z0-9_-]{20,200}$').hasMatch(chaveRecaptcha)) {
      falhar('A chave pública reCAPTCHA não tem o formato esperado.');
    }
    stdout.writeln(
      appCheck ? 'App Check solicitado para esta compilação.' : 'App Check preparado; ativação na consola ainda pendente. Segue LEIA-ME_BETA_TESTER_V1.md.',
    );

    final selo = DateTime.now().toUtc().toIso8601String().replaceAll(
      RegExp(r'[^0-9]'),
      '',
    );
    etapa = 'Preparar a pasta privada de símbolos';
    final simbolos = Directory(
      '${privado.path}/simbolos/$versaoPublica-$numero-$selo',
    )..createSync(recursive: true);
    stdout.writeln(
      'A compilar BETA TESTER V1 ($versaoPublica), compilação $numero.',
    );
    stdout.writeln(
      'BETA: conta obrigatória, 1 veículo, prazo confirmado online. Antes de partilhar, segue LEIA-ME_BETA_TESTER_V1.md.',
    );
    etapa = 'Compilar o $rotulo release';
    await flutter([
      'build',
      bundle ? 'appbundle' : 'apk',
      '--release',
      '--obfuscate',
      '--split-debug-info=${simbolos.absolute.path}',
      '--build-name=$versaoPublica',
      '--build-number=$numero',
      '--dart-define=PENDURA_APP_CHECK=$appCheck',
      if (chaveRecaptcha.isNotEmpty)
        '--dart-define=PENDURA_RECAPTCHA_SITE_KEY=$chaveRecaptcha',
    ]);
    final origem = bundle
        ? localizarAabGerado(Directory('build/app/outputs/bundle/release'))
        : File('build/app/outputs/flutter-apk/app-release.apk');
    if (!origem.existsSync()) {
      falhar('O Flutter não criou o $rotulo esperado.');
    }
    etapa = 'Localizar as ferramentas Android e reutilizar a assinatura';
    final chave = await prepararChave(privado, keytool);
    final certificado = await capturar(
      keytool,
      [
        '-exportcert',
        '-keystore',
        chave.ficheiro,
        '-alias',
        chave.alias,
        '-storepass:env',
        'PENDURA_STORE_PASS',
      ],
      ambiente: chave.ambiente,
      binario: true,
    );
    final impressao = sha256
        .convert(certificado.stdout as List<int>)
        .toString();
    if (anterior['certificadoSha256'] != null &&
        anterior['certificadoSha256'] != impressao) {
      falhar(
        'A chave não corresponde à publicação anterior. Restaura a assinatura original.',
      );
    }
    etapa = 'Criar a pasta temporária de assinatura';
    final pastaTemporaria = Directory('build/pendura_beta')
      ..createSync(recursive: true);
    temporario = pastaTemporaria.createTempSync('assinatura_');
    final assinado = '${temporario.path}/assinado.$extensao';
    late final String identificador;
    if (bundle) {
      etapa = 'Preparar e assinar o AAB com a chave existente';
      final semAssinatura = File('${temporario.path}/sem-assinatura.aab');
      semAssinatura.writeAsBytesSync(
        prepararAabParaAssinar(origem.readAsBytesSync()),
        flush: true,
      );
      final executavelJarsigner = '$jdk/bin/jarsigner$sufixo';
      final temExecutavel = File(executavelJarsigner).existsSync();
      final prefixo = <String>[
        if (!temExecutavel) ...[
          '-m',
          'jdk.jartool/sun.security.tools.jarsigner.Main',
        ],
      ];
      final assinador = temExecutavel ? executavelJarsigner : java;
      await capturar(assinador, [
        ...prefixo,
        '-keystore',
        chave.ficheiro,
        '-storepass:env',
        'PENDURA_STORE_PASS',
        '-keypass:env',
        'PENDURA_KEY_PASS',
        '-digestalg',
        'SHA-256',
        '-signedjar',
        assinado,
        semAssinatura.path,
        chave.alias,
      ], ambiente: chave.ambiente);
      etapa = 'Verificar a assinatura, os módulos e o manifesto do AAB';
      // -strict recusa ficheiros sem assinatura ou assinados por outro alias.
      // A chave local é a âncora de confiança do certificado autoassinado Android.
      await capturar(assinador, [
        ...prefixo,
        '-verify',
        '-strict',
        '-keystore',
        chave.ficheiro,
        '-storepass:env',
        'PENDURA_STORE_PASS',
        assinado,
        chave.alias,
      ], ambiente: chave.ambiente);
      await capturar(java, [
        '-jar',
        bundletool!.path,
        'validate',
        '--bundle=$assinado',
      ]);
      final manifestoBundle = await capturar(java, [
        '-jar',
        bundletool.path,
        'dump',
        'manifest',
        '--bundle=$assinado',
        '--module=base',
      ]);
      identificador = validarManifestoAab(
        manifestoBundle.stdout as String,
        numero,
      );
    } else {
      final ferramentas = localizarBuildTools(localizarSdk());
      final aapt = '${ferramentas.path}/aapt2$sufixo';
      final apkSigner = '${ferramentas.path}/lib/apksigner.jar';
      final zipalign = '${ferramentas.path}/zipalign$sufixo';
      etapa = 'Alinhar e assinar o APK';
      final alinhado = '${temporario.path}/alinhado.apk';
      await capturar(zipalign, ['-P', '16', '-f', '4', origem.path, alinhado]);
      await capturar(java, [
        '-jar',
        apkSigner,
        'sign',
        '--ks',
        chave.ficheiro,
        '--ks-key-alias',
        chave.alias,
        '--ks-pass',
        'env:PENDURA_STORE_PASS',
        '--key-pass',
        'env:PENDURA_KEY_PASS',
        '--v4-signing-enabled',
        'false',
        '--out',
        assinado,
        alinhado,
      ], ambiente: chave.ambiente);
      etapa = 'Verificar a assinatura e o manifesto do APK';
      final verificacao = await capturar(java, [
        '-jar',
        apkSigner,
        'verify',
        '--verbose',
        '--print-certs',
        assinado,
      ]);
      validarCertificadoApk(verificacao.stdout as String, impressao);
      await capturar(zipalign, ['-c', '-P', '16', '4', assinado]);
      final badging = await capturar(aapt, ['dump', 'badging', assinado]);
      identificador = validarManifestoCompilado(
        badging.stdout as String,
        numero,
      );
    }
    if (anterior['applicationId'] != null &&
        anterior['applicationId'] != identificador) {
      falhar(
        'O identificador Android mudou desde a publicação anterior. Confirma o projeto antes de distribuir.',
      );
    }
    etapa = 'Guardar o $rotulo aprovado e os metadados da distribuição';
    final digest = (await sha256.bind(File(assinado).openRead()).first)
        .toString();
    final nome = 'o_meu_pendura_BETA_TESTER_V1_$numero.$extensao';
    final destino = File('dist/$nome');
    destino.parent.createSync(recursive: true);
    if (destino.existsSync()) {
      falhar(
        'Já existe um $rotulo com esse nome em dist. Mantive o ficheiro anterior.',
      );
    }
    File(assinado).copySync(destino.path);
    File('${destino.path}.sha256')
        .writeAsStringSync('$digest  $nome\n', flush: true);
    final ficha = <String, dynamic>{
      'nome': nome,
      'formato': extensao,
      'versao': versaoPublica,
      'edicao': 'BETA TESTER V1',
      'appCheckSolicitado': appCheck,
      'compilacao': numero,
      'applicationId': identificador,
      'sha256': digest,
      'certificadoSha256': impressao,
      'criadoUtc': DateTime.now().toUtc().toIso8601String(),
      'beta': {
        'contaObrigatoria': true,
        'limiteVeiculos': 1,
        'fechoPrevistoExclusivoUtc': '2027-02-01T00:00:00Z',
        'validadeEfetiva': 'beta_config/publica no Firestore',
        'aposFecho': 'consulta, exportação e gestão/eliminação de conta',
      },
    };
    File('${destino.path}.json').writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(ficha),
      flush: true,
    );
    ultima.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(ficha),
      flush: true,
    );
    stdout.writeln('\n$rotulo ASSINADO E VERIFICADO: ${destino.absolute.path}');
    stdout.writeln(
      bundle
          ? 'Envia o AAB de dist para o teste interno na Play Console. O AAB não se instala diretamente. Guarda TriniSat_Privado em cópia privada.'
          : 'Partilha o APK da pasta dist. Guarda a pasta TriniSat_Privado em cópia privada.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    stderr.writeln('Etapa: $etapa');
    exitCode = 1;
  } on ProcessException {
    stderr.writeln(
      'Não foi possível iniciar uma ferramenta. Confirma flutter, o JDK e os SDK Build-Tools.',
    );
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln(
      'Não foi possível ler ou gravar um ficheiro. Confirma as permissões e o espaço disponível.',
    );
    stderr.writeln('Etapa: $etapa');
    final caminho = erro.path;
    if (caminho != null && caminho.isNotEmpty) {
      stderr.writeln('Ficheiro ou pasta: $caminho');
    }
    stderr.writeln('Motivo: ${erro.message}');
    final sistema = erro.osError;
    if (sistema != null) {
      stderr.writeln(
        'Erro do sistema: ${sistema.errorCode} — ${sistema.message}',
      );
    }
    exitCode = 1;
  } finally {
    if (temporario != null && temporario.existsSync()) {
      try {
        temporario.deleteSync(recursive: true);
      } on FileSystemException {
        stderr.writeln(
          'Aviso: a pasta temporária ${temporario.path} ficou por limpar. '
          'O resultado da geração e o erro anterior, se existir, mantêm-se.',
        );
      }
    }
  }
}
