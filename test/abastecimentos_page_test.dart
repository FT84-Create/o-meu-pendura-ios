import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:o_meu_pendura/abastecimento.dart';
import 'package:o_meu_pendura/abastecimentos_page.dart';
import 'package:o_meu_pendura/despesas_page.dart';
import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  final hoje = DateTime(2030, 3, 30, 12);
  const inicial = Veiculo(nome: 'Carro Energia', matricula: 'AA-00-BB');

  setUp(
    () => SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty(),
  );

  void ecran(WidgetTester tester, {Size tamanho = const Size(800, 1200)}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tamanho;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tocar(WidgetTester tester, String chave) async {
    final alvo = find.byKey(ValueKey(chave));
    if (alvo.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        alvo,
        300,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> escrever(WidgetTester tester, String chave, String texto) async {
    final campo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(campo);
    await tester.enterText(campo, texto);
    await tester.pump();
  }

  Future<void> preencher(
    WidgetTester tester, {
    String custo = '25,00',
    String leitura = '1000',
    bool escolherEnergia = true,
  }) async {
    if (escolherEnergia) {
      await tocar(tester, 'energiaAbastecimento');
      await tester.tap(find.text('Gasóleo').last);
      await tester.pumpAndSettle();
    }
    await escrever(tester, 'quantidadeAbastecimento', '10,000');
    await escrever(tester, 'valorAbastecimento', custo);
    await escrever(tester, 'leituraAbastecimento', leitura);
  }

  Future<void> abrir(
    WidgetTester tester,
    GuardarAbastecimentos guardar, {
    Veiculo veiculo = inicial,
  }) async {
    ecran(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: AbastecimentosPage(
          veiculo: veiculo,
          onGuardar: guardar,
          agora: () => hoje,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Mostra o consumo médio em litros por 100 km e por km num cartão próprio',
    (tester) async {
      final v = inicial.comAbastecimentos([
        Abastecimento(
          id: 'base',
          energia: EnergiaAbastecimento.gasoleo,
          data: DateTime(2030, 3, 1),
          quantidadeMilesimos: 40000,
          valorCentimos: 6000,
          quilometros: 1000,
          completo: true,
        ),
        Abastecimento(
          id: 'fim',
          energia: EnergiaAbastecimento.gasoleo,
          data: DateTime(2030, 3, 2),
          quantidadeMilesimos: 30000,
          valorCentimos: 4500,
          quilometros: 1500,
          completo: true,
        ),
      ]);
      await abrir(
        tester,
        (_, _) async => fail('A consulta não grava.'),
        veiculo: v,
      );
      final media = find.byKey(
        const ValueKey('consumoMedio-gasoleo-quilometros'),
      );
      await tester.scrollUntilVisible(
        media,
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<Text>(media).data, '6,00 L/100 km');
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('consumoPorKm-gasoleo')))
            .data,
        '0,060 L/km',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Criar combustível nas despesas guarda só um abastecimento e aparece na ficha',
    (tester) async {
      ecran(tester);
      await GaragemStorage().guardar([inicial]);
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      await tocar(tester, 'resumoDespesas');
      await tocar(tester, 'adicionarDespesa');
      await escrever(tester, 'descricaoDespesa', 'Combustível da viagem');
      await escrever(tester, 'valorDespesa', '54,90');
      await tocar(tester, 'guardarDespesa');
      expect((await GaragemStorage().carregar()).single.despesas, isEmpty);
      expect(
        (await GaragemStorage().carregar()).single.abastecimentos,
        isEmpty,
      );
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('valorAbastecimento')),
            )
            .controller!
            .text,
        '54,90',
      );
      await preencher(tester, custo: '54,90', leitura: '170000');
      await tocar(tester, 'guardarAbastecimento');
      final salvo = (await GaragemStorage().carregar()).single;
      expect(salvo.despesas, isEmpty);
      expect(salvo.abastecimentos, hasLength(1));
      expect(
        salvo.abastecimentos.single.descricaoLivre,
        'Combustível da viagem',
      );
      final total = find.byKey(const ValueKey('totalDespesas'));
      await tester.scrollUntilVisible(
        total,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<Text>(total).data, '54,90 €');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carro Energia'));
      await tester.pumpAndSettle();
      await tocar(tester, 'fichaAbastecimentos');
      expect(find.text('Consumo médio'), findsOneWidget);
      expect(
        (await GaragemStorage().carregar()).single.abastecimentos,
        hasLength(1),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Completar uma despesa antiga conserva o total e retira a origem manual',
    (tester) async {
      ecran(tester);
      final d = Despesa(
        id: 'antiga',
        descricao: 'Gasóleo antigo',
        categoria: CategoriaDespesa.combustivel,
        data: hoje,
        valorCentimos: 2500,
        observacoes: 'Nota original',
      );
      var v = inicial.comDespesas([d]);
      await tester.pumpWidget(
        MaterialApp(
          home: AbastecimentosPage(
            veiculo: v,
            agora: () => hoje,
            onGuardar: (_, _) async => fail('A conversão deve ser atómica.'),
            onConverterDespesa: (origem, destino, _) async =>
                v = v.converterDespesaEmAbastecimento(origem, destino),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tocar(tester, 'completarEnergia-antiga');
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('descricaoAbastecimento')),
            )
            .controller!
            .text,
        d.descricao,
      );
      await preencher(tester);
      await tocar(tester, 'guardarAbastecimento');
      expect(v.despesas, isEmpty);
      expect(v.abastecimentos, hasLength(1));
      expect(v.abastecimentos.single.observacoes, 'Nota original');
      final total = find.byKey(const ValueKey('totalAbastecimentos'));
      await tester.scrollUntilVisible(
        total,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<Text>(total).data, '25,00 €');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Associar um duplicado mantém os dados após cancelar ou falhar e permite repetir',
    (tester) async {
      ecran(tester);
      final d = Despesa(
        id: 'antiga',
        descricao: 'Combustível',
        categoria: CategoriaDespesa.combustivel,
        data: hoje,
        valorCentimos: 2500,
      );
      final a = Abastecimento(
        id: 'existente',
        energia: EnergiaAbastecimento.gasoleo,
        data: hoje,
        quantidadeMilesimos: 10000,
        valorCentimos: 2500,
      );
      var v = inicial.comDespesas([d]).comAbastecimentos([a]);
      var falhar = true;
      await tester.pumpWidget(
        MaterialApp(
          home: AbastecimentosPage(
            veiculo: v,
            agora: () => hoje,
            onGuardar: (_, _) async =>
                fail('A associação não deve criar outro abastecimento.'),
            onConverterDespesa: (origem, destino, _) async {
              if (falhar) {
                throw StateError('Falha simulada');
              }
              return v = v.converterDespesaEmAbastecimento(origem, destino);
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tocar(tester, 'ligarEnergia-antiga');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(v.despesas, hasLength(1));
      await tocar(tester, 'ligarEnergia-antiga');
      await tocar(tester, 'associarEnergia-existente');
      expect(v.despesas, hasLength(1));
      expect(v.abastecimentos, hasLength(1));
      falhar = false;
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tocar(tester, 'ligarEnergia-antiga');
      await tocar(tester, 'associarEnergia-existente');
      expect(v.despesas, isEmpty);
      expect(v.abastecimentos.single.toJson(), a.toJson());
      final total = find.byKey(const ValueKey('totalAbastecimentos'));
      await tester.scrollUntilVisible(
        total,
        -250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(tester.widget<Text>(total).data, '25,00 €');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Regista, edita e elimina sem criar despesas manuais duplicadas',
    (tester) async {
      var v = inicial;
      await abrir(
        tester,
        (registos, _) async => v = v.comAbastecimentos(registos),
      );
      await tocar(tester, 'adicionarAbastecimento');
      await preencher(tester);
      await tocar(tester, 'guardarAbastecimento');
      expect(v.abastecimentos.single.valorCentimos, 2500);
      expect(v.despesas, isEmpty);
      final id = v.abastecimentos.single.id;
      await tocar(tester, 'editarAbastecimento-$id');
      await escrever(tester, 'valorAbastecimento', '30,00');
      await tocar(tester, 'guardarAbastecimento');
      expect(v.abastecimentos, hasLength(1));
      expect(v.abastecimentos.single.valorCentimos, 3000);
      await tocar(tester, 'eliminarAbastecimento-$id');
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();
      expect(v.abastecimentos, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Um carregamento gratuito conserva kWh e a referência da bateria',
    (tester) async {
      var v = inicial;
      await abrir(
        tester,
        (registos, _) async => v = v.comAbastecimentos(registos),
      );
      await tocar(tester, 'adicionarAbastecimento');
      await tocar(tester, 'energiaAbastecimento');
      await tester.tap(find.text('Eletricidade').last);
      await tester.pumpAndSettle();
      await preencher(tester, custo: '0', escolherEnergia: false);
      await tocar(tester, 'completoAbastecimento');
      await escrever(tester, 'nivelBateriaAbastecimento', '80');
      await tocar(tester, 'guardarAbastecimento');
      final r = v.abastecimentos.single;
      expect(r.energia, EnergiaAbastecimento.eletricidade);
      expect(r.nivelBateria, 80);
      expect(r.quantidadeMilesimos, 10000);
      expect(r.valorCentimos, 0);
      expect(v.utilizacao.quilometros, isNull);
    },
  );

  testWidgets(
    'Uma falha de gravação permite repetir e não duplica pedidos pendentes',
    (tester) async {
      var chamadas = 0, falhar = true;
      final pendente = Completer<void>();
      var v = inicial;
      await abrir(tester, (registos, _) async {
        chamadas++;
        if (falhar) {
          await pendente.future;
        }
        return v = v.comAbastecimentos(registos);
      });
      await tocar(tester, 'adicionarAbastecimento');
      await preencher(tester);
      await tester.tap(find.byKey(const ValueKey('guardarAbastecimento')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('guardarAbastecimento')));
      await tester.pump();
      expect(chamadas, 1);
      pendente.completeError(StateError('Falha simulada'));
      await tester.pumpAndSettle();
      expect(v.abastecimentos, isEmpty);
      expect(find.byKey(const ValueKey('erroAbastecimento')), findsOneWidget);
      falhar = false;
      await tocar(tester, 'guardarAbastecimento');
      expect(v.abastecimentos, hasLength(1));
      expect(chamadas, 2);
    },
  );

  testWidgets(
    'A ficha grava a energia e só atualiza a leitura quando escolhida',
    (tester) async {
      ecran(tester);
      await GaragemStorage().guardar([inicial]);
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Carro Energia'));
      await tester.pumpAndSettle();
      await tocar(tester, 'fichaAbastecimentos');
      await tocar(tester, 'adicionarAbastecimento');
      await preencher(tester, leitura: '170000');
      await tocar(tester, 'atualizarFichaAbastecimento');
      await tocar(tester, 'guardarAbastecimento');
      final v = (await GaragemStorage().carregar()).single;
      expect(v.abastecimentos.single.quilometros, 170000);
      expect(v.utilizacao.quilometros, 170000);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opções de Carro Energia'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
      expect(
        (await GaragemStorage().carregar()).single.abastecimentos.single
            .toJson(),
        v.abastecimentos.single.toJson(),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma leitura antiga pode ser guardada sem recuar a leitura da ficha',
    (tester) async {
      var v = inicial.comUtilizacao(
        UtilizacaoVeiculo(quilometros: 2000, quilometrosEm: hoje),
      );
      await abrir(tester, (registos, leitura) async {
        var novo = v.comAbastecimentos(registos);
        if (leitura != null) {
          novo = novo.comUtilizacao(
            atualizarLeituraAbastecimento(v.utilizacao, leitura, hoje),
          );
        }
        return v = novo;
      }, veiculo: v);
      await tocar(tester, 'adicionarAbastecimento');
      await preencher(tester, leitura: '1000');
      await tocar(tester, 'atualizarFichaAbastecimento');
      await tocar(tester, 'guardarAbastecimento');
      expect(v.abastecimentos, isEmpty);
      expect(find.byKey(const ValueKey('erroAbastecimento')), findsOneWidget);
      await tocar(tester, 'atualizarFichaAbastecimento');
      await tocar(tester, 'guardarAbastecimento');
      expect(v.abastecimentos, hasLength(1));
      expect(v.utilizacao.quilometros, 2000);
    },
  );

  testWidgets(
    'O resumo inclui energia automaticamente e não permite editar a projeção',
    (tester) async {
      ecran(tester);
      final v = inicial.comAbastecimentos([
        Abastecimento(
          id: 'a',
          energia: EnergiaAbastecimento.gasoleo,
          data: hoje,
          quantidadeMilesimos: 10000,
          valorCentimos: 2500,
        ),
      ]);
      await tester.pumpWidget(
        MaterialApp(
          home: DespesasPage(
            veiculos: [v],
            agora: () => hoje,
            onGuardar: (_, _) async =>
                fail('A projeção não deve criar despesas manuais.'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('totalDespesas'))).data,
        '25,00 €',
      );
      final linha = find.byKey(const ValueKey('movimento-0-energia-a'));
      await tester.scrollUntilVisible(
        linha,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const ValueKey('editarDespesa-a')), findsNothing);
      expect(find.byKey(const ValueKey('eliminarDespesa-a')), findsNothing);
    },
  );

  testWidgets(
    'Página e formulário adaptam-se a ecrã pequeno e texto aumentado nos dois temas',
    (tester) async {
      ecran(tester, tamanho: const Size(320, 640));
      for (final brilho in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brilho),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: AbastecimentosPage(
              veiculo: inicial,
              agora: () => hoje,
              onGuardar: (registos, _) async =>
                  inicial.comAbastecimentos(registos),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tocar(tester, 'adicionarAbastecimento');
        await preencher(tester);
        expect(tester.takeException(), isNull);
        await tocar(tester, 'cancelarAbastecimento');
        expect(tester.takeException(), isNull);
      }
    },
  );
}
