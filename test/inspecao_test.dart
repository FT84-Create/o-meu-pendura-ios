import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:o_meu_pendura/centros_inspecao.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/inspecao.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';

final _hoje = DateTime(2026, 11, 18);

Future<void> _mostrarCentros(
  WidgetTester tester, {
  required Future<bool> Function(Uri) abrirPagina,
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
                abrirPagina: abrirPagina,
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

Future<void> _tocar(WidgetTester tester, String chave) async {
  final botao = find.byKey(ValueKey(chave));
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
}

Future<void> _mostrarSugestao(
  WidgetTester tester,
  TipoVeiculo? tipo, {
  VoidCallback? onProcurar,
  VoidCallback? onEditar,
}) async {
  final data = _hoje.add(const Duration(days: 30));
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SugestaoInspecao(
          veiculo: Veiculo(
            nome: 'Veículo de teste',
            matricula: '',
            tipo: tipo,
            proximaInspecao: data,
          ),
          aviso: AvisoInspecao.paraData(data, hoje: _hoje)!,
          onProcurar: onProcurar,
          onEditar: onEditar,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? textoCopiado;

  setUp(() {
    textoCopiado = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            textoCopiado = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('Avisa nos últimos 30 dias e mantém datas ultrapassadas visíveis', () {
    expect(AvisoInspecao.paraData(null, hoje: _hoje), isNull);
    expect(
      AvisoInspecao.paraData(_hoje.add(const Duration(days: 31)), hoje: _hoje),
      isNull,
    );
    for (final dias in [30, 1, 0, -1, -60]) {
      final data = _hoje.add(Duration(days: dias));
      expect(AvisoInspecao.paraData(data, hoje: _hoje)!.dias, dias);
    }
  });

  test('Compara dias de calendário mesmo junto à meia-noite', () {
    final aviso = AvisoInspecao.paraData(
      DateTime(2026, 3, 29),
      hoje: DateTime(2026, 3, 28, 23, 59),
    );
    expect(aviso!.dias, 1);
    expect(
      AvisoInspecao.paraData(
        DateTime(2027, 1, 1),
        hoje: DateTime(2026, 12, 31, 23, 59),
      )!.dias,
      1,
    );
    expect(
      AvisoInspecao.paraData(
        DateTime(2028, 3, 1),
        hoje: DateTime(2028, 2, 28),
      )!.dias,
      2,
    );
  });

  test('Distingue a inspeção de hoje, de amanhã e a data ultrapassada', () {
    expect(
      AvisoInspecao.paraData(_hoje, hoje: _hoje)!.mensagem,
      'Inspeção prevista para hoje',
    );
    expect(
      AvisoInspecao.paraData(
        _hoje.add(const Duration(days: 1)),
        hoje: _hoje,
      )!.mensagem,
      'Inspeção dentro de 1 dia',
    );
    expect(
      AvisoInspecao.paraData(
        _hoje.subtract(const Duration(days: 1)),
        hoje: _hoje,
      )!.mensagem,
      'Data de inspeção ultrapassada há 1 dia',
    );
  });

  test('Pesquisa sem localidade pede centros perto do utilizador', () {
    final endereco = criarPesquisaCentros('   ');
    expect(endereco.scheme, 'https');
    expect(endereco.host, 'www.google.com');
    expect(endereco.path, '/maps/search/');
    expect(endereco.queryParameters['api'], '1');
    expect(endereco.queryParameters['query'], contains('perto de mim'));
  });

  test(
    'Codifica acentos e símbolos na localidade sem criar parâmetros extra',
    () {
      final endereco = criarPesquisaCentros('  São  João & 1000-001  ');
      final reparado = Uri.parse(endereco.toString());
      expect(reparado.queryParameters.keys.toSet(), {'api', 'query'});
      expect(
        reparado.queryParameters['query'],
        'centros de inspeção automóvel em São João & 1000-001, Portugal',
      );
    },
  );

  testWidgets('O aviso de automóvel oferece pesquisa de centros', (
    tester,
  ) async {
    var pesquisas = 0;
    await _mostrarSugestao(
      tester,
      TipoVeiculo.automovel,
      onProcurar: () => pesquisas++,
    );
    expect(find.text('Inspeção dentro de 30 dias'), findsOneWidget);
    await tester.tap(find.text('Procurar centros próximos'));
    expect(pesquisas, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('O veículo antigo pede o tipo antes de sugerir centros', (
    tester,
  ) async {
    var edicoes = 0;
    await _mostrarSugestao(tester, null, onEditar: () => edicoes++);
    expect(find.text('Procurar centros próximos'), findsNothing);
    await tester.tap(find.text('Definir tipo de veículo'));
    expect(edicoes, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Evita sugerir centros automóveis para barco e bicicleta', (
    tester,
  ) async {
    for (final tipo in [
      TipoVeiculo.barco,
      TipoVeiculo.bicicleta,
      TipoVeiculo.outro,
    ]) {
      await _mostrarSugestao(tester, tipo);
      expect(find.text('Inspeção dentro de 30 dias'), findsOneWidget);
      expect(find.text('Procurar centros próximos'), findsNothing);
      expect(find.text('Definir tipo de veículo'), findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Abre uma pesquisa por localidade apenas após o clique', (
    tester,
  ) async {
    final abertos = <Uri>[];
    await _mostrarCentros(
      tester,
      abrirPagina: (endereco) async {
        abertos.add(endereco);
        return true;
      },
    );
    expect(abertos, isEmpty);
    expect(find.text('Marcar inspeção'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('localidadeInspecao')),
      'Coimbra',
    );
    await _tocar(tester, 'procurarCentrosInspecao');
    expect(abertos, [criarPesquisaCentros('Coimbra')]);
    expect(
      find.textContaining('O centro confirma o dia e a hora.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Abre a pesquisa próxima quando a localidade fica vazia', (
    tester,
  ) async {
    Uri? aberto;
    await _mostrarCentros(
      tester,
      abrirPagina: (endereco) async {
        aberto = endereco;
        return true;
      },
    );
    await _tocar(tester, 'procurarCentrosInspecao');
    expect(aberto, criarPesquisaCentros(''));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite consultar a página oficial de centros do IMT', (
    tester,
  ) async {
    Uri? aberto;
    await _mostrarCentros(
      tester,
      abrirPagina: (endereco) async {
        aberto = endereco;
        return true;
      },
    );
    await _tocar(tester, 'consultarCentrosImt');
    expect(aberto, Uri.parse(enderecoCentrosImt));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Preserva a localidade após uma falha e permite copiar e repetir',
    (tester) async {
      var tentativas = 0;
      await _mostrarCentros(tester, abrirPagina: (_) async => ++tentativas > 1);
      await tester.enterText(
        find.byKey(const ValueKey('localidadeInspecao')),
        'Lisboa',
      );
      await _tocar(tester, 'procurarCentrosInspecao');
      expect(
        find.textContaining('Não foi possível abrir a página.'),
        findsOneWidget,
      );
      await _tocar(tester, 'copiarPesquisaInspecao');
      expect(textoCopiado, criarPesquisaCentros('Lisboa').toString());

      await _tocar(tester, 'procurarCentrosInspecao');
      expect(tentativas, 2);
      expect(
        find.textContaining('Não foi possível abrir a página.'),
        findsNothing,
      );
      final campo = tester.widget<TextField>(
        find.byKey(const ValueKey('localidadeInspecao')),
      );
      expect(campo.controller!.text, 'Lisboa');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Bloqueia ações repetidas durante a abertura da pesquisa', (
    tester,
  ) async {
    final conclusao = Completer<bool>();
    var aberturas = 0;
    await _mostrarCentros(
      tester,
      abrirPagina: (_) {
        aberturas++;
        return conclusao.future;
      },
    );
    final abrir = find.byKey(const ValueKey('procurarCentrosInspecao'));
    await tester.tap(abrir);
    await tester.pump();
    expect(tester.widget<FilledButton>(abrir).onPressed, isNull);
    expect(
      tester
          .widget<TextField>(find.byKey(const ValueKey('localidadeInspecao')))
          .enabled,
      isFalse,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Fechar'))
          .onPressed,
      isNull,
    );
    await tester.tap(abrir);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(aberturas, 1);
    expect(find.byType(CentrosInspecaoDialog), findsOneWidget);

    conclusao.complete(true);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(abrir).onPressed, isNotNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite iniciar a pesquisa pela tecla de pesquisa', (
    tester,
  ) async {
    Uri? aberto;
    await _mostrarCentros(
      tester,
      abrirPagina: (endereco) async {
        aberto = endereco;
        return true;
      },
    );
    await tester.enterText(
      find.byKey(const ValueKey('localidadeInspecao')),
      'Porto',
    );
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(aberto, criarPesquisaCentros('Porto'));
    expect(tester.takeException(), isNull);
  });
}
