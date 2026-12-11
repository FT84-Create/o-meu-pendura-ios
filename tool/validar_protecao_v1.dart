import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:o_meu_pendura/documentos_legais.dart';
import 'package:o_meu_pendura/preferencias_privacidade.dart';
import 'package:o_meu_pendura/protocolo_apoio.dart';

import 'apoio_apk_beta.dart';
import 'desenvolvimento_privado.dart';
import 'manutencao_privada.dart';
import 'preparar_protecao.dart'
    show prepararDependenciaAppCheck, prepararDependenciasProtecao;

void _ok(bool condicao, String mensagem) {
  if (!condicao) throw StateError(mensagem);
}

Future<void> _recusa(Future<void> Function() acao) async {
  var recusou = false;
  try {
    await acao();
  } catch (_) {
    recusou = true;
  }
  _ok(recusou, 'A operação deveria ter sido recusada.');
}

const _base = 'projects/demo-pendura/databases/(default)/documents';
Map<String, dynamic> _quota({
  int total = 1,
  int minutosUltimo = 2,
  int minutosInicio = 10,
  bool ausente = false,
}) {
  final agora = DateTime.utc(2027, 1, 1, 12);
  return {
    'readTime': agora.toIso8601String(),
    if (ausente)
      'missing': '$_base/apoio_limites/ana'
    else
      'found': {
        'name': '$_base/apoio_limites/ana',
        'updateTime': agora.toIso8601String(),
        'fields': {
          'total': {'integerValue': '$total'},
          'inicioPeriodo': {
            'timestampValue': agora
                .subtract(Duration(minutes: minutosInicio))
                .toIso8601String(),
          },
          'ultimoEnvio': {
            'timestampValue': agora
                .subtract(Duration(minutes: minutosUltimo))
                .toIso8601String(),
          },
        },
      },
  };
}

List<Map<String, Object>> _escritas(Map<String, dynamic> quota) =>
    escritasApoioProtegido(
      base: _base,
      id: '12345678901234567890',
      utilizadorId: 'ana',
      campos: const {'mensagem': 'Mensagem de teste.'},
      quota: quota,
    );

