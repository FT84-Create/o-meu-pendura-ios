// Ferramenta privada do proprietário. Não é incluída no código do APK.
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:o_meu_pendura/acesso_beta.dart';

import 'manutencao_privada.dart';

Future<void> main(List<String> argumentos) async {
  if (argumentos.any((a) => a != '--verificar' && a != '--aplicar')) {
    stderr.writeln(
      'Usa --verificar (só contagem) ou --aplicar (eliminação após o fecho).',
    );
    exitCode = 1;
    return;
  }
  final aplicar = argumentos.contains('--aplicar');
  final cliente = http.Client();
  var apagados = 0;
  try {
    const projeto = 'o-meu-pendura';
    const base = 'projects/$projeto/databases/(default)/documents';
    // O OAuth vem da sessão própria do proprietário no Google Cloud CLI.
    // Nunca lê ficheiros de credenciais nem grava/imprime o token.
    final auth = await Process.run('gcloud', [
      'auth',
      'print-access-token',
      '--project=$projeto',
    ], runInShell: Platform.isWindows);
    final token = (auth.stdout as String).trim();
    if (auth.exitCode != 0 || token.isEmpty || token.contains('\n')) {
      throw const FormatException('Sessão administrativa indisponível.');
    }
    Future<Object?> pedir(String metodo, Map<String, Object> dados) async {
      final r = await cliente
          .post(
            Uri.https('firestore.googleapis.com', '/v1/$base:$metodo'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json; charset=utf-8',
              'Cache-Control': 'no-store',
            },
            body: jsonEncode(dados),
          )
          .timeout(const Duration(seconds: 30));
      if (r.statusCode != 200) {
        throw const HttpException('O serviço não confirmou a operação.');
      }
      return jsonDecode(r.body);
    }

    Future<Map<String, dynamic>> ler(String caminho) async => lerDocumentoBeta(
      await pedir('batchGet', {
        'documents': ['$base/$caminho'],
      }),
      '$base/$caminho',
    );
    final config = await ler('beta_config/publica');
    final campos = (config['found'] as Map<String, dynamic>?)?['fields'];
    if (campos is! Map || campos['fimExclusivo'] is! Map) {
      throw const FormatException('Configuração da BETA ausente.');
    }
    final fim = lerInstanteBeta(campos['fimExclusivo']['timestampValue']);
    final servidor = lerInstanteBeta(config['readTime']);
    stdout.writeln(
      'Projeto: $projeto · ${aplicar ? 'ELIMINAÇÃO' : 'SÓ VERIFICAÇÃO'}',
    );
    stdout.writeln('Fecho: ${fim.toIso8601String()}');
    stdout.writeln(
      'Limite de conservação: ${limiteConservacaoBeta(fim).toIso8601String()}',
    );
    if (aplicar && servidor.isBefore(fim)) {
      stdout.writeln(
        'A BETA ainda está aberta. A limpeza global só é permitida após o fecho.',
      );
      return;
    }
    final selecionados = <Map<String, dynamic>>[];
    for (final colecao in [
      'apoio_mensagens',
      'apoio_limites',
      'beta_instalacoes',
    ]) {
      String? cursor;
      var encontrados = 0;
      for (var pagina = 0; pagina < 1000; pagina++) {
        final resposta = await pedir('runQuery', {
          'structuredQuery': {
            'from': [
              {'collectionId': colecao},
            ],
            'orderBy': [
              {
                'field': {'fieldPath': '__name__'},
                'direction': 'ASCENDING',
              },
            ],
            'limit': 200,
            if (cursor != null)
              'startAt': {
                'values': [
                  {'referenceValue': cursor},
                ],
                'before': false,
              },
          },
        });
        if (resposta is! List) {
          throw const FormatException('Listagem incompleta.');
        }
        final paginaDocs = <Map<String, dynamic>>[];
        for (final item in resposta) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Resposta inválida.');
          }
          final doc = item['document'];
          if (doc == null) continue;
          if (doc is! Map<String, dynamic> ||
              doc['name'] is! String ||
              !(doc['name'] as String).startsWith('$base/$colecao/') ||
              doc['updateTime'] is! String) {
            throw const FormatException('Documento inesperado.');
          }
          paginaDocs.add(doc);
          if (registoBetaParaLimpeza(doc, servidor)) {
            selecionados.add(doc);
            encontrados++;
          }
        }
        if (paginaDocs.length < 200) break;
        cursor = paginaDocs.last['name'] as String;
        if (pagina == 999) {
          throw const FormatException(
            'Listagem demasiado extensa; divide a manutenção.',
          );
        }
      }
      stdout.writeln('$colecao: $encontrados registos da BETA selecionados.');
    }
    if (!aplicar) {
      stdout.writeln(
        'Não foi apagado qualquer registo. Após rever a contagem e o prazo, '
        'usa --aplicar para executar a limpeza. O responsável deve concluí-la até à data limite.',
      );
      return;
    }
    for (var inicio = 0; inicio < selecionados.length; inicio += 200) {
      final lote = selecionados.skip(inicio).take(200).toList();
      final r = await pedir('commit', {
        'writes': [
          for (final doc in lote)
            {
              'delete': doc['name'],
              'currentDocument': {'updateTime': doc['updateTime']},
            },
        ],
      });
      if (r is! Map ||
          r['writeResults'] is! List ||
          (r['writeResults'] as List).length != lote.length ||
          r['commitTime'] is! String) {
        throw const FormatException('Eliminação não confirmada.');
      }
      apagados += lote.length;
    }
    // Remove o último identificador técnico, conservando apenas a contagem
    // histórica e a data agregada. Não reinicia nem diminui o total.
    for (final edicao in ['publica', 'tester_v1']) {
      final r = await ler('beta_estatisticas/$edicao');
      final doc = r['found'];
      if (doc is! Map<String, dynamic> || doc['fields'] is! Map) continue;
      final ultima = doc['fields']['ultimaInstalacao'];
      if (ultima is Map && ultima['stringValue'] is String) {
        await pedir('commit', {
          'writes': [
            {
              'update': {'name': doc['name'], 'fields': <String, Object>{}},
              'updateMask': {
                'fieldPaths': ['ultimaInstalacao'],
              },
              'currentDocument': {'updateTime': doc['updateTime']},
            },
          ],
        });
      }
    }
    stdout.writeln(
      'Limpeza concluída: $apagados registos. Contas Auth e garagens não foram alteradas.',
    );
  } catch (_) {
    stderr.writeln(
      'Não foi possível concluir a manutenção. Registos confirmados como apagados: $apagados.',
    );
    stderr.writeln(
      'Usa uma sessão própria do Google Cloud CLI (gcloud auth login) '
      'com acesso administrativo ao projeto. Não envies credenciais ao suporte.',
    );
    exitCode = 1;
  } finally {
    cliente.close();
  }
}
