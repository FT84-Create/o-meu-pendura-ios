import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/personalizar_aspeto.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';

final class _PreferenciasVisuaisDeTeste extends InMemorySharedPreferencesAsync {
  _PreferenciasVisuaisDeTeste() : super.empty();
  bool falharAspeto = false;
  Completer<void>? gravacaoPendente;
  int escritasAspeto = 0;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == AparenciaStorage.chave) {
      escritasAspeto++;
      await gravacaoPendente?.future;
      if (falharAspeto) throw StateError('Falha de gravação simulada.');
    }
    return super.setString(key, value, options);
  }
}

Future<void> _tocar(WidgetTester tester, String chave) async {
  final elemento = find.byKey(ValueKey(chave));
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

Future<void> _abrirAspeto(WidgetTester tester) async {
  await _tocar(tester, 'personalizarAspeto');
  expect(find.byType(PersonalizarAspetoDialog), findsOneWidget);
}

void main() {
  late _PreferenciasVisuaisDeTeste preferencias;

  setUp(() {
    preferencias = _PreferenciasVisuaisDeTeste();
    SharedPreferencesAsyncPlatform.instance = preferencias;
  });

  test('Texto maior aumenta a tipografia nos temas claro e escuro', () {
    for (final brilho in Brightness.values) {
      final normal = criarTema(const PreferenciasVisuais(), brilho);
      final maior = criarTema(
        const PreferenciasVisuais(textoMaior: true),
        brilho,
      );
      final tamanhos = [
        (normal.textTheme.headlineMedium, maior.textTheme.headlineMedium),
        (normal.textTheme.titleLarge, maior.textTheme.titleLarge),
        (normal.textTheme.bodyMedium, maior.textTheme.bodyMedium),
        (normal.textTheme.labelLarge, maior.textTheme.labelLarge),
        (normal.primaryTextTheme.bodyMedium, maior.primaryTextTheme.bodyMedium),
      ];
      for (final (antes, depois) in tamanhos) {
        expect(antes?.fontFamily, 'Manrope');
        expect(depois?.fontFamily, 'Manrope');
        expect(antes?.fontSize, isNotNull);
        expect(depois?.fontSize, closeTo(antes!.fontSize! * 1.15, 0.001));
      }
      for (final tema in [normal, maior]) {
        expect(tema.textTheme.displaySmall?.fontWeight, FontWeight.w700);
        expect(tema.textTheme.titleLarge?.fontWeight, FontWeight.w600);
        expect(tema.textTheme.bodyMedium?.fontWeight, FontWeight.w400);
        for (final estilo in [
          tema.filledButtonTheme.style,
          tema.outlinedButtonTheme.style,
          tema.textButtonTheme.style,
        ]) {
          final rotulo = estilo?.textStyle?.resolve({});
          expect(rotulo?.fontFamily, 'Manrope');
          expect(rotulo?.fontWeight, FontWeight.w600);
        }
      }
    }
  });

  test(
    'Lê preferências antigas ou desconhecidas com valores iniciais seguros',
    () {
      final visual = PreferenciasVisuais.fromJson({
        'modo': 'desconhecido',
        'cor': 123,
        'textoMaior': 'sim',
        'nomeGaragem': '   ',
      });
      expect(visual.toJson(), const PreferenciasVisuais().toJson());
      expect(() => PreferenciasVisuais.fromJson([]), throwsFormatException);
    },
  );

  test('Guarda e recupera o aspeto sem alterar a garagem', () async {
    const visual = PreferenciasVisuais(
      modo: ThemeMode.dark,
      cor: CorApp.azul,
      textoMaior: true,
      nomeGaragem: 'Garagem do Fernando',
    );
    await GaragemStorage().guardar([
      const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
    ]);
    final antes = await SharedPreferencesAsync().getString(
      GaragemStorage.chave,
    );
    await AparenciaStorage().guardar(visual);
    expect((await AparenciaStorage().carregar()).toJson(), visual.toJson());
    expect(
      await SharedPreferencesAsync().getString(GaragemStorage.chave),
      antes,
    );
  });

  testWidgets('Aplica o aspeto e recupera as escolhas ao reiniciar', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _abrirAspeto(tester);
    await tester.enterText(
      find.byKey(const ValueKey('nomeGaragem')),
      'Garagem do Fernando',
    );
    await _tocar(tester, 'modo-dark');
    await _tocar(tester, 'cor-azul');
    await _tocar(tester, 'textoMaior');
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.system,
    );
    expect(
      await SharedPreferencesAsync().getString(AparenciaStorage.chave),
      isNull,
    );
    await _tocar(tester, 'aplicarAspeto');
    expect(find.byType(PersonalizarAspetoDialog), findsNothing);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(find.text('Garagem do Fernando'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    final guardado = await AparenciaStorage().carregar();
    expect(guardado.cor, CorApp.azul);
    expect(guardado.textoMaior, isTrue);
    expect(find.text('Garagem do Fernando'), findsOneWidget);
    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
      ThemeMode.dark,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Repor só altera o rascunho até se carregar em Aplicar', (
    tester,
  ) async {
    const inicial = PreferenciasVisuais(
      modo: ThemeMode.dark,
      cor: CorApp.violeta,
      nomeGaragem: 'A minha frota',
    );
    await AparenciaStorage().guardar(inicial);
    final antes = await SharedPreferencesAsync().getString(
      AparenciaStorage.chave,
    );
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _abrirAspeto(tester);
    await _tocar(tester, 'reporAspeto');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(find.text('A minha frota'), findsOneWidget);
    expect(
      await SharedPreferencesAsync().getString(AparenciaStorage.chave),
      antes,
    );
    await _abrirAspeto(tester);
    await _tocar(tester, 'reporAspeto');
    await _tocar(tester, 'aplicarAspeto');
    expect(
      (await AparenciaStorage().carregar()).toJson(),
      const PreferenciasVisuais().toJson(),
    );
    expect(find.text('A minha garagem'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Uma falha de gravação conserva as escolhas e permite repetir', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _abrirAspeto(tester);
    await _tocar(tester, 'cor-coral');
    preferencias.falharAspeto = true;
    await _tocar(tester, 'aplicarAspeto');
    expect(find.byType(PersonalizarAspetoDialog), findsOneWidget);
    expect(
      find.text('Não foi possível guardar o aspeto. Tenta novamente.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<ChoiceChip>(find.byKey(const ValueKey('cor-coral')))
          .selected,
      isTrue,
    );
    expect(
      await SharedPreferencesAsync().getString(AparenciaStorage.chave),
      isNull,
    );
    preferencias.falharAspeto = false;
    await _tocar(tester, 'aplicarAspeto');
    expect((await AparenciaStorage().carregar()).cor, CorApp.coral);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Evita gravações repetidas e bloqueia o fecho enquanto guarda', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _abrirAspeto(tester);
    final conclusao = Completer<void>();
    preferencias.gravacaoPendente = conclusao;
    final aplicar = find.byKey(const ValueKey('aplicarAspeto'));
    await tester.tap(aplicar);
    await tester.pump();
    expect(tester.widget<FilledButton>(aplicar).onPressed, isNull);
    await tester.tap(aplicar);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(preferencias.escritasAspeto, 1);
    expect(find.byType(PersonalizarAspetoDialog), findsOneWidget);
    conclusao.complete();
    await tester.pumpAndSettle();
    expect(find.byType(PersonalizarAspetoDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Um aspeto inválido não impede abrir ou preservar a garagem', (
    tester,
  ) async {
    await SharedPreferencesAsync().setString(
      AparenciaStorage.chave,
      '{inválido',
    );
    await GaragemStorage().guardar([
      const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
    ]);
    final garagem = await SharedPreferencesAsync().getString(
      GaragemStorage.chave,
    );
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    expect(find.text('BMW 318d'), findsOneWidget);
    await _abrirAspeto(tester);
    expect(
      find.textContaining('Não foi possível ler o aspeto guardado.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(
      await SharedPreferencesAsync().getString(AparenciaStorage.chave),
      '{inválido',
    );
    expect(
      await SharedPreferencesAsync().getString(GaragemStorage.chave),
      garagem,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Adapta os cartões a ecrã pequeno e texto aumentado nos dois temas',
    (tester) async {
      tester.view.physicalSize = const Size(320, 780);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await GaragemStorage().guardar([
        Veiculo(
          nome: 'Moto elétrica de passeio',
          matricula: 'AA-00-BB',
          tipo: TipoVeiculo.moto,
          numeroIdentificacao: 'ABC12345678901234',
          seguroAte: DateTime(2030, 7, 14),
          proximaInspecao: DateTime(2030, 8, 12),
        ),
      ]);
      for (final modo in [ThemeMode.light, ThemeMode.dark]) {
        await AparenciaStorage().guardar(
          PreferenciasVisuais(
            modo: modo,
            textoMaior: true,
            nomeGaragem: 'A garagem da família',
          ),
        );
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        await tester.pumpWidget(
          MyApp(iniciarNaGaragem: true, agora: () => DateTime(2030, 8, 1)),
        );
        await tester.pumpAndSettle();
        expect(find.text('Moto elétrica de passeio'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets('O modo Sistema acompanha a iluminação do dispositivo', (
    tester,
  ) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(GaragemPage))).brightness,
      Brightness.dark,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.byType(GaragemPage))).brightness,
      Brightness.light,
    );
    expect(
      jsonDecode(
        await SharedPreferencesAsync().getString(AparenciaStorage.chave) ??
            '{}',
      ),
      isEmpty,
    );
    expect(tester.takeException(), isNull);
  });
}
