import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/boas_vindas.dart';
import 'package:o_meu_pendura/cenario_inicio.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/personalizar_aspeto.dart';

import 'apoio_navegacao.dart';

class _SemImagens extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Imagem indisponível para este teste.');
  }
}

final class _LeituraPendente extends InMemorySharedPreferencesAsync {
  _LeituraPendente(this.conclusao) : super.empty();
  final Completer<String?> conclusao;

  @override
  Future<String?> getString(String key, SharedPreferencesOptions options) {
    return key == AparenciaStorage.chave
        ? conclusao.future
        : super.getString(key, options);
  }
}

Future<void> _tocar(WidgetTester tester, String chave) async {
  await tocarElemento(tester, find.byKey(ValueKey(chave)));
}

Future<void> _reiniciar(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pumpAndSettle();
  await tester.pumpWidget(const MyApp());
  await tester.pumpAndSettle();
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    // Os testes de navegação usam a preferência real de reduzir animações.
    // O cintilar contínuo é exercitado separadamente com fotogramas controlados.
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
  });

  tearDown(() {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
  });

  test(
    'Mantém o aspeto anterior e usa o desportivo quando falta o cenário',
    () {
      final antigo = PreferenciasVisuais.fromJson({
        'modo': 'dark',
        'cor': 'azul',
        'nomeGaragem': 'Garagem do Fernando',
      });
      expect(antigo.modo, ThemeMode.dark);
      expect(antigo.cor, CorApp.azul);
      expect(antigo.cenarioInicio, CenarioInicio.desportivo);
      expect(antigo.mostrarInicio, isTrue);
      final desconhecido = PreferenciasVisuais.fromJson({
        'cenarioInicio': 'inexistente',
        'mostrarInicio': 'não',
      });
      expect(desconhecido.cenarioInicio, CenarioInicio.desportivo);
      expect(desconhecido.mostrarInicio, isTrue);
      for (final cenario in CenarioInicio.values) {
        final preferencias = PreferenciasVisuais(
          cenarioInicio: cenario,
          mostrarInicio: false,
        );
        final recuperadas = PreferenciasVisuais.fromJson(preferencias.toJson());
        expect(recuperadas.cenarioInicio, cenario);
        expect(recuperadas.mostrarInicio, isFalse);
      }
    },
  );

  testWidgets('Mostra as boas-vindas antes de entrar e preserva os veículos', (
    tester,
  ) async {
    await GaragemStorage().guardar([
      const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
    ]);
    final antes = await SharedPreferencesAsync().getString(
      GaragemStorage.chave,
    );
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.byType(BoasVindasPage), findsOneWidget);
    expect(find.byType(GaragemPage), findsNothing);
    expect(find.byKey(const ValueKey('imagem-desportivo')), findsOneWidget);
    expect(find.byKey(const ValueKey('escolherCenarioInicio')), findsNothing);
    expect(find.byKey(const ValueKey('personalizarInicio')), findsNothing);
    await _tocar(tester, 'entrarNaGaragem');
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(
      await SharedPreferencesAsync().getString(GaragemStorage.chave),
      antes,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Aplica a imagem escolhida e recupera-a na próxima abertura', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await _tocar(tester, 'entrarNaGaragem');
    await _tocar(tester, 'personalizarAspeto');
    await _tocar(tester, 'cenario-moto');
    expect(find.byKey(const ValueKey('imagem-moto')), findsOneWidget);
    await _tocar(tester, 'aplicarAspeto');
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(
      (await AparenciaStorage().carregar()).cenarioInicio,
      CenarioInicio.moto,
    );
    await _reiniciar(tester);
    expect(find.byKey(const ValueKey('imagem-moto')), findsOneWidget);
    expect(find.byType(BoasVindasPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar conserva o cenário e não grava o rascunho', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await _tocar(tester, 'entrarNaGaragem');
    await _tocar(tester, 'personalizarAspeto');
    await _tocar(tester, 'cenario-jipe');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(
      await SharedPreferencesAsync().getString(AparenciaStorage.chave),
      isNull,
    );
    await _reiniciar(tester);
    expect(find.byKey(const ValueKey('imagem-desportivo')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite entrar diretamente na garagem nas próximas aberturas', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await _tocar(tester, 'entrarNaGaragem');
    await _tocar(tester, 'personalizarAspeto');
    await _tocar(tester, 'mostrarInicio');
    await _tocar(tester, 'aplicarAspeto');
    expect(find.byType(BoasVindasPage), findsNothing);
    expect(find.byType(GaragemPage), findsOneWidget);
    await _reiniciar(tester);
    expect(find.byType(BoasVindasPage), findsNothing);
    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    await _tocar(tester, 'personalizarAspeto');
    await _tocar(tester, 'mostrarInicio');
    await _tocar(tester, 'aplicarAspeto');
    expect(find.byType(GaragemPage), findsOneWidget);
    await _reiniciar(tester);
    expect(find.byType(BoasVindasPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A falta de uma imagem não impede entrar na garagem', (
    tester,
  ) async {
    var entrou = false;
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: _SemImagens(),
        child: MaterialApp(
          home: BoasVindasPage(
            cenario: CenarioInicio.desportivo,
            onEntrar: () => entrou = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tocar(tester, 'entrarNaGaragem');
    expect(entrou, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Mantém os botões acessíveis em ecrã pequeno com texto aumentado',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await AparenciaStorage().guardar(
        const PreferenciasVisuais(textoMaior: true),
      );
      await tester.pumpWidget(const MyApp());
      await tester.pumpAndSettle();
      await _tocar(tester, 'entrarNaGaragem');
      expect(find.byType(GaragemPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Espera pelas preferências antes de mostrar o cenário guardado', (
    tester,
  ) async {
    final conclusao = Completer<String?>();
    SharedPreferencesAsyncPlatform.instance = _LeituraPendente(conclusao);
    await tester.pumpWidget(const MyApp());
    await tester.pump();
    expect(find.byType(BoasVindasPage), findsNothing);
    expect(find.byType(GaragemPage), findsNothing);
    conclusao.complete(
      jsonEncode(
        const PreferenciasVisuais(cenarioInicio: CenarioInicio.jipe).toJson(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('imagem-jipe')), findsOneWidget);
    expect(find.byType(PersonalizarAspetoDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
