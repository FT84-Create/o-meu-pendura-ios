import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/despesas_page.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  final hoje = DateTime(2030, 1, 15);
  Despesa gasto({int valor = 2000}) => Despesa(
    id: 'd1',
    descricao: 'Seguro de teste',
    categoria: CategoriaDespesa.seguro,
    data: hoje,
    valorCentimos: valor,
  );
  void ecran(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 2100);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.scrollUntilVisible(
      alvo,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  String total(WidgetTester tester) =>
      tester.widget<Text>(find.byKey(const ValueKey('totalDespesas'))).data!;

  test('Garagens antigas continuam a abrir e as cópias incluem despesas adicionais e histórico', () async {
    expect(Veiculo.fromJson({'nome': 'Antigo'}).despesas, isEmpty);
    final v = Veiculo(
      nome: 'Carro',
      matricula: 'AA-00-BB',
      utilizacao: const UtilizacaoVeiculo(quilometros: 170000),
      despesas: [gasto()],
      revisoes: [
        Revisao(id: 'r1', titulo: 'Revisão', data: hoje, valorCentimos: 10000),
      ],
    );
    final copiaV = v
        .comManutencoes([])
        .comRevisoes(v.revisoes)
        .comUtilizacao(v.utilizacao);
    await GaragemStorage().guardar([
      copiaV,
      const Veiculo(nome: 'Moto', matricula: ''),
    ]);
    final lidos = await GaragemStorage().carregar();
    expect(lidos.first.despesas.single.toJson(), gasto().toJson());
    expect(lidos.last.despesas, isEmpty);
    final dados = <String, Object>{
      'criadoEm': DateTime.utc(2030).toIso8601String(),
      'veiculos': lidos.map((v) => v.toJson()).toList(),
      'fotografias': <String, String>{},
      'documentos': <String, String>{},
    };
    final restaurada = lerCopiaSeguranca(codificarCopiaSeguranca(dados));
    expect(restaurada.numeroDespesas, 1);
    expect(restaurada.veiculos.first.toJson(), lidos.first.toJson());
    expect(restaurada.veiculos.last.toJson(), lidos.last.toJson());
  });

  test(
    'Rejeita despesas duplicadas ou malformadas antes de substituir os dados',
    () {
      final v = Veiculo(nome: 'Carro', matricula: '', despesas: [gasto()]);
      expect(
        () => Veiculo.fromJson({
          ...v.toJson(),
          'despesas': [gasto().toJson(), gasto().toJson()],
        }),
        throwsFormatException,
      );
      expect(
        () => Veiculo.fromJson({...v.toJson(), 'despesas': 'inválidas'}),
        throwsFormatException,
      );
      expect(() => v.comDespesas([gasto(), gasto()]), throwsFormatException);
      expect(v.despesas, hasLength(1));
    },
  );

  testWidgets(
    'Regista uma despesa no veículo certo e soma o histórico uma única vez',
    (tester) async {
      ecran(tester);
      List<Despesa> guardadas = [];
      final v = Veiculo(
        nome: 'Carro',
        matricula: 'AA-00-BB',
        revisoes: [
          Revisao(id: 'r1', titulo: 'Óleo', data: hoje, valorCentimos: 10000),
        ],
      );
      await tester.pumpWidget(
        MaterialApp(
          home: DespesasPage(
            veiculos: [v],
            agora: () => hoje,
            onGuardar: (i, lista) async {
              expect(i, 0);
              guardadas = lista;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(total(tester), '100,00 €');
      await tocar(tester, find.byKey(const ValueKey('adicionarDespesa')));
      await tester.enterText(
        find.byKey(const ValueKey('descricaoDespesa')),
        'Estacionamento',
      );
      await tester.enterText(
        find.byKey(const ValueKey('valorDespesa')),
        '25,50',
      );
      await tester.tap(find.byKey(const ValueKey('guardarDespesa')));
      await tester.pumpAndSettle();
      expect(guardadas, hasLength(1));
      expect(guardadas.single.valorCentimos, 2550);
      expect(guardadas.single.categoria, CategoriaDespesa.outro);
      expect(total(tester), '125,50 €');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Editar e eliminar recalcula o total e conserva um ano agora vazio',
    (tester) async {
      ecran(tester);
      List<Despesa> guardadas = [gasto()];
      await tester.pumpWidget(
        MaterialApp(
          home: DespesasPage(
            veiculos: [
              Veiculo(nome: 'Carro', matricula: '', despesas: guardadas),
            ],
            agora: () => hoje,
            onGuardar: (_, lista) async => guardadas = lista,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tocar(tester, find.byKey(const ValueKey('editarDespesa-d1')));
      await tester.enterText(
        find.byKey(const ValueKey('valorDespesa')),
        '30,75',
      );
      await tester.tap(find.byKey(const ValueKey('guardarDespesa')));
      await tester.pumpAndSettle();
      expect(guardadas.single.valorCentimos, 3075);
      expect(total(tester), '30,75 €');
      await tocar(tester, find.byKey(const ValueKey('eliminarDespesa-d1')));
      await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
      await tester.pumpAndSettle();
      expect(guardadas, isEmpty);
      expect(total(tester), '0,00 €');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Os filtros isolam veículo, ano e mês', (tester) async {
    ecran(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: DespesasPage(
          veiculos: [
            Veiculo(nome: 'Carro', matricula: '', despesas: [gasto()]),
            Veiculo(
              nome: 'Moto',
              matricula: '',
              despesas: [
                Despesa(
                  id: 'd2',
                  descricao: 'Pneus',
                  categoria: CategoriaDespesa.manutencao,
                  data: DateTime(2031, 2, 1),
                  valorCentimos: 9000,
                ),
              ],
            ),
          ],
          agora: () => hoje,
          onGuardar: (_, _) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(total(tester), '20,00 €');
    await tester.tap(find.byKey(const ValueKey('filtroVeiculoDespesas')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Moto').last);
    await tester.pumpAndSettle();
    expect(total(tester), '0,00 €');
    await tester.tap(find.byKey(const ValueKey('filtroAnoDespesas-2030')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('2031').last);
    await tester.pumpAndSettle();
    expect(total(tester), '90,00 €');
    await tocar(tester, find.byKey(const ValueKey('mesDespesas-2')));
    expect(total(tester), '90,00 €');
    await tester.tap(find.byKey(const ValueKey('filtroMesDespesas-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Janeiro').last);
    await tester.pumpAndSettle();
    expect(total(tester), '0,00 €');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Uma falha ao guardar mantém o total e o formulário aberto', (
    tester,
  ) async {
    ecran(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: DespesasPage(
          veiculos: [
            Veiculo(nome: 'Carro', matricula: '', despesas: [gasto()]),
          ],
          agora: () => hoje,
          onGuardar: (_, _) async => throw StateError('Falha simulada'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, find.byKey(const ValueKey('adicionarDespesa')));
    await tester.enterText(
      find.byKey(const ValueKey('descricaoDespesa')),
      'Inspeção',
    );
    await tester.enterText(find.byKey(const ValueKey('valorDespesa')), '35,00');
    await tester.tap(find.byKey(const ValueKey('guardarDespesa')));
    await tester.pumpAndSettle();
    expect(total(tester), '20,00 €');
    expect(
      find.text(
        'Não foi possível guardar. Os dados anteriores foram mantidos.',
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('guardarDespesa')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Abre o resumo pela garagem e editar o veículo conserva as despesas',
    (tester) async {
      ecran(tester);
      await GaragemStorage().guardar([
        Veiculo(nome: 'Carro de teste', matricula: '', despesas: [gasto()]),
      ]);
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('resumoDespesas')));
      await tester.pumpAndSettle();
      expect(total(tester), '20,00 €');
      Navigator.of(tester.element(find.text('Resumo de despesas').first)).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opções de Carro de teste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Editar'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
      final v = (await GaragemStorage().carregar()).single;
      expect(v.despesas.single.toJson(), gasto().toJson());
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Um ecrã pequeno sem veículos desativa o registo sem erros de layout',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: DespesasPage(
                veiculos: const [],
                agora: () => hoje,
                onGuardar: (_, _) async {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('adicionarDespesa')),
        250,
      );
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('adicionarDespesa')),
            )
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
