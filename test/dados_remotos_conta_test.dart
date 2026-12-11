import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:o_meu_pendura/apoio_firebase.dart';
import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/dados_remotos_conta.dart';

const _base = 'projects/demo-pendura/databases/(default)/documents';
Map<String, dynamic> _doc(String colecao, {String uid = 'ana'}) => {
  'name': '$_base/$colecao/id-teste',
  'updateTime': '2027-01-01T00:00:00Z',
  'fields': {
    'utilizadorId': {'stringValue': uid},
  },
};

DadosRemotosContaFirebase _servico(
  MockClient client, {
  Future<SessaoServicos?> Function()? sessao,
}) => DadosRemotosContaFirebase(
  obterConfiguracao: () => const ConfiguracaoEnvioApoio(
    projeto: 'demo-pendura',
    chavePublica: 'publica',
  ),
  criarCliente: () => client,
  obterSessao:
      sessao ??
      () async => const SessaoServicos(utilizadorId: 'ana', token: 'teste'),
);

void main() {
  test(
    'Limpa só apoio e ativações do UID autenticado com confirmação',
    () async {
      final existentes = {
        'apoio_mensagens': [_doc('apoio_mensagens')],
        'beta_instalacoes': [_doc('beta_instalacoes')],
      };
      final removidos = <String>[];
      final client = MockClient((r) async {
        expect(r.headers['Authorization'], 'Bearer teste');
        final dados = jsonDecode(r.body);
        if (r.url.path.endsWith(':runQuery')) {
          expect(dados['structuredQuery']['where']['fieldFilter']['value'], {
            'stringValue': 'ana',
          });
          final colecao =
              dados['structuredQuery']['from'][0]['collectionId'] as String;
          expect(existentes.containsKey(colecao), isTrue);
          return http.Response(
            jsonEncode([
              for (final doc in existentes[colecao]!) {'document': doc},
              {'readTime': '2027-01-01T00:00:00Z'},
            ]),
            200,
          );
        }
        final writes = dados['writes'] as List;
        for (final w in writes) {
          if (w['update'] != null) {
            expect(w['updateMask'], {
              'fieldPaths': ['ultimaInstalacao'],
            });
            continue;
          }
          final nome = w['delete'] as String;
          removidos.add(nome);
          expect(w['currentDocument']['updateTime'], isNotNull);
          for (final lista in existentes.values) {
            lista.removeWhere((d) => d['name'] == nome);
          }
        }
        return http.Response(
          jsonEncode({
            'commitTime': '2027-01-01T00:00:00Z',
            'writeResults': [for (final _ in writes) <String, Object>{}],
          }),
          200,
        );
      });
      await _servico(client).apagar('ana');
      expect(removidos.toSet(), {
        '$_base/apoio_mensagens/id-teste',
        '$_base/beta_instalacoes/id-teste',
      });
    },
  );
  test('Resposta de outro UID nunca autoriza apagar documentos', () async {
    var commits = 0;
    final client = MockClient((r) async {
      if (r.url.path.endsWith(':commit')) commits++;
      return http.Response(
        jsonEncode([
          {'document': _doc('apoio_mensagens', uid: 'bruno')},
        ]),
        200,
      );
    });
    await expectLater(
      _servico(client).apagar('ana'),
      throwsA(isA<FalhaConta>()),
    );
    expect(commits, 0);
  });
  test('Troca de sessão entre leitura e commit conserva os registos', () async {
    var sessoes = 0, commits = 0;
    final client = MockClient((r) async {
      if (r.url.path.endsWith(':commit')) commits++;
      return http.Response(
        jsonEncode([
          {'document': _doc('apoio_mensagens')},
        ]),
        200,
      );
    });
    await expectLater(
      _servico(
        client,
        sessao: () async => SessaoServicos(
          utilizadorId: ++sessoes == 1 ? 'ana' : 'bruno',
          token: 'teste',
        ),
      ).apagar('ana'),
      throwsA(isA<FalhaConta>()),
    );
    expect(commits, 0);
  });
  test(
    'Resposta incompleta ou acesso recusado impede confirmar a limpeza',
    () async {
      for (final r in [
        http.Response('{}', 200),
        http.Response('negado', 403),
      ]) {
        await expectLater(
          _servico(MockClient((_) async => r)).apagar('ana'),
          throwsA(isA<FalhaConta>()),
        );
      }
    },
  );
  test(
    'Conta sem registos termina sem tentar apagar quotas ou estatísticas',
    () async {
      var chamadas = 0;
      final client = MockClient((r) async {
        chamadas++;
        expect(r.url.path, endsWith(':runQuery'));
        return http.Response('[{"readTime":"2027-01-01T00:00:00Z"}]', 200);
      });
      await _servico(client).apagar('ana');
      expect(chamadas, 2);
    },
  );
  test(
    'Se o marcador é de outra conta, apaga só os próprios registos',
    () async {
      var apagou = false, tentativas = 0;
      final client = MockClient((r) async {
        final dados = jsonDecode(r.body);
        if (r.url.path.endsWith(':runQuery')) {
          final colecao = dados['structuredQuery']['from'][0]['collectionId'];
          return http.Response(
            jsonEncode([
              if (colecao == 'beta_instalacoes' && !apagou)
                {'document': _doc('beta_instalacoes')}
              else
                {'readTime': '2027-01-01T00:00:00Z'},
            ]),
            200,
          );
        }
        tentativas++;
        final writes = dados['writes'] as List;
        if (writes.any((w) => w['update'] != null)) {
          return http.Response('{"error":{"status":"PERMISSION_DENIED"}}', 403);
        }
        apagou = true;
        return http.Response(
          '{"commitTime":"2027-01-01T00:00:00Z","writeResults":[{}]}',
          200,
        );
      });
      await _servico(client).apagar('ana');
      expect(apagou, isTrue);
      expect(tentativas, 2);
    },
  );
}
