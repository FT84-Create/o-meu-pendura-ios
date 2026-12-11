import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/ficheiro_relatorio.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/relatorio_veiculo.dart';
import 'package:o_meu_pendura/relatorio_veiculo_page.dart';
import 'package:o_meu_pendura/relatorio_veiculo_pdf.dart';
import 'package:o_meu_pendura/servico_relatorio.dart';

void main() {
  final hoje = DateTime(2030, 3, 30);
  const veiculo = Veiculo(
    nome: 'BMW 318d',
    matricula: 'AA-00-BB',
    numeroIdentificacao: 'WBA12345678901234',
  );
  RelatorioPdf pdf() => RelatorioPdf(
    nome: 'relatorio_teste.pdf',
    bytes: Uint8List.fromList(utf8.encode('%PDF-1.5\n%%EOF')),
  );
  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  void ecran(WidgetTester tester, {Size tamanho = const Size(1000, 1800)}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tamanho;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tocar(WidgetTester tester, String chave) async {
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(
    WidgetTester tester, {
    GerarRelatorioVeiculo? gerar,
    GuardarRelatorioPdf? guardar,
    PartilharRelatorioPdf? partilhar,
  }) async {
    ecran(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: RelatorioVeiculoPage(
          veiculo: veiculo,
          agora: () => hoje,
          permitirPartilha: partilhar != null,
          gerar: gerar ?? ((_, _, _) async => pdf()),
          guardar:
              guardar ?? ((_, _) async => ResultadoGuardarRelatorio.guardado),
          partilhar: partilhar ?? ((_, _, _) async => false),
          preVisualizar: (relatorio) =>
              Center(child: Text('Pré-visualização de ${relatorio.nome}')),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test(
    'O visualizador recebe uma cópia independente dos bytes do relatório',
    () {
      final relatorio = pdf();
      final visualizador = preVisualizarRelatorio(relatorio) as PdfViewer;
      final referencia = visualizador.documentRef as PdfDocumentRefData;
      expect(referencia.data, relatorio.bytes);
      expect(identical(referencia.data, relatorio.bytes), isFalse);
      referencia.data[0] = 0;
      expect(relatorio.bytes[0], 37);
      final outro = preVisualizarRelatorio(pdf()) as PdfViewer;
      expect(
        outro.documentRef.key.sourceName,
        isNot(visualizador.documentRef.key.sourceName),
      );
    },
  );

  testWidgets(
    'O erro do leitor permite voltar sem overflow com texto aumentado',
    (tester) async {
      ecran(tester, tamanho: const Size(320, 480));
      final visualizador = preVisualizarRelatorio(pdf()) as PdfViewer;
      for (final brilho in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brilho),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => Scaffold(
                        body: Builder(
                          builder: (context) =>
                              visualizador.params.errorBannerBuilder!(
                                context,
                                StateError('FPDF_ERR_FORMAT (3)'),
                                StackTrace.current,
                                visualizador.documentRef,
                              ),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Abrir'));
        await tester.pumpAndSettle();
        expect(
          find.text('Não foi possível apresentar a pré-visualização.'),
          findsOneWidget,
        );
        expect(find.textContaining('FPDF_ERR_FORMAT'), findsNothing);
        expect(tester.takeException(), isNull);
        final voltar = find.text('Voltar ao relatório');
        await tester.ensureVisible(voltar);
        await tester.tap(voltar);
        await tester.pumpAndSettle();
        expect(find.text('Abrir'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('A ficha do veículo abre o relatório com o veículo correto', (
    tester,
  ) async {
    ecran(tester);
    await GaragemStorage().guardar([veiculo]);
    await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
    await tester.pumpAndSettle();
    await tester.tap(find.text('BMW 318d'));
    await tester.pumpAndSettle();
    final botao = find.byKey(const ValueKey('fichaRelatorio'));
    await tester.scrollUntilVisible(
      botao,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(find.byType(RelatorioVeiculoPage), findsOneWidget);
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('AA-00-BB'), findsOneWidget);
  });

  testWidgets('Gera, pré-visualiza e guarda os mesmos bytes', (tester) async {
    String? guardado;
    Uint8List? bytes;
    await abrir(
      tester,
      guardar: (nome, dados) async {
        guardado = nome;
        bytes = dados;
        return ResultadoGuardarRelatorio.guardado;
      },
    );
    await tocar(tester, 'gerarRelatorio');
    await tocar(tester, 'verRelatorio');
    expect(
      find.text('Pré-visualização de relatorio_teste.pdf'),
      findsOneWidget,
    );
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tocar(tester, 'guardarRelatorio');
    expect(guardado, 'relatorio_teste.pdf');
    expect(bytes, pdf().bytes);
    expect(find.text('Relatório guardado no local escolhido.'), findsOneWidget);
  });

  testWidgets('Aplica o ano atual e as opções escolhidas na geração', (
    tester,
  ) async {
    OpcoesRelatorioVeiculo? recebidas;
    await abrir(
      tester,
      gerar: (_, opcoes, _) async {
        recebidas = opcoes;
        return pdf();
      },
    );
    await tocar(tester, 'periodoRelatorio');
    await tester.tap(find.text('Este ano').last);
    await tester.pumpAndSettle();
    await tocar(tester, 'identificacaoRelatorio');
    await tocar(tester, 'observacoesRelatorio');
    await tocar(tester, 'despesasRelatorio');
    await tocar(tester, 'gerarRelatorio');
    expect(recebidas!.desde, DateTime(2030, 1, 1));
    expect(recebidas!.ate, DateTime(2030, 12, 31));
    expect(recebidas!.incluirIdentificacao, isTrue);
    expect(recebidas!.incluirObservacoes, isTrue);
    expect(recebidas!.incluirDespesas, isFalse);
  });

  testWidgets('Recusa datas invertidas antes de chamar o gerador', (
    tester,
  ) async {
    var chamadas = 0;
    await abrir(
      tester,
      gerar: (_, _, _) async {
        chamadas++;
        return pdf();
      },
    );
    await tocar(tester, 'periodoRelatorio');
    await tester.tap(find.text('Escolher datas').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('desdeRelatorio')),
      '01/04/2030',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ateRelatorio')),
      '01/03/2030',
    );
    await tocar(tester, 'gerarRelatorio');
    expect(chamadas, 0);
    expect(
      find.text('A data inicial deve ser anterior ou igual à data final.'),
      findsOneWidget,
    );
  });

  testWidgets(
    'Mudar opções invalida o PDF anterior antes de uma nova exportação',
    (tester) async {
      await abrir(tester);
      await tocar(tester, 'gerarRelatorio');
      expect(find.byKey(const ValueKey('guardarRelatorio')), findsOneWidget);
      await tocar(tester, 'despesasRelatorio');
      expect(find.byKey(const ValueKey('guardarRelatorio')), findsNothing);
      expect(find.byKey(const ValueKey('verRelatorio')), findsNothing);
    },
  );

  testWidgets('Uma transferência no navegador não é anunciada como cancelada', (
    tester,
  ) async {
    await abrir(
      tester,
      guardar: (_, _) async => ResultadoGuardarRelatorio.transferenciaIniciada,
    );
    await tocar(tester, 'gerarRelatorio');
    await tocar(tester, 'guardarRelatorio');
    expect(
      find.textContaining('Transferência do PDF iniciada.'),
      findsOneWidget,
    );
    expect(find.text('Gravação cancelada.'), findsNothing);
  });

  testWidgets('Cancelar a gravação permite tentar de novo com o mesmo PDF', (
    tester,
  ) async {
    var tentativas = 0;
    await abrir(
      tester,
      guardar: (_, _) async => ++tentativas == 1
          ? ResultadoGuardarRelatorio.cancelado
          : ResultadoGuardarRelatorio.guardado,
    );
    await tocar(tester, 'gerarRelatorio');
    await tocar(tester, 'guardarRelatorio');
    expect(find.text('Gravação cancelada.'), findsOneWidget);
    await tocar(tester, 'guardarRelatorio');
    expect(find.text('Relatório guardado no local escolhido.'), findsOneWidget);
    expect(tentativas, 2);
  });

  testWidgets('Uma falha ao guardar conserva o PDF para repetir a operação', (
    tester,
  ) async {
    var falhar = true;
    await abrir(
      tester,
      guardar: (_, _) async {
        if (falhar) {
          throw StateError('Falha simulada');
        }
        return ResultadoGuardarRelatorio.guardado;
      },
    );
    await tocar(tester, 'gerarRelatorio');
    await tocar(tester, 'guardarRelatorio');
    expect(
      find.text('Não foi possível guardar o PDF. Podes tentar novamente.'),
      findsOneWidget,
    );
    falhar = false;
    await tocar(tester, 'guardarRelatorio');
    expect(find.text('Relatório guardado no local escolhido.'), findsOneWidget);
  });

  testWidgets('Não duplica a geração enquanto a primeira está em curso', (
    tester,
  ) async {
    var chamadas = 0;
    final conclusao = Completer<RelatorioPdf>();
    await abrir(
      tester,
      gerar: (_, _, _) {
        chamadas++;
        return conclusao.future;
      },
    );
    await tester.tap(find.byKey(const ValueKey('gerarRelatorio')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('gerarRelatorio')));
    await tester.pump();
    expect(chamadas, 1);
    conclusao.complete(pdf());
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('guardarRelatorio')), findsOneWidget);
  });

  testWidgets('A partilha recebe o ficheiro e a posição do botão para o iPad', (
    tester,
  ) async {
    Rect? origem;
    String? nome;
    await abrir(
      tester,
      partilhar: (ficheiro, dados, posicao) async {
        nome = ficheiro;
        origem = posicao;
        return false;
      },
    );
    await tocar(tester, 'gerarRelatorio');
    await tester.tap(find.text('Partilhar'));
    await tester.pumpAndSettle();
    expect(nome, 'relatorio_teste.pdf');
    expect(origem!.width, greaterThan(0));
    expect(origem!.height, greaterThan(0));
    expect(find.text('Partilha cancelada ou não concluída.'), findsOneWidget);
  });

  testWidgets(
    'As opções e os botões adaptam-se a ecrã pequeno e texto aumentado',
    (tester) async {
      ecran(tester, tamanho: const Size(320, 760));
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: RelatorioVeiculoPage(
            veiculo: veiculo,
            permitirPartilha: false,
            gerar: (_, _, _) async => pdf(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tocar(tester, 'gerarRelatorio');
      expect(tester.takeException(), isNull);
    },
  );
}