Map<String, Future<void> Function()> casosProtecaoV1() => {
  'Windows transmite o caminho privado separado do comando e evita auditoria': () async {
    final pasta = Directory('pasta privada com espaços & sinais');
    var chamadas = 0;
    await protegerPastaPrivada(
      pasta,
      windows: true,
      executarComando: (executavel, argumentos, {ambiente}) async {
        chamadas++;
        _ok(executavel == 'powershell.exe', 'Ferramenta inesperada.');
        _ok(
          ambiente?['PENDURA_PASTA_PRIVADA'] == pasta.absolute.path,
          'O caminho privado deve seguir como dado.',
        );
        final script = argumentos.last;
        _ok(
          !script.contains(pasta.absolute.path),
          'O caminho foi interpolado em código executável.',
        );
        _ok(
          script.contains('icacls.exe') &&
              !script.contains('Set-Acl') &&
              !script.contains('-Audit') &&
              script.contains('AreAccessRulesProtected'),
          'A proteção deve alterar e confirmar apenas as permissões de acesso.',
        );
        return ProcessResult(1, 0, '', '');
      },
    );
    _ok(chamadas == 1, 'Operação de proteção inesperada.');
  },
  'Falha de proteção Windows mantém o bloqueio e o diagnóstico da pasta':
      () async {
        final pasta = Directory('pasta privada');
        var chamadas = 0, recusou = false;
        try {
          await protegerPastaPrivada(
            pasta,
            windows: true,
            executarComando: (executavel, argumentos, {ambiente}) async {
              chamadas++;
              return ProcessResult(1, 1, '', 'icacls: acesso recusado');
            },
          );
        } on FileSystemException catch (erro) {
          recusou = true;
          _ok(erro.path == pasta.absolute.path, 'Caminho do erro perdido.');
          _ok(
            erro.message.contains('icacls: acesso recusado'),
            'Motivo da falha perdido.',
          );
        }
        _ok(recusou && chamadas == 1, 'A falha não pode ignorar a proteção.');
      },
  'Preparação da dependência preserva o projeto e é repetível': () async {
    const texto =
        'name: teste\r\ndependencies:\r\n  flutter:\r\n    sdk: flutter\r\ndev_dependencies:\r\n  test: any\r\n';
    final novo = prepararDependenciaAppCheck(texto);
    _ok(
      novo.contains("  firebase_app_check: '>=0.4.8 <0.6.0'\r\n"),
      'Dependência ausente.',
    );
    _ok(
      novo.contains('dev_dependencies:\r\n  test: any'),
      'Outro bloco alterado.',
    );
    _ok(prepararDependenciaAppCheck(novo) == novo, 'Dependência duplicada.');
  },
  'Não substitui dependências manuais em mapa nem ficheiros sem bloco':
      () async {
        await _recusa(() async => prepararDependenciaAppCheck('name: teste\n'));
        await _recusa(
          () async => prepararDependenciaAppCheck(
            'dependencies:\n  firebase_app_check:\n    path: privado\n',
          ),
        );
      },

  'Declara archive diretamente mesmo se só existia em desenvolvimento':
      () async {
        const original =
            'name: teste\ndependencies:\n  flutter:\n    sdk: flutter\n'
            'dev_dependencies:\n  archive: 4.0.9\n';
        final novo = prepararDependenciasProtecao(original);
        final dependencias = novo.split('dev_dependencies:').first;
        _ok(
          dependencias.contains("  archive: '4.0.9'\n") &&
              dependencias.contains('  firebase_app_check:'),
          'As ferramentas precisam de dependências diretas.',
        );
        _ok(
          novo.endsWith('dev_dependencies:\n  archive: 4.0.9\n'),
          'Configuração de desenvolvimento alterada.',
        );
        _ok(
          prepararDependenciasProtecao(novo) == novo,
          'Preparação duplicou dependências.',
        );
      },
  'Preserva a versão archive explícita e as quebras de linha Windows':
      () async {
        const original =
            'name: teste\r\ndependencies:\r\n  archive: ^4.7.1 # manual\r\n'
            '  flutter:\r\n    sdk: flutter\r\n';
        final novo = prepararDependenciasProtecao(original);
        _ok(
          novo.contains('  archive: ^4.7.1 # manual\r\n'),
          'A versão explícita de archive foi substituída.',
        );
        _ok(
          !novo.replaceAll('\r\n', '').contains('\n'),
          'As quebras de linha Windows foram alteradas.',
        );
        _ok(
          prepararDependenciasProtecao(novo) == novo,
          'Uma segunda preparação alterou o resultado.',
        );
      },
  'Recusa archive duplicado ou em mapa sem sobrescrever configuração manual':
      () async {
        await _recusa(
          () async => prepararDependenciasProtecao(
            'dependencies:\n  archive: 4.0.9\n  archive: 4.0.9\n',
          ),
        );
        await _recusa(
          () async => prepararDependenciasProtecao(
            'dependencies:\n  archive:\n    path: privado\n',
          ),
        );
      },

  'Documentos identificam o responsável, a edição e o contacto': () async {
    _ok(termosBeta.markdown().contains(marcaProjeto), 'Marca ausente.');
    _ok(
      responsavelTratamento == marcaProjeto,
      'A entidade responsável deve ser a TriniSat Solutions.',
    );
    _ok(
      politicaPrivacidade.markdown().contains(responsavelTratamento),
      'Responsável pelo tratamento ausente.',
    );
    _ok(
      politicaPrivacidade.markdown().contains(contactoPrivacidade),
      'Contacto ausente.',
    );
    _ok(
      politicaPrivacidade.markdown().contains('$diasConservacaoBeta dias'),
      'Prazo incoerente.',
    );
    _ok(
      termosBeta.markdown().contains('não é um acordo de confidencialidade'),
      'Limite do teste público ausente.',
    );
  },
  'HTML legal escapa conteúdo e pode ser aberto sem autenticação': () async {
    const doc = DocumentoLegal('<teste>', [
      SecaoLegal('<script>', 'x & y " z'),
    ]);
    final html = htmlDocumentoLegal(doc);
    _ok(
      !html.contains('<script>') && html.contains('&lt;script&gt;'),
      'Conteúdo HTML executável.',
    );
    _ok(
      html.contains('lang="pt-PT"') && html.contains('mailto:'),
      'Documento incompleto.',
    );
  },
  'Aceitar termos não autoriza a contagem opcional': () async {
    final p = PreferenciasPrivacidade(
      documentos: versaoDocumentosLegais,
      aceiteEm: DateTime.utc(2026, 11, 30),
    );
    _ok(p.termosAceites && !p.permiteContagem, 'Consentimento implícito.');
    _ok(
      !const PreferenciasPrivacidade(contagem: true).permiteContagem,
      'Conta sem aceitação.',
    );
    final antiga = PreferenciasPrivacidade(
      documentos: 'antiga',
      contagem: true,
      aceiteEm: DateTime.utc(2026),
    );
    _ok(
      !antiga.termosAceites && !antiga.permiteContagem,
      'Consentimento antigo reutilizado.',
    );
  },
  'Primeiro envio cria mensagem e quota com datas do servidor': () async {
    final writes = _escritas(_quota(ausente: true));
    _ok(writes.length == 2, 'Operação não atómica.');
    final m = writes[0]['update'] as Map;
    _ok(
      (m['fields'] as Map)['utilizadorId']['stringValue'] == 'ana',
      'UID em falta.',
    );
    final q = writes[1];
    _ok(
      (q['currentDocument'] as Map)['exists'] == false,
      'Falta precondição de criação.',
    );
    _ok(
      (q['updateTransforms'] as List).length == 2,
      'Datas locais usadas na quota.',
    );
  },
  'Envio seguinte usa a versão exata da quota e mantém o período': () async {
    final q = _escritas(_quota(total: 2))[1];
    final fields = (q['update'] as Map)['fields'] as Map;
    _ok(fields['total']['integerValue'] == '3', 'Incremento inválido.');
    _ok(fields['inicioPeriodo']['timestampValue'] != null, 'Período perdido.');
    _ok(
      (q['currentDocument'] as Map)['updateTime'] != null,
      'Risco de gravação concorrente.',
    );
  },
  'Recusa sexta mensagem e intervalo inferior a um minuto': () async {
    await _recusa(() async => _escritas(_quota(total: 5)));
    await _recusa(() async => _escritas(_quota(minutosUltimo: 0)));
  },
  'Período novo reinicia a quota com timestamp do servidor': () async {
    final q = _escritas(_quota(total: 5, minutosInicio: 61))[1];
    final fields = (q['update'] as Map)['fields'] as Map;
    _ok(
      fields['total']['integerValue'] == '1' &&
          !fields.containsKey('inicioPeriodo'),
      'Quota não reiniciada.',
    );
  },
  'Datas futuras e quotas incompletas não autorizam envios': () async {
    await _recusa(() async => _escritas(_quota(minutosUltimo: -1)));
    await _recusa(() async => _escritas({'readTime': 'inválido'}));
  },
  'Uma confirmação exige o mesmo UID e o mesmo conteúdo': () async {
    final resposta = <String, dynamic>{
      'found': {
        'fields': {
          'utilizadorId': {'stringValue': 'ana'},
          'edicao': {'stringValue': edicaoBeta},
          'mensagem': {'stringValue': 'Correto'},
          'criadoEm': {'timestampValue': '2027-01-01T00:00:00Z'},
        },
      },
    };
    _ok(
      confirmarMensagemApoio(
        resposta: resposta,
        utilizadorId: 'ana',
        campos: {'mensagem': 'Correto'},
      ),
      'Confirmação válida rejeitada.',
    );
    _ok(
      !confirmarMensagemApoio(
        resposta: resposta,
        utilizadorId: 'bruno',
        campos: {'mensagem': 'Correto'},
      ),
      'Dados de outra conta aceites.',
    );
    _ok(
      !confirmarMensagemApoio(
        resposta: resposta,
        utilizadorId: 'ana',
        campos: {'mensagem': 'Diferente'},
      ),
      'Conteúdo diferente aceito.',
    );
  },
  'Versão 1 mantém a progressão da compilação Android': () async {
    _ok(versaoPublica == '1.0.0-beta.1', 'Versão pública incorreta.');
    _ok(
      proximaCompilacao('version: 1.0.0-beta.1+8', 2) == 9,
      'Regressão de versionCode.',
    );
    _ok(
      proximaCompilacao('version: 0.2.1+2', 7) == 8,
      'Histórico privado ignorado.',
    );
  },
  'Cópia privada exclui chaves, credenciais, builds e ficheiros públicos':
      () async {
        for (final n in [
          'android/key.properties',
          'android/key.properties.antes',
          'assets/key.jks.bak',
          'tool/service-account.json',
          '.env',
          'build/app.apk',
          'dist/app.apk',
          'lib/.git/config',
        ]) {
          _ok(
            !incluirNoArquivoPrivado(n),
            'Incluído ficheiro privado ou gerado: $n',
          );
        }
        _ok(
          incluirNoArquivoPrivado('lib/firebase_options.dart'),
          'Opções públicas Firebase excluídas indevidamente.',
        );
        _ok(
          jsonContemCredencialPrivada('{"nested":{"private_key":"segredo"}}'),
          'Credencial privada não detetada.',
        );
        _ok(
          !jsonContemCredencialPrivada('{"apiKey":"publica"}'),
          'Chave pública confundida com credencial privada.',
        );
      },
  'Arquivo privado guarda fontes verificáveis e impede destino dentro do projeto':
      () async {
        final raiz = await Directory.systemTemp.createTemp(
          'pendura_privado_teste_',
        );
        try {
          final projeto = Directory('${raiz.path}/projeto');
          await projeto.create();
          await Directory('${projeto.path}/lib').create();
          await File('${projeto.path}/lib/main.dart')
              .writeAsString('void main() {}');
          await File('${projeto.path}/pubspec.yaml')
              .writeAsString('name: exemplo');
          await Directory('${projeto.path}/android').create();
          await File('${projeto.path}/android/key.properties')
              .writeAsString('storePassword=segredo');
          await File('${projeto.path}/android/service-account.json')
              .writeAsString('{"private_key":"segredo"}');
          final destino = Directory('${raiz.path}/privado');
          final zip = await guardarDesenvolvimentoPrivado(
            projeto,
            raizPrivada: destino,
            agora: DateTime.utc(2026),
          );
          final bytes = await zip.readAsBytes();
          final arquivo = ZipDecoder().decodeBytes(bytes);
          final nomes = arquivo.files.map((f) => f.name).toSet();
          _ok(
            nomes.contains('lib/main.dart') &&
                !nomes.contains('android/key.properties') &&
                !nomes.contains('android/service-account.json'),
            'Conteúdo do arquivo inválido.',
          );
          final manifest = arquivo.findFile(
            'MANIFESTO_DESENVOLVIMENTO_PRIVADO.json',
          )!;
          final dados =
              jsonDecode(utf8.decode(manifest.content as List<int>)) as Map;
          _ok(
            (dados['ficheiros'] as List).length == 2,
            'Manifesto incompleto.',
          );
          _ok(
            (await File('${zip.path}.sha256').readAsString()).trim() ==
                sha256.convert(bytes).toString(),
            'Integridade não coincide.',
          );
          if (!Platform.isWindows) {
            _ok(
              (await destino.stat()).mode & 0x1ff == 0x1c0,
              'Pasta não está restrita a 0700.',
            );
          }
          await _recusa(() async {
            await guardarDesenvolvimentoPrivado(
              projeto,
              raizPrivada: Directory('${projeto.path}/privado'),
            );
          });
        } finally {
          await raiz.delete(recursive: true);
        }
      },
  'Manutenção não seleciona produção nem registos sem data verificável':
      () async {
        Map<String, dynamic> d(String edicao) => {
          'fields': {
            'edicao': {'stringValue': edicao},
            'criadaEm': {'timestampValue': '2027-01-01T00:00:00Z'},
          },
        };
        final agora = DateTime.utc(2027, 5, 2);
        _ok(
          registoBetaParaLimpeza(d(edicaoBeta), agora),
          'BETA não selecionada.',
        );
        _ok(
          !registoBetaParaLimpeza(d('PRODUCAO'), agora),
          'Produção selecionada.',
        );
        _ok(
          !registoBetaParaLimpeza({
            'fields': {
              'edicao': {'stringValue': edicaoBeta},
            },
          }, agora),
          'Registo incompleto selecionado.',
        );
        _ok(
          limiteConservacaoBeta(DateTime.utc(2027, 2, 1)) == agora,
          'Prazo de 90 dias incoerente.',
        );
      },
};

Future<void> main() async {
  final casos = casosProtecaoV1();
  for (final caso in casos.entries) {
    try {
      await caso.value();
    } catch (e) {
      throw StateError('${caso.key}: $e');
    }
  }
  stdout.writeln('${casos.length} verificações da proteção V1 passaram.');
}
