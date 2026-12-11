import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/calendario_veiculo.dart';
import 'package:o_meu_pendura/evento_calendario.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  final veiculo = Veiculo(
    nome: 'Moto',
    matricula: 'AA-00-BB',
    numeroIdentificacao: 'VIN-PRIVADO',
    proximaInspecao: DateTime(2030, 7, 1),
    seguroAte: DateTime(2030, 6, 20),
    manutencoes: [
      ManutencaoPlaneada(id: 'm1', titulo: 'Pneus', data: DateTime(2030, 8, 1)),
    ],
  );

  testWidgets('Toques rápidos não abrem dois editores em simultâneo', (
    tester,
  ) async {
    var chamadas = 0;
    final resposta = Completer<ResultadoCalendario>();
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarioVeiculoPage(
          veiculo: veiculo,
          abrir: (e, d) {
            chamadas++;
            return resposta.future;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final botao = find.byKey(const ValueKey('calendario-evento-0'));
    await tester.scrollUntilVisible(botao, 250);
    await tester.pumpAndSettle();
    await tester.tap(botao);
    await tester.tap(botao);
    expect(chamadas, 1);
    resposta.complete(ResultadoCalendario.cancelado);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  test(
    'Usa os prazos guardados por ordem e não transmite VIN ou histórico',
    () {
      final eventos = eventosDoVeiculo(veiculo);
      expect(eventos, hasLength(3));
      expect(eventos.first.titulo, 'Seguro · Moto');
      expect(eventos.last.titulo, 'Pneus · Moto');
      expect(
        eventos.map((e) => e.descricao).join(),
        isNot(contains('VIN-PRIVADO')),
      );
    },
  );

  testWidgets('O menu abre os prazos e distingue abrir o editor de guardar', (
    tester,
  ) async {
    await GaragemStorage().guardar([veiculo]);
    EventoCalendario? enviado;
    await tester.pumpWidget(
      MyApp(
        iniciarNaGaragem: true,
        abrirCalendario: (e, d) async {
          enviado = e;
          return ResultadoCalendario.aberto;
        },
      ),
    );
    await tester.pumpAndSettle();
    final opcoes = find.byTooltip('Opções de Moto');
    await tester.ensureVisible(opcoes);
    await tester.pumpAndSettle();
    await tester.tap(opcoes.hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar ao calendário'));
    await tester.pumpAndSettle();
    final botao = find.byKey(const ValueKey('calendario-evento-0'));
    await tester.scrollUntilVisible(botao, 250);
    await tester.pumpAndSettle();
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(enviado!.titulo, 'Seguro · Moto');
    expect(find.text('Evento guardado no calendário escolhido.'), findsNothing);
    expect(find.textContaining('Calendário aberto.'), findsOneWidget);
    expect(
      (await GaragemStorage().carregar()).single.toJson(),
      veiculo.toJson(),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar não anuncia sucesso e permite tentar novamente', (
    tester,
  ) async {
    var chamadas = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarioVeiculoPage(
          veiculo: veiculo,
          abrir: (e, d) async {
            chamadas++;
            return ResultadoCalendario.cancelado;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final botao = find.byKey(const ValueKey('calendario-evento-0'));
    await tester.scrollUntilVisible(botao, 250);
    await tester.pumpAndSettle();
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(find.text('Adição ao calendário cancelada.'), findsOneWidget);
    expect(find.text('Evento guardado no calendário escolhido.'), findsNothing);
    await tester.tap(botao);
    await tester.pumpAndSettle();
    expect(chamadas, 2);
    expect(tester.takeException(), isNull);
  });
}
