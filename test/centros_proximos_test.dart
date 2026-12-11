import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';

import 'package:o_meu_pendura/centros_inspecao.dart';
import 'package:o_meu_pendura/centros_proximos.dart';
import 'package:o_meu_pendura/dados_centros_inspecao.dart';
import 'package:o_meu_pendura/inspecao.dart';

const _centros = <Map<String, Object>>[
  {'id': 'node/2', 'nome': 'Centro mais longe', 'lat': 38.9, 'lon': -9.1},
  {'id': 'node/1', 'nome': 'Centro mais perto', 'lat': 38.701, 'lon': -9.1},
  {'id': 'node/3', 'nome': 'Centro fora do raio', 'lat': 41.0, 'lon': -8.0},
];

http.Response _respostaPostal({String codigo = '1000-001', Object? centro}) {
  return http.Response(
    jsonEncode({
      'CP': codigo,
      'Localidade': 'Lisboa',
      'centro': centro ?? [38.7, -9.1],
    }),
    200,
    headers: {'content-type': 'application/json; charset=utf-8'},
  );
}

ResultadoCentrosProximos _resultado({bool vazio = false}) {
  return ResultadoCentrosProximos(
    codigoPostal: '1000-001',
    localidade: 'Lisboa',
    latitude: 38.7,
    longitude: -9.1,
    centros: vazio
        ? const []
        : const [
            CentroProximo(
              id: 'node/1',
              nome: 'Centro mais perto',
              latitude: 38.701,
              longitude: -9.1,
              distanciaKm: 0.111,
            ),
            CentroProximo(
              id: 'node/2',
              nome: 'Centro mais longe',
              latitude: 38.9,
              longitude: -9.1,
              distanciaKm: 22.2,
            ),
          ],
  );
}

