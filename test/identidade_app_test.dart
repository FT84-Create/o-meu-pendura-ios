import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/ajuda_page.dart';
import 'package:o_meu_pendura/apoio.dart';
import 'package:o_meu_pendura/identidade_app.dart';
import 'package:o_meu_pendura/main.dart';

import 'apoio_navegacao.dart';

class _SemImagensMarca extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    throw FlutterError('Imagem da marca indisponível para este teste.');
  }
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

  testWidgets('A entrada usa só o símbolo e o nome BETA TEST', (tester) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(
      tester.widget<MarcaTrinisat>(find.byType(MarcaTrinisat)).simbolo,
      isTrue,
    );
    expect(find.text(versaoBetaApp), findsOneWidget);
    expect(find.text(direitosApp), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'As informações mostram o logótipo completo e abrem os direitos e as licenças',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: AjudaPage(
            lerInformacoes: () async => const InformacoesApoio(
              versao: '0.2.1',
              compilacao: '2',
              plataforma: 'Android',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.widget<MarcaTrinisat>(find.byType(MarcaTrinisat)).simbolo,
        isFalse,
      );
      final direitos = find.byKey(const ValueKey('abrirDireitosAutor'));
      await tocarElemento(tester, direitos);
      expect(find.byType(DireitosAutorPage), findsOneWidget);
      expect(find.text(avisoDireitosApp), findsOneWidget);
      final licencas = find.byKey(const ValueKey('licencasDireitosAutor'));
      await tocarElemento(tester, licencas);
      expect(find.byType(LicensePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('A marca não cria overflow num ecrã pequeno com texto ampliado', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: const TextScaler.linear(2)),
            child: const DireitosAutorPage(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(MarcaTrinisat), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Sem logótipo, os direitos continuam legíveis e as licenças acessíveis',
    (tester) async {
      await tester.pumpWidget(
        DefaultAssetBundle(
          bundle: _SemImagensMarca(),
          child: const MaterialApp(home: DireitosAutorPage()),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('fallbackMarcaTrinisat')),
        findsOneWidget,
      );
      expect(find.text(marcaApp), findsOneWidget);
      expect(find.text(direitosApp), findsOneWidget);
      expect(find.text(avisoDireitosApp), findsOneWidget);
      expect(tester.takeException(), isNull);
      final licencas = find.byKey(const ValueKey('licencasDireitosAutor'));
      await tocarElemento(tester, licencas);
      expect(find.byType(LicensePage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
