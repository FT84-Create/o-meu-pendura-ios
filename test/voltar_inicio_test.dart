import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/boas_vindas.dart';
import 'package:o_meu_pendura/cenario_inicio.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/gestor_notificacoes.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/planeador_avisos.dart';
import 'package:o_meu_pendura/servico_avisos.dart';

import 'apoio_navegacao.dart';

class _BackendInicio implements BackendAvisos {
  void Function()? aoAbrir;
  @override
  bool get suportado => false;
  @override
  bool get abriuPorAviso => false;
  @override
  Future<void> iniciar(void Function() onAbrir) async {
    aoAbrir = onAbrir;
  }

  @override
  Future<String> fusoHorario() async => 'Europe/Lisbon';
  @override
  Future<bool> autorizado() async => false;
  @override
  Future<bool> pedirPermissao() async => false;
  @override
  Future<void> cancelarPendentes() async {}
  @override
  Future<void> agendar(AvisoPlaneado aviso) async {}
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(
    () => binding.platformDispatcher.clearAccessibilityFeaturesTestValue(),
  );

  Future<void> tocar(WidgetTester tester, String chave) async {
    await tocarElemento(tester, find.byKey(ValueKey(chave)));
  }

  testWidgets(
    'O ícone da garagem volta ao cenário escolhido e permite entrar novamente',
    (tester) async {
      await AparenciaStorage().guardar(
        const PreferenciasVisuais(cenarioInicio: CenarioInicio.moto),
      );
      await GaragemStorage().guardar([
        const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
      ]);
      final antes = await SharedPreferencesAsync().getString(
        GaragemStorage.chave,
      );
      final aspeto = await SharedPreferencesAsync().getString(
        AparenciaStorage.chave,
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tocar(tester, 'entrarNaGaragem');
        expect(find.text('BMW 318d'), findsOneWidget);
        expect(find.byTooltip('Voltar ao início'), findsOneWidget);
        await tocar(tester, 'voltarAoInicio');
        expect(find.byType(BoasVindasPage), findsOneWidget);
        expect(find.byKey(const ValueKey('imagem-moto')), findsOneWidget);
      }
      expect(
        await SharedPreferencesAsync().getString(GaragemStorage.chave),
        antes,
      );
      expect(
        await SharedPreferencesAsync().getString(AparenciaStorage.chave),
        aspeto,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Voltar manualmente também funciona com entrada direta sem mudar a preferência',
    (tester) async {
      await AparenciaStorage().guardar(
        const PreferenciasVisuais(
          mostrarInicio: false,
          cenarioInicio: CenarioInicio.jipe,
        ),
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsOneWidget);
      await tocar(tester, 'voltarAoInicio');
      expect(find.byType(BoasVindasPage), findsOneWidget);
      expect(find.byKey(const ValueKey('imagem-jipe')), findsOneWidget);
      expect((await AparenciaStorage().carregar()).mostrarInicio, isFalse);
      await tocar(tester, 'entrarNaGaragem');
      expect(find.byType(GaragemPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsOneWidget);
      expect(find.byType(BoasVindasPage), findsNothing);
    },
  );

  testWidgets('O retorno funciona quando a app começa diretamente na garagem', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await tocar(tester, 'voltarAoInicio');
    expect(find.byType(BoasVindasPage), findsOneWidget);
    await tocar(tester, 'entrarNaGaragem');
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Uma notificação anterior não reabre a garagem depois do retorno manual',
    (tester) async {
      final backend = _BackendInicio();
      final gestor = GestorNotificacoes(backend);
      await gestor.iniciar();
      gestor.abriuPorAviso = true;
      await tester.pumpWidget(MyApp(notificacoes: gestor));
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsOneWidget);
      await tocar(tester, 'voltarAoInicio');
      await gestor.sincronizar();
      await tester.pumpAndSettle();
      expect(find.byType(BoasVindasPage), findsOneWidget);
      backend.aoAbrir!();
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      gestor.dispose();
    },
  );
}
