import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/gestor_notificacoes.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/notificacoes_page.dart';
import 'package:o_meu_pendura/planeador_avisos.dart';
import 'package:o_meu_pendura/servico_avisos.dart';

class _SemPermissao implements BackendAvisos {
  int pedidos = 0;
  @override
  bool get suportado => true;
  @override
  bool get abriuPorAviso => false;
  @override
  Future<void> iniciar(void Function() onAbrir) async {}
  @override
  Future<String> fusoHorario() async => 'Europe/Lisbon';
  @override
  Future<bool> autorizado() async => false;
  @override
  Future<bool> pedirPermissao() async {
    pedidos++;
    return false;
  }

  @override
  Future<void> cancelarPendentes() async {}
  @override
  Future<void> agendar(AvisoPlaneado aviso) async =>
      throw StateError('Não devia agendar sem permissão.');
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  final m = ManutencaoPlaneada(
    id: 'm1',
    titulo: 'Trocar pneus',
    data: DateTime(2035, 6, 20),
  );

  test('Garagens e cópias antigas abrem e novas manutenções sobrevivem ao armazenamento', () async {
    final antigo = Veiculo.fromJson({'nome': 'Moto', 'matricula': ''});
    expect(antigo.manutencoes, isEmpty);
    final v = antigo.comManutencoes([m]).comRevisoes([]);
    await GaragemStorage().guardar([v]);
    final lido = (await GaragemStorage().carregar()).single;
    expect(lido.manutencoes.single.toJson(), m.toJson());
    final bytes = codificarCopiaSeguranca({
      'criadoEm': DateTime.utc(2030).toIso8601String(),
      'veiculos': [v.toJson()],
      'fotografias': <String, String>{},
      'documentos': <String, String>{},
    });
    final copia = lerCopiaSeguranca(bytes);
    expect(copia.numeroManutencoesPlaneadas, 1);
    expect(copia.veiculos.single.manutencoes.single.toJson(), m.toJson());
  });

  testWidgets(
    'Concluir uma manutenção retira-a da agenda e guarda-a no histórico',
    (tester) async {
      await GaragemStorage().guardar([
        Veiculo(nome: 'Moto', matricula: 'AA-00-BB', manutencoes: [m]),
      ]);
      await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
      await tester.pumpAndSettle();
      final opcoes = find.byTooltip('Opções de Moto');
      await tester.ensureVisible(opcoes);
      await tester.pumpAndSettle();
      await tester.tap(opcoes.hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manutenções a realizar'));
      await tester.pumpAndSettle();
      expect(find.text('Trocar pneus'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('Concluir'), 250);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Concluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Concluir'));
      await tester.pumpAndSettle();
      final v = (await GaragemStorage().carregar()).single;
      expect(v.manutencoes, isEmpty);
      expect(v.revisoes.single.titulo, 'Trocar pneus');
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Guarda a escolha sem anunciar agendamentos quando a permissão foi recusada',
    (tester) async {
      final backend = _SemPermissao();
      final gestor = GestorNotificacoes(backend);
      await gestor.sincronizar();
      expect(backend.pedidos, 0);
      await tester.pumpWidget(
        MaterialApp(home: NotificacoesPage(gestor: gestor)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('ativarNotificacoes')));
      await tester.pumpAndSettle();
      final guardar = find.byKey(const ValueKey('guardarNotificacoes'));
      await tester.scrollUntilVisible(guardar, 300);
      await tester.pumpAndSettle();
      await tester.tap(guardar);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('Permissão necessária no telemóvel'),
        -300,
      );
      await tester.pumpAndSettle();
      expect(backend.pedidos, 1);
      expect(find.text('Permissão necessária no telemóvel'), findsOneWidget);
      final gravado = jsonDecode(
        (await SharedPreferencesAsync().getString(GestorNotificacoes.chave))!,
      );
      expect(gravado['ativas'], isTrue);
      expect(gestor.servico.permitido, isFalse);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      gestor.dispose();
    },
  );
}
