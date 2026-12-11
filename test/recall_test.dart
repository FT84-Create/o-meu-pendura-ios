import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:o_meu_pendura/consulta_recalls.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';

Future<void> _mostrarConsulta(
  WidgetTester tester,
  Veiculo veiculo, {
  Future<bool> Function(Uri)? abrirPagina,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => FilledButton(
            onPressed: () => showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (_) => ConsultaRecallsDialog(
                veiculo: veiculo,
                abrirPagina: abrirPagina ?? ((_) async => true),
              ),
            ),
            child: const Text('Abrir consulta'),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Abrir consulta'));
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, String chave) async {
  final botao = find.byKey(ValueKey(chave));
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  String? textoCopiado;
  bool falharCopia = false;

  setUp(() {
    textoCopiado = null;
    falharCopia = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            if (falharCopia) {
              throw PlatformException(code: 'clipboard_indisponivel');
            }
            textoCopiado = (call.arguments as Map)['text'] as String;
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  testWidgets('Copia o VIN e abre o portal sem enviar identificadores no URL', (
    tester,
  ) async {
    final enderecos = <Uri>[];
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
        numeroIdentificacao: '  ABC12345678901234  ',
      ),
      abrirPagina: (endereco) async {
        enderecos.add(endereco);
        return true;
      },
    );
    expect(enderecos, isEmpty);

    await _tocar(tester, 'copiarIdentificacaoRecall');
    expect(textoCopiado, 'ABC12345678901234');
    expect(find.text('Identificação copiada.'), findsOneWidget);
    expect(enderecos, isEmpty);

    await _tocar(tester, 'abrirPortalRecall');
    expect(enderecos, [Uri.parse(enderecoRecallsAcap)]);
    expect(enderecos.single.hasQuery, isFalse);
    expect(
      find.textContaining('Consulta o resultado no site da ACAP.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite consultar apenas com matrícula', (tester) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Moto de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.moto,
      ),
    );
    expect(
      find.byKey(const ValueKey('copiarIdentificacaoRecall')),
      findsNothing,
    );
    expect(find.byKey(const ValueKey('abrirPortalRecall')), findsOneWidget);
    await _tocar(tester, 'copiarMatriculaRecall');
    expect(textoCopiado, 'AA-00-BB');
    expect(find.text('Matrícula copiada.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pede identificação em falta e permite editar', (tester) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel sem identificação',
        matricula: '',
        tipo: TipoVeiculo.automovel,
      ),
    );
    expect(
      find.text(
        'Adiciona o VIN ou a matrícula em Editar para preparar a consulta.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('abrirPortalRecall')), findsNothing);
    expect(find.text('Editar veículo'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pede o tipo antes de escolher uma consulta', (tester) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(nome: 'Veículo antigo', matricula: 'AA-00-BB'),
    );
    expect(
      find.textContaining('Define o tipo de veículo em Editar'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('abrirPortalRecall')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Orienta os barcos para o fabricante e permite copiar o casco', (
    tester,
  ) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Barco de teste',
        matricula: '',
        tipo: TipoVeiculo.barco,
        numeroIdentificacao: 'PT-CASCO-001',
      ),
    );
    expect(
      find.textContaining('consulta as campanhas de recolha diretamente'),
      findsOneWidget,
    );
    expect(find.text('N.º do casco · PT-CASCO-001'), findsOneWidget);
    expect(find.byKey(const ValueKey('abrirPortalRecall')), findsNothing);
    await _tocar(tester, 'copiarIdentificacaoRecall');
    expect(textoCopiado, 'PT-CASCO-001');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite repetir a abertura após uma falha', (tester) async {
    var tentativas = 0;
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
      ),
      abrirPagina: (_) async => ++tentativas > 1,
    );
    await _tocar(tester, 'abrirPortalRecall');
    expect(tentativas, 1);
    expect(
      find.textContaining('Não foi possível abrir o portal.'),
      findsOneWidget,
    );

    await _tocar(tester, 'abrirPortalRecall');
    expect(tentativas, 2);
    expect(
      find.textContaining('Não foi possível abrir o portal.'),
      findsNothing,
    );
    expect(
      find.textContaining('Consulta o resultado no site da ACAP.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Trata exceções de abertura e permite copiar o endereço', (
    tester,
  ) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
      ),
      abrirPagina: (_) async => throw StateError('Navegador indisponível'),
    );
    await _tocar(tester, 'abrirPortalRecall');
    expect(
      find.textContaining('Não foi possível abrir o portal.'),
      findsOneWidget,
    );
    await _tocar(tester, 'copiarEnderecoRecall');
    expect(textoCopiado, enderecoRecallsAcap);
    expect(find.text('Endereço copiado.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bloqueia ações repetidas enquanto abre o portal', (
    tester,
  ) async {
    final conclusao = Completer<bool>();
    var aberturas = 0;
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
      ),
      abrirPagina: (_) {
        aberturas++;
        return conclusao.future;
      },
    );
    final abrir = find.byKey(const ValueKey('abrirPortalRecall'));
    await tester.tap(abrir);
    await tester.pump();

    expect(tester.widget<FilledButton>(abrir).onPressed, isNull);
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Fechar'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'Editar veículo'))
          .onPressed,
      isNull,
    );
    await tester.tap(abrir);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(aberturas, 1);
    expect(find.byType(ConsultaRecallsDialog), findsOneWidget);

    conclusao.complete(true);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(abrir).onPressed, isNotNull);
    expect(aberturas, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite repetir uma cópia que falhou', (tester) async {
    await _mostrarConsulta(
      tester,
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
      ),
    );
    falharCopia = true;
    await _tocar(tester, 'copiarMatriculaRecall');
    expect(find.textContaining('Não foi possível copiar.'), findsOneWidget);
    expect(textoCopiado, isNull);

    falharCopia = false;
    await _tocar(tester, 'copiarMatriculaRecall');
    expect(textoCopiado, 'AA-00-BB');
    expect(find.text('Matrícula copiada.'), findsOneWidget);
    expect(find.textContaining('Não foi possível copiar.'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
