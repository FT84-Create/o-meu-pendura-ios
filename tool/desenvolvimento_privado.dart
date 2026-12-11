import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';

const _pastasFonte = {
  'lib',
  'test',
  'tool',
  'assets',
  'android',
  'ios',
  'web',
  'windows',
  'linux',
  'macos',
  'packages',
  'integration_test',
};
const _pastasExcluir = {
  '.git',
  '.dart_tool',
  'build',
  'dist',
  'node_modules',
  '.gradle',
  '.idea',
  '.vscode',
  'TriniSat_Privado',
  'Pods',
  '.symlinks',
};

bool incluirNoArquivoPrivado(String relativo) {
  final caminho = relativo.replaceAll(r'\', '/');
  final partes = caminho.split('/');
  if (partes.any(_pastasExcluir.contains)) return false;
  final nome = partes.last.toLowerCase();
  if (nome.startsWith('key.properties') ||
      nome.startsWith('.env') ||
      nome.contains('.jks') ||
      nome.contains('.keystore') ||
      nome.endsWith('.p12') ||
      nome.endsWith('.pfx') ||
      nome.endsWith('.pem') ||
      nome.endsWith('.apk') ||
      nome.endsWith('.aab') ||
      nome.endsWith('.ipa') ||
      nome.endsWith('.log') ||
      nome.contains('service-account') ||
      nome.contains('service_account') ||
      nome.contains('firebase-adminsdk')) {
    return false;
  }
  if (partes.length > 1) return _pastasFonte.contains(partes.first);
  return nome == 'pubspec.yaml' ||
      nome == 'pubspec.lock' ||
      nome == 'analysis_options.yaml' ||
      nome == '.metadata' ||
      nome == '.firebaserc' ||
      nome == 'firestore.indexes.json' ||
      nome == 'build.yaml' ||
      nome == 'l10n.yaml' ||
      nome == 'flutter_launcher_icons.yaml' ||
      nome == 'flutter_native_splash.yaml' ||
      nome == '.gitignore' ||
      nome.endsWith('.md') ||
      (nome.startsWith('firebase.') && nome.endsWith('.json')) ||
      nome == 'firebase.json' ||
      nome.endsWith('.rules');
}

bool jsonContemCredencialPrivada(String conteudo) {
  try {
    final valor = jsonDecode(conteudo);
    bool contem(Object? dado) {
      if (dado is Map) {
        return dado['type'] == 'service_account' ||
            dado.containsKey('private_key') ||
            dado.containsKey('refresh_token') ||
            dado.containsKey('client_secret') ||
            dado.values.any(contem);
      }
      return dado is List && dado.any(contem);
    }

    return contem(valor);
  } catch (_) {
    /* Ficheiros de dados não são interpretados como comandos. */
  }
  return false;
}

typedef ExecutarProtecaoPrivada = Future<ProcessResult> Function(
  String executavel,
  List<String> argumentos, {
  Map<String, String>? ambiente,
});

Future<void> protegerPastaPrivada(
  Directory pasta, {
  bool? windows,
  ExecutarProtecaoPrivada? executarComando,
}) async {
  final ExecutarProtecaoPrivada chamar =
      executarComando ??
      (executavel, argumentos, {ambiente}) =>
          Process.run(executavel, argumentos, environment: ambiente);
  if (windows ?? Platform.isWindows) {
    // O caminho é transmitido por ambiente, sem interpolação em PowerShell.
    const script = r'''
$ErrorActionPreference = 'Stop'
$pastaPendura = $env:PENDURA_PASTA_PRIVADA
$sidPendura = [System.Security.Principal.WindowsIdentity]::GetCurrent().User.Value
$permitidosPendura = @($sidPendura, 'S-1-5-18', 'S-1-5-32-544')
function Invoke-PenduraIcacls {
  param([string[]]$ArgumentosPendura)
  & icacls.exe @ArgumentosPendura
  if ($LASTEXITCODE -ne 0) {
    throw "icacls.exe terminou com codigo $LASTEXITCODE."
  }
}
# Garante primeiro o acesso explicito do utilizador antes de retirar a heranca.
$argumentosPendura = @($pastaPendura, '/grant:r')
foreach ($identidadePendura in $permitidosPendura) {
  $argumentosPendura += ('*' + $identidadePendura + ':(OI)(CI)F')
}
Invoke-PenduraIcacls -ArgumentosPendura $argumentosPendura
Invoke-PenduraIcacls -ArgumentosPendura @($pastaPendura, '/inheritancelevel:r')

# Consulta apenas regras de acesso; nao consulta nem altera a auditoria.
$regrasPendura = (Get-Acl -LiteralPath $pastaPendura).GetAccessRules(
  $true, $true, [System.Security.Principal.SecurityIdentifier])
$extrasPendura = @($regrasPendura |
  Where-Object { $permitidosPendura -notcontains $_.IdentityReference.Value } |
  ForEach-Object { $_.IdentityReference.Value } | Select-Object -Unique)
foreach ($identidadePendura in $extrasPendura) {
  Invoke-PenduraIcacls -ArgumentosPendura @(
    $pastaPendura, '/remove', ('*' + $identidadePendura))
}

$aclPendura = Get-Acl -LiteralPath $pastaPendura
if (-not $aclPendura.AreAccessRulesProtected) {
  throw 'A pasta continua a herdar permissoes.'
}
$regrasPendura = $aclPendura.GetAccessRules(
  $true, $true, [System.Security.Principal.SecurityIdentifier])
$totalPendura = [System.Security.AccessControl.FileSystemRights]::FullControl
$herancaPendura = [System.Security.AccessControl.InheritanceFlags]'ContainerInherit,ObjectInherit'
$propagacaoPendura = [System.Security.AccessControl.PropagationFlags]::None
$permitirPendura = [System.Security.AccessControl.AccessControlType]::Allow
foreach ($regraPendura in $regrasPendura) {
  if ($regraPendura.IsInherited -or
      $permitidosPendura -notcontains $regraPendura.IdentityReference.Value -or
      $regraPendura.AccessControlType -ne $permitirPendura) {
    throw 'Nao foi possivel confirmar o acesso restrito a pasta.'
  }
}
foreach ($identidadePendura in $permitidosPendura) {
  $completasPendura = @($regrasPendura | Where-Object {
    $_.IdentityReference.Value -eq $identidadePendura -and
    ($_.FileSystemRights -band $totalPendura) -eq $totalPendura -and
    ($_.InheritanceFlags -band $herancaPendura) -eq $herancaPendura -and
    $_.PropagationFlags -eq $propagacaoPendura
  })
  if ($completasPendura.Count -eq 0) {
    throw 'Faltam permissoes privadas de acesso ou heranca.'
  }
}
''';
    final r = await chamar(
      'powershell.exe',
      ['-NoProfile', '-NonInteractive', '-Command', script],
      ambiente: {'PENDURA_PASTA_PRIVADA': pasta.absolute.path},
    );
    if (r.exitCode != 0) {
      final detalhe = r.stderr.toString().trim();
      throw FileSystemException(
        'Não foi possível restringir o acesso à pasta de desenvolvimento '
        '(powershell.exe, código ${r.exitCode}).'
        '${detalhe.isEmpty ? '' : '\n$detalhe'}',
        pasta.absolute.path,
      );
    }
  } else {
    final r = await chamar('chmod', ['700', pasta.absolute.path]);
    if (r.exitCode != 0) {
      final detalhe = r.stderr.toString().trim();
      throw FileSystemException(
        'Não foi possível proteger a pasta de desenvolvimento '
        '(chmod, código ${r.exitCode}).'
        '${detalhe.isEmpty ? '' : '\n$detalhe'}',
        pasta.absolute.path,
      );
    }
  }
}

/// Guarda apenas fontes e recursos do projeto. Chaves e credenciais mantêm-se
/// no local privado original e devem ter a sua própria cópia segura.
Future<File> guardarDesenvolvimentoPrivado(
  Directory projeto, {
  Directory? raizPrivada,
  DateTime? agora,
}) async {
  final origem = Directory(await projeto.resolveSymbolicLinks());
  final perfil =
      Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
  if (raizPrivada == null && (perfil == null || perfil.isEmpty)) {
    throw const FileSystemException('Não encontrei a pasta pessoal.');
  }
  final destino =
      raizPrivada ??
      Directory('$perfil/TriniSat_Privado/O_Meu_Pendura/desenvolvimento');
  // Nunca criar uma cópia privada dentro do projeto que poderá ser publicado.
  await destino.create(recursive: true);
  final real = await destino.resolveSymbolicLinks();
  final prefixo = origem.path.endsWith(Platform.pathSeparator)
      ? origem.path
      : '${origem.path}${Platform.pathSeparator}';
  final origemComparar = Platform.isWindows ? prefixo.toLowerCase() : prefixo;
  final destinoComparar = Platform.isWindows ? real.toLowerCase() : real;
  final origemBaseComparar = Platform.isWindows
      ? origem.path.toLowerCase()
      : origem.path;
  if (destinoComparar == origemBaseComparar ||
      destinoComparar.startsWith(origemComparar)) {
    throw const FileSystemException(
      'A cópia privada deve ficar fora da pasta do projeto.',
    );
  }
  await protegerPastaPrivada(destino);
  final arquivo = Archive();
  final registos = <Map<String, Object>>[];
  var excluidos = 0;
  Future<void> visitar(Directory pasta) async {
    final entradas = await pasta.list(followLinks: false).toList();
    entradas.sort((a, b) => a.path.compareTo(b.path));
    for (final entrada in entradas) {
      final relativo = entrada.path
          .substring(prefixo.length)
          .replaceAll(r'\', '/');
      if (entrada is Link) {
        excluidos++;
        continue;
      }
      if (entrada is Directory) {
        final partes = relativo.split('/');
        if (_pastasExcluir.contains(partes.last) ||
            (partes.length == 1 && !_pastasFonte.contains(partes.first))) {
          continue;
        }
        await visitar(entrada);
      } else if (entrada is File && incluirNoArquivoPrivado(relativo)) {
        final bytes = await entrada.readAsBytes();
        if (relativo.endsWith('.json') &&
            jsonContemCredencialPrivada(
              utf8.decode(bytes, allowMalformed: true),
            )) {
          excluidos++;
          continue;
        }
        arquivo.addFile(ArchiveFile(relativo, bytes.length, bytes));
        registos.add({
          'ficheiro': relativo,
          'bytes': bytes.length,
          'sha256': sha256.convert(bytes).toString(),
        });
      } else {
        excluidos++;
      }
    }
  }

  await visitar(origem);
  if (registos.isEmpty) {
    throw const FileSystemException('Não encontrei fontes para guardar.');
  }
  final instante = (agora ?? DateTime.now()).toUtc();
  final selo = instante.toIso8601String().replaceAll(RegExp(r'[^0-9]'), '');
  final manifesto = {
    'edicao': 'BETA_TESTER_V1',
    'criadoUtc': instante.toIso8601String(),
    'ficheiros': registos,
    'excluidos': excluidos,
    'nota': 'Arquivo de desenvolvimento privado. Não contém chaves de assinatura. Não partilhar com testadores.',
  };
  final bytesManifesto = utf8.encode(
    const JsonEncoder.withIndent('  ').convert(manifesto),
  );
  arquivo.addFile(
    ArchiveFile(
      'MANIFESTO_DESENVOLVIMENTO_PRIVADO.json',
      bytesManifesto.length,
      bytesManifesto,
    ),
  );
  final ficheiro = File('$real/O_Meu_Pendura_BETA_TESTER_V1_FONTES_$selo.zip');
  if (await ficheiro.exists()) {
    throw const FileSystemException('Já existe um arquivo com esta data.');
  }
  await ficheiro.writeAsBytes(ZipEncoder().encode(arquivo), flush: true);
  final digest = sha256.convert(await ficheiro.readAsBytes()).toString();
  await File('${ficheiro.path}.sha256').writeAsString('$digest\n', flush: true);
  return ficheiro;
}

Future<void> prepararExclusoesPrivadas(Directory projeto) async {
  final ficheiro = File('${projeto.path}/.gitignore');
  final anterior = await ficheiro.exists() ? await ficheiro.readAsString() : '';
  const marcador = '# O Meu Pendura: ficheiros privados';
  if (anterior.contains(marcador)) return;
  await ficheiro.writeAsString(
    '$anterior\n$marcador\n'
    'TriniSat_Privado/\ndist/\n*.jks\n*.keystore\n*.p12\n*.pfx\n'
    '**/*service-account*.json\n**/*service_account*.json\n'
    '**/*firebase-adminsdk*.json\n.env\n.env.*\nandroid/key.properties\n',
    flush: true,
  );
}
