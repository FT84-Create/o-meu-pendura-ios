import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/calendario_veiculo.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/editar_utilizacao.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/manutencoes_page.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  final hoje = DateTime(2030, 4, 1);
  void ecran(WidgetTester tester) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 1800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Veiculo barco() => Veiculo(
    nome: 'Barco de teste',
    matricula: 'PT-123',
    utilizacao: UtilizacaoVeiculo(horas: 1495.5, horasEm: hoje),
    manutencoes: const [
      ManutencaoPlaneada(id: 'oleo', titulo: 'Óleo do motor', horas: 1500),
    ],
  );

  test('Leituras e planos sobrevivem ao armazenamento e ao restauro sem afetar outro veículo', () async {
    final v = barco();
    final lista = [
      v
          .comRevisoes([
            Revisao(id: 'r1', titulo: 'Transmissão', data: hoje, horas: 1400.5),
          ])
          .comManutencoes(v.manutencoes),
      const Veiculo(nome: 'Bicicleta', matricula: ''),
    ];
    await GaragemStorage().guardar(lista);
    final lidos = await GaragemStorage().carregar();
    expect(lidos.first.utilizacao.horas, 1495.5);
    expect(lidos.last.utilizacao.temLeituras, isFalse);
    final bytes = codificarCopiaSeguranca({
      'criadoEm': DateTime.utc(2030).toIso8601String(),
      'veiculos': lidos.map((v) => v.toJson()).toList(),
      'fotografias': <String, String>{},
      'documentos': <String, String>{},
    });
    final restaurados = lerCopiaSeguranca(bytes).veiculos;
    expect(restaurados.first.toJson(), lidos.first.toJson());
    expect(restaurados.first.revisoes.single.horas, 1400.5);
    expect(restaurados.last.toJson(), lidos.last.toJson());
  });

  test('O calendário ignora limites sem data e conserva a data de planos combinados', () {
    final v = barco().comManutencoes([
      ...barco().manutencoes,
      ManutencaoPlaneada(
        id: 'filtro',
        titulo: 'Filtro',
        data: hoje,
        horas: 1600,
      ),
    ]);
    final eventos = eventosDoVeiculo(v);
    expect(eventos, hasLength(1));
    expect(eventos.single.data, hoje);
    expect(eventos.single.titulo, contains('Filtro'));
  });

  testWidgets(
    'Cria um plano apenas por quilómetros e mostra quando faltam 500 km',
    (tester) async {
      ecran(tester);
      List<ManutencaoPlaneada> guardadas = [];
      await tester.pumpWidget(
        MaterialApp(
          home: ManutencoesPage(
            nomeVeiculo: 'Carro',
            manutencoes: const [],
            utilizacao: const UtilizacaoVeiculo(quilometros: 179500),
            agora: () => hoje,
            onAtualizarUtilizacao: (_) async {},
            onGuardar: (lista, _) async => guardadas = lista,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('adicionarManutencao')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('tituloManutencao')),
        'Óleo e filtro',
      );
      await tester.tap(find.byKey(const ValueKey('criterioUtilizacao')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Por quilómetros').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('limiteManutencao')),
        '180000',
      );
      await tester.tap(find.byKey(const ValueKey('guardarPlanoManutencao')));
      await tester.pumpAndSettle();
      expect(guardadas.single.data, isNull);
      expect(guardadas.single.quilometros, 180000);
      expect(find.text('Faltam 500 km'), findsOneWidget);
      expect(find.text('A aproximar-se'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma leitura inferior exige confirmação e uma falha não fecha o diálogo',
    (tester) async {
      ecran(tester);
      var chamadas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => EditarUtilizacaoDialog(
                    utilizacao: const UtilizacaoVeiculo(quilometros: 180000),
                    unidadeInicial: UnidadeUtilizacao.quilometros,
                    onGuardar: (_) async {
                      chamadas++;
                      throw StateError('Falha simulada');
                    },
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
      await tester.enterText(
        find.byKey(const ValueKey('valorLeitura')),
        '170000',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('guardarLeitura')));
      await tester.pumpAndSettle();
      expect(chamadas, 0);
      await tester.tap(find.byKey(const ValueKey('confirmarCorrecaoLeitura')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('guardarLeitura')));
      await tester.pumpAndSettle();
      expect(chamadas, 1);
      expect(
        find.text('Não foi possível guardar. A leitura anterior foi mantida.'),
        findsOneWidget,
      );
      expect(find.byType(EditarUtilizacaoDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Concluir por horas grava a última leitura no histórico e retira o plano',
    (tester) async {
      ecran(tester);
      await GaragemStorage().guardar([barco()]);
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opções de Barco de teste'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manutenções a realizar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Concluir'));
      await tester.pumpAndSettle();
      final v = (await GaragemStorage().carregar()).single;
      expect(v.manutencoes, isEmpty);
      expect(v.revisoes.single.horas, 1495.5);
      expect(v.revisoes.single.data, hoje);
      expect(v.utilizacao.horas, 1495.5);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Editar o veículo mantém os planos e as leituras', (
    tester,
  ) async {
    ecran(tester);
    await GaragemStorage().guardar([barco()]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opções de Barco de teste'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
    await tester.pumpAndSettle();
    final v = (await GaragemStorage().carregar()).single;
    expect(v.utilizacao.horas, 1495.5);
    expect(v.manutencoes.single.horas, 1500);
    expect(tester.takeException(), isNull);
  });
}
