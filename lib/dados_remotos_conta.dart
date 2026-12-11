import 'idiomas_app.dart';

import 'dart:convert';

import 'package:http/http.dart' as http;

import 'apoio_firebase.dart';
import 'app_check_pendura.dart';
import 'contas.dart';
import 'sessao_servicos.dart';

class _FalhaRemocaoHttp implements Exception {
  const _FalhaRemocaoHttp(this.codigo);
  final int codigo;
}

Future<void> apagarDadosRemotosConta(String utilizadorId) =>
    DadosRemotosContaFirebase().apagar(utilizadorId);

/// Elimina apenas documentos ligados ao UID autenticado. O Auth só é apagado
/// depois desta operação. Repetir após uma falha é seguro.
class DadosRemotosContaFirebase {
  const DadosRemotosContaFirebase({
    this.obterConfiguracao = configuracaoEnvioApoio,
    this.criarCliente = criarClienteApoio,
    this.obterSessao = sessaoServicosFirebase,
    this.cabecalhosProtecao = cabecalhosAppCheck,
  });
  final ConfiguracaoEnvioApoio Function() obterConfiguracao;
  final http.Client Function() criarCliente;
  final Future<SessaoServicos?> Function() obterSessao;
  final Future<Map<String, String>> Function() cabecalhosProtecao;

  Future<void> apagar(String uid) async {
    http.Client? cliente;
    try {
      final config = obterConfiguracao();
      final base = 'projects/${config.projeto}/databases/(default)/documents';
      cliente = criarCliente();
      Future<Object?> pedir(String metodo, Map<String, Object> corpo) async {
        final sessao = await obterSessao();
        if (sessao == null || sessao.utilizadorId != uid) {
          throw FalhaConta(t("A sessão mudou. A conta não foi eliminada."));
        }
        final r = await cliente!
            .post(
              Uri.https('firestore.googleapis.com', '/v1/$base:$metodo', {
                'key': config.chavePublica,
              }),
              headers: {
                'Content-Type': 'application/json; charset=utf-8',
                'Authorization': 'Bearer ${sessao.token}',
                'Cache-Control': 'no-store',
                ...await cabecalhosProtecao(),
              },
              body: jsonEncode(corpo),
            )
            .timeout(const Duration(seconds: 20));
        if (r.statusCode != 200) {
          throw _FalhaRemocaoHttp(r.statusCode);
        }
        return jsonDecode(r.body);
      }

      for (final colecao in ['apoio_mensagens', 'beta_instalacoes']) {
        for (var pagina = 0; pagina < 100; pagina++) {
          final resultado = await pedir('runQuery', {
            'structuredQuery': {
              'from': [
                {'collectionId': colecao},
              ],
              'where': {
                'fieldFilter': {
                  'field': {'fieldPath': 'utilizadorId'},
                  'op': 'EQUAL',
                  'value': {'stringValue': uid},
                },
              },
              'limit': 100,
            },
          });
          if (resultado is! List) {
            throw FormatException(t("Resposta de eliminação incompleta."));
          }
          final documentos = <Map<String, dynamic>>[];
          for (final entrada in resultado) {
            if (entrada is! Map<String, dynamic>) {
              throw FormatException(t("Resposta inválida."));
            }
            final doc = entrada['document'];
            if (doc == null) {
              if (entrada['readTime'] is! String) {
                throw FormatException(t("Resposta incompleta."));
              }
              continue;
            }
            if (doc is! Map<String, dynamic> ||
                doc['name'] is! String ||
                !(doc['name'] as String).startsWith('$base/$colecao/') ||
                (doc['name'] as String)
                    .substring('$base/$colecao/'.length)
                    .contains('/') ||
                doc['fields'] is! Map ||
                doc['fields']['utilizadorId'] is! Map ||
                doc['fields']['utilizadorId']['stringValue'] != uid ||
                doc['updateTime'] is! String) {
              throw FormatException(t("Documento inesperado."));
            }
            documentos.add(doc);
          }
          if (documentos.isEmpty) break;
          final escritas = <Map<String, Object>>[
            for (final doc in documentos)
              {
                'delete': doc['name'] as String,
                'currentDocument': {'updateTime': doc['updateTime']},
              },
          ];
          var esperados = escritas.length;
          Object? apagamento;
          if (colecao == 'beta_instalacoes') {
            try {
              apagamento = await pedir('commit', {
                'writes': [
                  ...escritas,
                  {
                    'update': {
                      'name': '$base/beta_estatisticas/tester_v1',
                      'fields': <String, Object>{},
                    },
                    'updateMask': {
                      'fieldPaths': ['ultimaInstalacao'],
                    },
                    'currentDocument': {'exists': true},
                  },
                ],
              });
              esperados++;
            } on _FalhaRemocaoHttp catch (e) {
              // O contador não é consultável. Se o último ID é de outra conta,
              // o servidor recusa a limpeza desse campo; os nossos documentos
              // podem ser apagados separadamente. As regras impedem deixar um
              // identificador próprio pendente no contador.
              if (e.codigo != 403 && e.codigo != 404) rethrow;
              apagamento = await pedir('commit', {'writes': escritas});
            }
          } else {
            apagamento = await pedir('commit', {'writes': escritas});
          }
          if (apagamento is! Map ||
              apagamento['commitTime'] is! String ||
              apagamento['writeResults'] is! List ||
              (apagamento['writeResults'] as List).length != esperados) {
            throw FormatException(t("Eliminação não confirmada."));
          }
          if (pagina == 99) {
            throw FalhaConta(
              t(
                "Há muitos registos. Tenta novamente para concluir a limpeza antes de eliminar a conta.",
              ),
            );
          }
        }
      }
    } on FalhaConta {
      rethrow;
    } catch (_) {
      throw FalhaConta(
        t(
          "Não foi possível concluir a limpeza online. A conta foi mantida; tenta novamente. Os dados já apagados não serão recriados.",
        ),
      );
    } finally {
      cliente?.close();
    }
  }
}