Future<void> _mostrar(
  WidgetTester tester, {
  required Future<ResultadoCentrosProximos> Function(String) pesquisar,
  required Future<bool> Function(Uri) abrir,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showDialog<void>(
              context: context,
              barrierDismissible: false,
              builder: (_) => CentrosInspecaoDialog(
                nomeVeiculo: 'Automóvel de teste',
                abrirPagina: abrir,
                pesquisarCodigoPostal: pesquisar,
              ),
            ),
            child: const Text('Abrir centros'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir centros'));
  await tester.pumpAndSettle();
}

Future<void> _pesquisar(WidgetTester tester, String codigo) async {
  await tester.enterText(
    find.byKey(const ValueKey('localidadeInspecao')),
    codigo,
  );
  await tester.tap(find.byKey(const ValueKey('procurarCentrosInspecao')));
  await tester.pumpAndSettle();
}

void main() {
  test('Aceita os sete dígitos e rejeita códigos postais incompletos', () {
    expect(normalizarCodigoPostal(' 1000-001 '), '1000-001');
    expect(normalizarCodigoPostal('1000001'), '1000-001');
    expect(normalizarCodigoPostal('1000 - 001'), '1000-001');
    expect(normalizarCodigoPostal('1000'), isNull);
    expect(normalizarCodigoPostal('1000-01'), isNull);
    expect(normalizarCodigoPostal('Lisboa'), isNull);
    expect(pareceCodigoPostal('1000'), isTrue);
    expect(pareceCodigoPostal('Lisboa'), isFalse);
  });

  test(
    'Calcula distância em linha reta sem depender da ordem dos resultados',
    () {
      expect(distanciaEmKm(38.7, -9.1, 38.7, -9.1), 0);
      expect(distanciaEmKm(0, 0, 1, 0), closeTo(111.195, 0.01));
      expect(
        distanciaEmKm(38.7, -9.1, 38.8, -9.2),
        closeTo(distanciaEmKm(38.8, -9.2, 38.7, -9.1), 0.00001),
      );
    },
  );

  test(
    'Ordena pelo ponto do código postal e exclui centros além dos 50 km',
    () async {
      final servico = CentrosProximosService(
        centros: _centros,
        cliente: MockClient((pedido) async {
          expect(pedido.url.toString(), 'https://json.geoapi.pt/cp/1000-001');
          return _respostaPostal();
        }),
      );
      final resultado = await servico.pesquisar('1000001');
      expect(resultado.centros.map((c) => c.id), ['node/1', 'node/2']);
      expect(resultado.centros[0].distanciaKm, lessThan(1));
      expect(resultado.centros[1].distanciaKm, greaterThan(20));
      expect(resultado.latitude, 38.7);
      expect(resultado.longitude, -9.1);
    },
  );

  test('O código postal incompleto não faz pedidos à rede', () async {
    var pedidos = 0;
    final servico = CentrosProximosService(
      cliente: MockClient((_) async {
        pedidos++;
        return _respostaPostal();
      }),
    );
    await expectLater(
      servico.pesquisar('1000'),
      throwsA(isA<FalhaPesquisaCentros>()),
    );
    expect(pedidos, 0);
  });

  test('Trata um código postal inexistente', () async {
    final servico = CentrosProximosService(
      cliente: MockClient((_) async => http.Response('{}', 404)),
    );
    await expectLater(
      servico.pesquisar('1000-001'),
      throwsA(
        isA<FalhaPesquisaCentros>().having(
          (erro) => erro.mensagem,
          'mensagem',
          contains('Código postal não encontrado'),
        ),
      ),
    );
  });

  test('Rejeita uma resposta correspondente a outro código postal', () async {
    final servico = CentrosProximosService(
      cliente: MockClient((_) async => _respostaPostal(codigo: '2000-001')),
    );
    await expectLater(
      servico.pesquisar('1000-001'),
      throwsA(isA<FalhaPesquisaCentros>()),
    );
  });

  test(
    'Rejeita coordenadas inválidas em vez de usar outra localização',
    () async {
      final servico = CentrosProximosService(
        cliente: MockClient((_) async => _respostaPostal(centro: [0, 0])),
      );
      await expectLater(
        servico.pesquisar('1000-001'),
        throwsA(isA<FalhaPesquisaCentros>()),
      );
    },
  );

  test('Reutiliza a localização para evitar pedidos repetidos', () async {
    var pedidos = 0;
    final servico = CentrosProximosService(
      centros: _centros,
      cliente: MockClient((_) async {
        pedidos++;
        return _respostaPostal();
      }),
    );
    final primeiro = await servico.pesquisar('1000-001');
    final segundo = await servico.pesquisar('1000001');
    expect(identical(primeiro, segundo), isTrue);
    expect(pedidos, 1);
  });

  test(
    'Limita a apresentação aos dez centros mais próximos da lista',
    () async {
      final centros = <Map<String, Object>>[
        for (var i = 15; i >= 1; i--)
          {
            'id': 'node/$i',
            'nome': 'Centro $i',
            'lat': 38.7 + i * 0.001,
            'lon': -9.1,
          },
      ];
      final servico = CentrosProximosService(
        centros: centros,
        cliente: MockClient((_) async => _respostaPostal()),
      );
      final resultado = await servico.pesquisar('1000-001');
      expect(resultado.centros, hasLength(10));
      expect(resultado.centros.first.id, 'node/1');
      expect(resultado.centros.last.id, 'node/10');
    },
  );

  test('A lista contém referências válidas e inclui os arquipélagos', () {
    final ids = <String>{};
    for (final centro in dadosCentrosInspecao) {
      expect(centro['id'], matches(r'^(node|way|relation)/\d+$'));
      expect(ids.add(centro['id'] as String), isTrue);
      expect(centro['nome'], isNotEmpty);
      expect((centro['lat'] as num).isFinite, isTrue);
      expect((centro['lon'] as num).isFinite, isTrue);
    }
    expect(dadosCentrosInspecao.any((c) => (c['lat'] as num) < 36), isTrue);
    expect(dadosCentrosInspecao.any((c) => (c['lon'] as num) < -20), isTrue);
  });

  testWidgets('O código postal apresenta a lista na app sem abrir o Maps', (
    tester,
  ) async {
    String? pedido;
    var aberturas = 0;
    await _mostrar(
      tester,
      pesquisar: (codigo) async {
        pedido = codigo;
        return _resultado();
      },
      abrir: (_) async {
        aberturas++;
        return true;
      },
    );
    await _pesquisar(tester, '1000001');
    expect(pedido, '1000-001');
    expect(aberturas, 0);
    final perto = find.byKey(const ValueKey('centro_node/1'));
    final longe = find.byKey(const ValueKey('centro_node/2'));
    expect(tester.getTopLeft(perto).dy, lessThan(tester.getTopLeft(longe).dy));
    expect(find.text('0,1 km em linha reta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('O formulário pede o código completo antes de pesquisar', (
    tester,
  ) async {
    var pedidos = 0;
    await _mostrar(
      tester,
      pesquisar: (_) async {
        pedidos++;
        return _resultado();
      },
      abrir: (_) async => true,
    );
    await _pesquisar(tester, '1000');
    expect(pedidos, 0);
    expect(
      find.textContaining('Introduz o código postal completo'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite usar o Maps se a localização postal falhar', (
    tester,
  ) async {
    Uri? aberto;
    await _mostrar(
      tester,
      pesquisar: (_) async {
        throw const FalhaPesquisaCentros('Localização indisponível.');
      },
      abrir: (endereco) async {
        aberto = endereco;
        return true;
      },
    );
    await _pesquisar(tester, '1000-001');
    expect(find.text('Localização indisponível.'), findsOneWidget);
    expect(aberto, isNull);
    final alternativa = find.byKey(const ValueKey('alternativaMapsInspecao'));
    await tester.ensureVisible(alternativa);
    await tester.tap(alternativa);
    await tester.pumpAndSettle();
    expect(aberto, criarPesquisaCentros('1000-001'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Alterar a zona retira resultados da pesquisa anterior', (
    tester,
  ) async {
    await _mostrar(
      tester,
      pesquisar: (_) async => _resultado(),
      abrir: (_) async => true,
    );
    await _pesquisar(tester, '1000-001');
    expect(find.text('Centro mais perto'), findsOneWidget);
    final campo = find.byKey(const ValueKey('localidadeInspecao'));
    await tester.ensureVisible(campo);
    await tester.enterText(campo, '2000-001');
    await tester.pumpAndSettle();
    expect(find.text('Centro mais perto'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('É possível fechar enquanto a localização está a carregar', (
    tester,
  ) async {
    final conclusao = Completer<ResultadoCentrosProximos>();
    await _mostrar(
      tester,
      pesquisar: (_) => conclusao.future,
      abrir: (_) async => true,
    );
    await tester.enterText(
      find.byKey(const ValueKey('localidadeInspecao')),
      '1000-001',
    );
    await tester.tap(find.byKey(const ValueKey('procurarCentrosInspecao')));
    await tester.pump();
    expect(find.text('A localizar o código postal…'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.byType(CentrosInspecaoDialog), findsNothing);
    conclusao.complete(_resultado());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('O percurso usa o ponto do código postal e o centro escolhido', (
    tester,
  ) async {
    Uri? aberto;
    await _mostrar(
      tester,
      pesquisar: (_) async => _resultado(),
      abrir: (endereco) async {
        aberto = endereco;
        return true;
      },
    );
    await _pesquisar(tester, '1000-001');
    final percurso = find.byKey(const ValueKey('percurso_node/1'));
    await tester.ensureVisible(percurso);
    await tester.tap(percurso);
    await tester.pumpAndSettle();
    expect(aberto!.queryParameters['origin'], '38.7,-9.1');
    expect(aberto!.queryParameters['destination'], '38.701,-9.1');
    expect(aberto!.queryParameters['travelmode'], 'driving');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Uma lista vazia não afirma que não há outros centros na zona', (
    tester,
  ) async {
    await _mostrar(
      tester,
      pesquisar: (_) async => _resultado(vazio: true),
      abrir: (_) async => true,
    );
    await _pesquisar(tester, '1000-001');
    expect(
      find.textContaining('Não existem centros nesta lista até 50 km'),
      findsOneWidget,
    );
    expect(find.text('© OpenStreetMap contributors · ODbL'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('alternativaMapsInspecao')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
