import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:o_meu_pendura/apoio.dart';
import 'package:o_meu_pendura/app_check_pendura.dart';
import 'package:o_meu_pendura/apoio_firebase.dart';

Future<SessaoServicos?> sessaoTeste() async =>
    const SessaoServicos(utilizadorId: 'ana', token: 'token-simulado');

MockClient clienteProtegido(
  Future<http.Response> Function(http.Request) commit,
) => MockClient((r) async {
  if (r.url.path.endsWith(':batchGet')) {
    final nome = (jsonDecode(r.body)['documents'] as List).single;
    return http.Response(
      jsonEncode([
        {'missing': nome, 'readTime': '2027-01-01T12:00:00Z'},
      ]),
      200,
    );
  }
  return commit(r);
});

void main() {
  const info = InformacoesApoio(
    versao: '1.0.0',
    compilacao: '1',
    plataforma: 'Web · Windows',
  );
  const pedido = MensagemApoio(
    id: 'ABCDEFGHIJKLMNOPQRST',
    assunto: AssuntoApoio.sugestao,
    mensagem: 'Sugestão para melhorar a aplicação.',
    email: '',
    informacoes: info,
  );
  ConfiguracaoEnvioApoio configuracao() => const ConfiguracaoEnvioApoio(
    projeto: 'demo-pendura',
    chavePublica: 'chave-publica-teste',
  );
  const opcoes = FirebaseOptions(
    apiKey: 'chave-publica-teste',
    appId: 'app-teste',
    messagingSenderId: 'remetente-teste',
    projectId: 'demo-pendura',
  );

  test('Mantém o projeto Firebase da app que já está inicializada', () {
    var consultouAlternativa = false;
    final config = configuracaoEnvioApoio(
      lerOpcoesInicializadas: () => opcoes,
      lerOpcoesDoProjeto: () {
        consultouAlternativa = true;
        return null;
      },
    );
    expect(config.projeto, 'demo-pendura');
    expect(config.chavePublica, 'chave-publica-teste');
    expect(consultouAlternativa, isFalse);
  });

  test(
    'Sem app inicializada, usa as opções reais sem exigir início de sessão',
    () {
      final config = configuracaoEnvioApoio(
        lerOpcoesInicializadas: () =>
            throw FirebaseException(plugin: 'core', code: 'no-app'),
        lerOpcoesDoProjeto: () => opcoes,
      );
      expect(config.projeto, 'demo-pendura');
      expect(config.chavePublica, 'chave-publica-teste');
    },
  );

  test('Configuração ausente não é apresentada como falha de Internet nem faz pedidos', () async {
    var criouCliente = false;
    final envio = EnvioApoioFirebase(
      obterSessao: sessaoTeste,
      obterConfiguracao: () => configuracaoEnvioApoio(
        lerOpcoesInicializadas: () =>
            throw FirebaseException(plugin: 'core', code: 'no-app'),
        lerOpcoesDoProjeto: () => null,
      ),
      criarCliente: () {
        criouCliente = true;
        throw StateError('Não devia tentar ligar.');
      },
    );
    await expectLater(
      envio.enviar(pedido),
      throwsA(
        isA<FalhaApoio>()
            .having(
              (f) => f.mensagem,
              'mensagem',
              contains('não está configurado'),
            )
            .having((f) => f.mensagem, 'mensagem', isNot(contains('Internet'))),
      ),
    );
    expect(criouCliente, isFalse);
  });

  test('Uma falha ao ler as opções é identificada como configuração', () async {
    final envio = EnvioApoioFirebase(
      obterSessao: sessaoTeste,
      obterConfiguracao: () => throw StateError('Falha a carregar opções.'),
    );
    await expectLater(
      envio.enviar(pedido),
      throwsA(
        isA<FalhaApoio>().having(
          (f) => f.mensagem,
          'mensagem',
          contains('carregar a configuração'),
        ),
      ),
    );
  });

  test('Falhas HTTP de ligação têm diagnóstico sem dados ou URL do pedido', () async {
    final diagnosticos = <String?>[];
    final imprimirAnterior = debugPrint;
    debugPrint = (String? texto, {int? wrapWidth}) => diagnosticos.add(texto);
    addTearDown(() => debugPrint = imprimirAnterior);
    final cliente = MockClient(
      (_) async => throw http.ClientException(
        'Falha privada em https://servico.example.invalid/?key=valor-do-pedido',
      ),
    );
    await expectLater(
      EnvioApoioFirebase(
        obterSessao: sessaoTeste,
        obterConfiguracao: configuracao,
        criarCliente: () => cliente,
      ).enviar(pedido),
      throwsA(
        isA<FalhaApoio>().having(
          (f) => f.mensagem,
          'mensagem',
          contains('contactar o serviço'),
        ),
      ),
    );
    expect(diagnosticos, ['[apoio] ligacao_bloqueada']);
  });

  test(
    'Um erro interno não é apresentado como falta de ligação à Internet',
    () async {
      final envio = EnvioApoioFirebase(
        obterSessao: sessaoTeste,
        obterConfiguracao: configuracao,
        criarCliente: () => throw StateError('Erro a criar o cliente.'),
      );
      await expectLater(
        envio.enviar(pedido),
        throwsA(
          isA<FalhaApoio>()
              .having(
                (f) => f.mensagem,
                'mensagem',
                contains('Ocorreu um erro'),
              )
              .having(
                (f) => f.mensagem,
                'mensagem',
                isNot(contains('Internet')),
              ),
        ),
      );
    },
  );

  test('Email é opcional e a mensagem tem comprimento limitado', () {
    expect(validarEmailApoio(''), isNull);
    expect(validarEmailApoio('teste@example.com'), isNull);
    expect(validarEmailApoio('sem-arroba'), isNotNull);
    expect(validarMensagemApoio('curta'), isNotNull);
    expect(validarMensagemApoio('Mensagem de teste válida.'), isNull);
    expect(validarMensagemApoio(List.filled(2001, 'a').join()), isNotNull);
  });

  test('Cria um ID reutilizável e limita o conteúdo aos campos de apoio', () {
    final mensagem = MensagemApoio.criar(
      assunto: AssuntoApoio.problema,
      mensagem: ' Uma mensagem de teste. ',
      email: ' teste@example.com ',
      informacoes: info,
    );
    expect(mensagem.id, matches(r'^[A-Za-z0-9]{20}$'));
    expect(mensagem.mensagem, 'Uma mensagem de teste.');
    expect(mensagem.email, 'teste@example.com');
    expect(mensagem.campos.keys.toSet(), {
      'categoria',
      'mensagem',
      'email',
      'versao',
      'compilacao',
      'plataforma',
    });
    expect(
      mensagem.corresponde(
        AssuntoApoio.problema,
        'Uma mensagem de teste.',
        'teste@example.com',
      ),
      isTrue,
    );
    expect(
      mensagem.corresponde(
        AssuntoApoio.opiniao,
        'Uma mensagem de teste.',
        'teste@example.com',
      ),
      isFalse,
    );
  });

  test(
    'Envia mensagem autenticada e quota num único commit com datas do servidor',
    () async {
      final cliente = clienteProtegido((request) async {
        expect(request.method, 'POST');
        expect(request.url.host, 'firestore.googleapis.com');
        expect(
          request.url.path,
          '/v1/projects/demo-pendura/databases/(default)/documents:commit',
        );
        expect(request.headers['Authorization'], 'Bearer token-simulado');
        final dados = jsonDecode(request.body) as Map<String, dynamic>;
        final writes = dados['writes'] as List;
        expect(writes, hasLength(2));
        final escrita = writes[0] as Map;
        expect(escrita['currentDocument'], {'exists': false});
        expect(escrita['update']['fields']['utilizadorId'], {
          'stringValue': 'ana',
        });
        expect(escrita['updateTransforms'], [
          {'fieldPath': 'criadoEm', 'setToServerValue': 'REQUEST_TIME'},
        ]);
        expect(writes[1]['update']['name'], endsWith('/apoio_limites/ana'));
        expect(writes[1]['currentDocument'], {'exists': false});
        return http.Response(
          jsonEncode({
            'commitTime': '2027-01-01T12:00:00Z',
            'writeResults': [{}, {}],
          }),
          200,
        );
      });
      await EnvioApoioFirebase(
        obterSessao: sessaoTeste,
        obterConfiguracao: configuracao,
        criarCliente: () => cliente,
      ).enviar(pedido);
    },
  );

  test(
    'Uma resposta 200 incompleta não é apresentada como envio confirmado',
    () async {
      final cliente = clienteProtegido((_) async => http.Response('{}', 200));
      await expectLater(
        EnvioApoioFirebase(
          obterSessao: sessaoTeste,
          obterConfiguracao: configuracao,
          criarCliente: () => cliente,
        ).enviar(pedido),
        throwsA(isA<FalhaApoio>()),
      );
    },
  );

  test('Repetir só confirma o mesmo conteúdo da própria conta', () async {
    var commitTentado = false;
    final cliente = MockClient((r) async {
      if (r.url.path.endsWith(':commit')) {
        commitTentado = true;
        return http.Response('{"error":{"status":"ALREADY_EXISTS"}}', 409);
      }
      final nome = (jsonDecode(r.body)['documents'] as List).single as String;
      if (commitTentado && nome.endsWith('/${pedido.id}')) {
        return http.Response(
          jsonEncode([
            {
              'found': {
                'name': nome,
                'fields': {
                  ...pedido.campos.map(
                    (k, v) => MapEntry(k, {'stringValue': v}),
                  ),
                  'utilizadorId': {'stringValue': 'ana'},
                  'edicao': {'stringValue': 'BETATESTER_V1'},
                  'criadoEm': {'timestampValue': '2027-01-01T12:00:00Z'},
                },
              },
              'readTime': '2027-01-01T12:00:00Z',
            },
          ]),
          200,
        );
      }
      return http.Response(
        jsonEncode([
          {'missing': nome, 'readTime': '2027-01-01T12:00:00Z'},
        ]),
        200,
      );
    });
    await EnvioApoioFirebase(
      obterSessao: sessaoTeste,
      obterConfiguracao: configuracao,
      criarCliente: () => cliente,
    ).enviar(pedido);
    expect(commitTentado, isTrue);
  });

  test(
    'Conflitos de outro tipo e permissões recusadas continuam a ser falhas',
    () async {
      for (final resposta in [
        http.Response(
          jsonEncode({
            'error': {'status': 'ABORTED'},
          }),
          409,
        ),
        http.Response(
          jsonEncode({
            'error': {'status': 'PERMISSION_DENIED'},
          }),
          403,
        ),
      ]) {
        final cliente = clienteProtegido((_) async => resposta);
        await expectLater(
          EnvioApoioFirebase(
            obterSessao: sessaoTeste,
            obterConfiguracao: configuracao,
            criarCliente: () => cliente,
          ).enviar(pedido),
          throwsA(isA<FalhaApoio>()),
        );
      }
    },
  );

  test('Quota excedida devolve uma mensagem para tentar mais tarde', () async {
    final cliente = clienteProtegido(
      (_) async => http.Response(
        jsonEncode({
          'error': {'status': 'RESOURCE_EXHAUSTED'},
        }),
        429,
      ),
    );
    await expectLater(
      EnvioApoioFirebase(
        obterSessao: sessaoTeste,
        obterConfiguracao: configuracao,
        criarCliente: () => cliente,
      ).enviar(pedido),
      throwsA(
        isA<FalhaApoio>().having(
          (f) => f.mensagem,
          'mensagem',
          contains('mais tarde'),
        ),
      ),
    );
  });
  test(
    'Sem conta não faz pedidos e permite copiar a mensagem para email',
    () async {
      var criouCliente = false;
      final envio = EnvioApoioFirebase(
        obterConfiguracao: configuracao,
        obterSessao: () async => null,
        criarCliente: () {
          criouCliente = true;
          throw StateError('Não deve criar.');
        },
      );
      await expectLater(
        envio.enviar(pedido),
        throwsA(
          isA<FalhaApoio>().having(
            (f) => f.mensagem,
            'mensagem',
            contains('Entra na conta'),
          ),
        ),
      );
      expect(criouCliente, isFalse);
    },
  );
  test('Troca de UID antes do commit não envia com a conta seguinte', () async {
    var sessoes = 0, commits = 0;
    final cliente = clienteProtegido((_) async {
      commits++;
      return http.Response('{}', 200);
    });
    final envio = EnvioApoioFirebase(
      obterConfiguracao: configuracao,
      obterSessao: () async => SessaoServicos(
        utilizadorId: ++sessoes == 1 ? 'ana' : 'bruno',
        token: 'teste',
      ),
      criarCliente: () => cliente,
    );
    await expectLater(envio.enviar(pedido), throwsA(isA<FalhaApoio>()));
    expect(commits, 0);
  });
  test('Envia o token App Check também nos pedidos REST', () async {
    final cliente = clienteProtegido((r) async {
      expect(r.headers['X-Firebase-AppCheck'], 'atestado-simulado');
      return http.Response(
        '{"commitTime":"2027-01-01T12:00:00Z","writeResults":[{},{}]}',
        200,
      );
    });
    await EnvioApoioFirebase(
      obterConfiguracao: configuracao,
      obterSessao: sessaoTeste,
      criarCliente: () => cliente,
      cabecalhosProtecao: () async => {
        'X-Firebase-AppCheck': 'atestado-simulado',
      },
    ).enviar(pedido);
  });
  test(
    'App Check pendente impede o envio sem erro falso de Internet',
    () async {
      final envio = EnvioApoioFirebase(
        obterConfiguracao: configuracao,
        obterSessao: sessaoTeste,
        cabecalhosProtecao: () async => throw const FalhaAppCheck(),
      );
      await expectLater(
        envio.enviar(pedido),
        throwsA(
          isA<FalhaApoio>()
              .having((e) => e.mensagem, 'mensagem', contains('verificar'))
              .having(
                (e) => e.mensagem,
                'mensagem',
                isNot(contains('Internet')),
              ),
        ),
      );
    },
  );
}
