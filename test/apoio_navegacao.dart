import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

/// Constrói os filhos de listas preguiçosas e espera pelo novo layout antes
/// de tocar. Um elemento existente pode continuar fora da área de interação.
Future<void> tocarElemento(WidgetTester tester, Finder alvo) async {
  if (alvo.evaluate().isEmpty) {
    final lista = find.byType(Scrollable).last;
    await tester.scrollUntilVisible(alvo, 200, scrollable: lista);
  } else {
    await tester.ensureVisible(alvo);
  }
  await tester.pumpAndSettle();
  expect(alvo, findsOneWidget);
  expect(alvo.hitTestable(), findsOneWidget);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}
