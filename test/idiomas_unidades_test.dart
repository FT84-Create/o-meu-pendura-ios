import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/personalizar_aspeto.dart';
import 'package:o_meu_pendura/regiao_app.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    definirRegiaoApp(const RegiaoApp());
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });
  tearDown(() {
    definirRegiaoApp(const RegiaoApp());
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
  });

  test('Preferências antigas mantêm português e sistema métrico', () {
    final p = PreferenciasVisuais.fromJson({
      'nomeGaragem': 'Garagem da família',
    });
    expect(p.idioma, IdiomaApp.portugues);
    expect(p.unidades, SistemaUnidadesApp.metrico);
    expect(p.nomeGaragem, 'Garagem da família');
    final novas = p.copyWith(
      idioma: IdiomaApp.espanhol,
      unidades: SistemaUnidadesApp.britanico,
    );
    final lidas = PreferenciasVisuais.fromJson(novas.toJson());
    expect(lidas.idioma, IdiomaApp.espanhol);
    expect(lidas.unidades, SistemaUnidadesApp.britanico);
    expect(lidas.nomeGaragem, p.nomeGaragem);
  });

  testWidgets('Idioma muda antes de entrar e conserva garagem e unidades', (
    tester,
  ) async {
    await AparenciaStorage().guardar(
      const PreferenciasVisuais(
        idioma: IdiomaApp.ingles,
        unidades: SistemaUnidadesApp.britanico,
      ),
    );
    await GaragemStorage().guardar([
      const Veiculo(nome: 'Carro da família', matricula: 'AA-00-BB'),
    ]);
    final prefs = SharedPreferencesAsync();
    final antes = await prefs.getString(GaragemStorage.chave);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text('Your vehicles, always with you.'), findsOneWidget);
    expect(find.text('O Meu Pendura'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('idiomaInicio')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Español (España)'));
    await tester.pumpAndSettle();
    expect(find.text('Tus vehículos, siempre contigo.'), findsOneWidget);
    final guardadas = await AparenciaStorage().carregar();
    expect(guardadas.idioma, IdiomaApp.espanhol);
    expect(guardadas.unidades, SistemaUnidadesApp.britanico);
    expect(await prefs.getString(GaragemStorage.chave), antes);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Seletores cabem num ecrã pequeno com texto ampliado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    definirRegiaoApp(const RegiaoApp(idioma: IdiomaApp.ingles));
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: PersonalizarAspetoDialog(
          preferencias: const PreferenciasVisuais(idioma: IdiomaApp.ingles),
          onGuardar: (_) async {},
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('idiomaApp')), findsOneWidget);
    expect(find.byKey(const ValueKey('unidadesApp')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
