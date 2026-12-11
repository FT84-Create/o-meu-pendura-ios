import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/main.dart';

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
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Mostra e copia o diagnóstico sem os dados preenchidos no formulário',
    (tester) async {
      String? copiado;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (chamada) async {
          if (chamada.method == 'Clipboard.setData') {
            copiado = (chamada.arguments as Map)['text'] as String;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      final contas = GestorContas(
        falhaLigacao: 'Não foi possível iniciar as contas nesta versão.',
        diagnosticoLigacao: 'firebase/firebase_core/duplicate-app',
      );
      addTearDown(contas.dispose);
      await tester.pumpWidget(MyApp(contas: contas));
      await tester.pumpAndSettle();
      await tocar(tester, 'abrirContaInicio');
      expect(find.byKey(const ValueKey('diagnosticoContas')), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('emailConta')),
        'privado@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('palavraPasseConta')),
        'PalavraPassePrivada123',
      );
      await tocar(tester, 'copiarDiagnosticoContas');
      expect(copiado, contains('firebase/firebase_core/duplicate-app'));
      expect(copiado, isNot(contains('privado@example.com')));
      expect(copiado, isNot(contains('PalavraPassePrivada123')));
      expect(
        tester
            .widget<FilledButton>(find.byKey(const ValueKey('submeterConta')))
            .onPressed,
        isNull,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
