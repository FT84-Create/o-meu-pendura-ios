import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/acesso_beta.dart';
import 'package:o_meu_pendura/app_check_pendura.dart';
import 'package:o_meu_pendura/acesso_beta_firebase.dart';
import 'package:o_meu_pendura/apoio.dart';
import 'package:o_meu_pendura/apoio_firebase.dart';

const _base = 'projects/o-meu-pendura/databases/(default)/documents';
const _fim = '2027-02-01T00:00:00Z';
const _agora = '2027-01-31T23:00:00Z';
http.Response _config({bool ativa = true, String agora = _agora}) =>
    http.Response(
      jsonEncode([
        {
          'found': {
            'name': '$_base/beta_config/publica',
            'fields': {
              'ativa': {'booleanValue': ativa},
              'fimExclusivo': {'timestampValue': _fim},
            },
          },
          'readTime': agora,
        },
      ]),
      200,
    );

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  AcessoBetaFirebase fonte(MockClient cliente) => AcessoBetaFirebase(
    obterConfiguracao: () => const ConfiguracaoEnvioApoio(
      projeto: 'o-meu-pendura',
      chavePublica: 'publica',
    ),
    obterToken: (uid) async => 'token-simulado-$uid',
    criarCliente: () => cliente,
    contador: ContadorAtivacoesBeta(deveContar: () => false),
  );

  test(
    'Pede configuração e autorização própria com token, sem relógio local',
    () async {
      final pedidos = <http.Request>[];
      final servico = fonte(
        MockClient((r) async {
          pedidos.add(r);
          expect(r.headers['Authorization'], 'Bearer token-simulado-ana');
          expect(r.headers['Cache-Control'], 'no-store');
          final nome = (jsonDecode(r.body)['documents'] as List).single;
          if (nome == '$_base/beta_config/publica') return _config();
          expect(nome, '$_base/beta_acesso/ana');
          return http.Response(
            jsonEncode([
              {'missing': nome, 'readTime': _agora},
            ]),
            200,
          );
        }),
      );
      final acesso = await servico.consultar('ana');
      expect(acesso.permitido, isTrue);
      expect(acesso.servidor, DateTime.parse(_agora));
      expect(acesso.fimExclusivo, DateTime.parse(_fim));
      expect(pedidos, hasLength(2));
    },
  );
  test('Suspensão ou prazo vencido não emite autorização', () async {
    for (final config in [_config(ativa: false), _config(agora: _fim)]) {
      var chamadas = 0;
      final acesso = await fonte(
        MockClient((_) async {
          chamadas++;
          return config;
        }),
      ).consultar('ana');
      expect(acesso.permitido, isFalse);
      expect(chamadas, 1);
    }
  });
  test(
    'Configuração ausente, readTime ausente e acesso 403 falham fechados',
    () async {
      for (final invalida in [
        http.Response(
          jsonEncode([
            {'missing': '$_base/beta_config/publica', 'readTime': _agora},
          ]),
          200,
        ),
        http.Response('{}', 200),
        http.Response('{"error":"privado"}', 403),
      ]) {
        await expectLater(
          fonte(MockClient((_) async => invalida)).consultar('ana'),
          throwsA(isA<FalhaAcessoBeta>()),
        );
      }
      var pedidos = 0;
      await expectLater(
        fonte(
          MockClient(
            (_) async => ++pedidos == 1
                ? _config()
                : http.Response('{"error":"negado"}', 403),
          ),
        ).consultar('ana'),
        throwsA(isA<FalhaAcessoBeta>()),
      );
    },
  );
  test(
    'Documento de outro UID e resposta parcial nunca concedem acesso',
    () async {
      var pedidos = 0;
      await expectLater(
        fonte(
          MockClient(
            (_) async => ++pedidos == 1
                ? _config()
                : http.Response(
                    jsonEncode([
                      {
                        'missing': '$_base/beta_acesso/outro',
                        'readTime': _agora,
                      },
                    ]),
                    200,
                  ),
          ),
        ).consultar('ana'),
        throwsA(isA<FalhaAcessoBeta>()),
      );
    },
  );

  ContadorAtivacoesBeta contador() => ContadorAtivacoesBeta(
    deveContar: () => true,
    obterConsentimento: () async => true,
    lerInformacoes: () async => const InformacoesApoio(
      versao: '0.2.1',
      compilacao: '3',
      plataforma: 'Android',
    ),
  );
  test('Primeira ativação usa ID aleatório e incremento atómico; seguintes não duplicam', () async {
    var chamadas = 0;
    final cliente = MockClient((r) async {
      chamadas++;
      final writes = jsonDecode(r.body)['writes'] as List;
      expect(writes, hasLength(2));
      final instalacao = writes[0] as Map;
      expect(instalacao['update']['fields'].keys.toSet(), {
        'versao',
        'compilacao',
        'plataforma',
        'utilizadorId',
        'edicao',
      });
      expect(instalacao['currentDocument'], {'exists': false});
      expect(
        instalacao['update']['name'],
        matches(RegExp(r'/beta_instalacoes/[a-f0-9]{32}$')),
      );
      expect(writes[1]['updateTransforms'][0], {
        'fieldPath': 'total',
        'increment': {'integerValue': '1'},
      });
      return http.Response(
        '{"commitTime":"2027-01-01T00:00:00Z","writeResults":[{},{}]}',
        200,
      );
    });
    final c = contador();
    await c.registar(cliente, _base, 'publica', {}, utilizadorId: 'ana');
    await c.registar(cliente, _base, 'publica', {}, utilizadorId: 'ana');
    await contador().registar(
      cliente,
      _base,
      'publica',
      {},
      utilizadorId: 'ana',
    );
    expect(chamadas, 1);
    expect(
      await SharedPreferencesAsync().getBool(
        ContadorAtivacoesBeta.chaveConfirmada,
      ),
      isTrue,
    );
    cliente.close();
  });
  test('Resposta incompleta não confirma; repetição usa o mesmo ID e aceita ALREADY_EXISTS', () async {
    final nomes = <String>[];
    final cliente = MockClient((r) async {
      nomes.add(jsonDecode(r.body)['writes'][0]['update']['name'] as String);
      return nomes.length == 1
          ? http.Response('{}', 200)
          : http.Response('{"error":{"status":"ALREADY_EXISTS"}}', 409);
    });
    await contador().registar(
      cliente,
      _base,
      'publica',
      {},
      utilizadorId: 'ana',
    );
    expect(
      await SharedPreferencesAsync().getBool(
        ContadorAtivacoesBeta.chaveConfirmada,
      ),
      isNot(true),
    );
    await contador().registar(
      cliente,
      _base,
      'publica',
      {},
      utilizadorId: 'ana',
    );
    expect(nomes, hasLength(2));
    expect(nomes.first, nomes.last);
    expect(
      await SharedPreferencesAsync().getBool(
        ContadorAtivacoesBeta.chaveConfirmada,
      ),
      isTrue,
    );
    cliente.close();
  });
  test('Web não cria identificador nem envia registos Android', () async {
    final cliente = MockClient(
      (_) async => throw StateError('Não deve chamar.'),
    );
    await ContadorAtivacoesBeta(deveContar: () => false)
        .registar(cliente, _base, '', {}, utilizadorId: 'ana');
    expect(
      await SharedPreferencesAsync().getString(ContadorAtivacoesBeta.chaveId),
      isNull,
    );
    cliente.close();
  });
  test('Sem consentimento não cria identificador nem envia contagem', () async {
    final cliente = MockClient(
      (_) async => throw StateError('Não deve chamar.'),
    );
    await ContadorAtivacoesBeta(
      deveContar: () => true,
      obterConsentimento: () async => false,
    ).registar(cliente, _base, '', {}, utilizadorId: 'ana');
    expect(
      await SharedPreferencesAsync().getString(ContadorAtivacoesBeta.chaveId),
      isNull,
    );
    cliente.close();
  });
  test(
    'Falha App Check é identificada sem a apresentar como falta de Internet',
    () async {
      var criouCliente = false;
      final acesso = AcessoBetaFirebase(
        obterConfiguracao: () => const ConfiguracaoEnvioApoio(
          projeto: 'o-meu-pendura',
          chavePublica: 'publica',
        ),
        obterToken: (_) async => 'token',
        cabecalhosProtecao: () async => throw const FalhaAppCheck(),
        criarCliente: () {
          criouCliente = true;
          throw StateError('Não deve chamar.');
        },
      );
      await expectLater(
        acesso.consultar('ana'),
        throwsA(
          isA<FalhaAcessoBeta>()
              .having((e) => e.mensagem, 'mensagem', contains('verificar'))
              .having(
                (e) => e.mensagem,
                'mensagem',
                isNot(contains('Internet')),
              ),
        ),
      );
      expect(criouCliente, isFalse);
    },
  );
}
