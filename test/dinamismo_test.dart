import 'package:flutter/gestures.dart' as gestures;
import 'package:flutter/services.dart' as services;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/cenario_inicio.dart';
import 'package:o_meu_pendura/ceu_estrelado.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/garagem_visual.dart';

Widget _ceu({bool reduzir = false, bool ativo = true, Widget? child}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: reduzir),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: TickerMode(
        enabled: ativo,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?child,
            const CeuEstrelado(cenario: CenarioInicio.desportivo),
          ],
        ),
      ),
    ),
  );
}

Widget _cartao({
  bool reduzir = false,
  FocusNode? foco,
  required VoidCallback onOpcoes,
}) {
  return MaterialApp(
    theme: criarTema(const PreferenciasVisuais(), Brightness.light),
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduzir),
      child: child!,
    ),
    home: Scaffold(
      body: Center(
        child: SizedBox(
          width: 320,
          child: CartaoVeiculo(
            veiculo: const Veiculo(nome: 'A minha moto', matricula: 'AA-00-BB'),
            menu: IconButton(
              key: const ValueKey('opcoes'),
              focusNode: foco,
              onPressed: onOpcoes,
              icon: const Icon(Icons.more_vert),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('O céu para e retoma com a preferência de reduzir animações', (
    tester,
  ) async {
    await tester.pumpWidget(_ceu());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));

    await tester.pumpWidget(_ceu(reduzir: true));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(_ceu());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('O céu não continua a animar fora de vista ou em segundo plano', (
    tester,
  ) async {
    addTearDown(() {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
    await tester.pumpWidget(_ceu());
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(_ceu(ativo: false));
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);

    await tester.pumpWidget(_ceu());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pumpAndSettle();
    expect(tester.binding.transientCallbackCount, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('As estrelas sobre um botão não intercetam os toques', (
    tester,
  ) async {
    var toques = 0;
    await tester.pumpWidget(
      _ceu(
        child: Center(
          child: GestureDetector(
            onTap: () => toques++,
            child: const SizedBox(
              key: ValueKey('entrada'),
              width: 120,
              height: 60,
              child: ColoredBox(color: Colors.white),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const ValueKey('entrada')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(toques, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('O cartão responde ao rato e ao toque sem bloquear as opções', (
    tester,
  ) async {
    var cliques = 0;
    await tester.pumpWidget(_cartao(onOpcoes: () => cliques++));
    await tester.pumpAndSettle();
    final cartao = find.byType(Card);
    final largura = tester.getRect(cartao).width;
    final rato = await tester.createGesture(
      kind: gestures.PointerDeviceKind.mouse,
    );
    await rato.addPointer(location: const Offset(1, 1));
    addTearDown(rato.removePointer);
    await rato.moveTo(tester.getCenter(cartao));
    await tester.pumpAndSettle();
    expect(tester.getRect(cartao).width, greaterThan(largura));
    await rato.moveTo(const Offset(1, 1));
    await tester.pumpAndSettle();
    expect(tester.getRect(cartao).width, closeTo(largura, 0.01));

    final toque = await tester.startGesture(tester.getCenter(cartao));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.getRect(cartao).width, lessThan(largura));
    await toque.cancel();
    await tester.pumpAndSettle();
    expect(tester.getRect(cartao).width, closeTo(largura, 0.01));
    await tester.tap(find.byKey(const ValueKey('opcoes')));
    await tester.pumpAndSettle();
    expect(cliques, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('O realce mantém as opções utilizáveis com teclado', (
    tester,
  ) async {
    final foco = FocusNode();
    addTearDown(foco.dispose);
    var cliques = 0;
    await tester.pumpWidget(_cartao(foco: foco, onOpcoes: () => cliques++));
    await tester.pumpAndSettle();
    final largura = tester.getRect(find.byType(Card)).width;
    await tester.sendKeyEvent(services.LogicalKeyboardKey.tab);
    await tester.pumpAndSettle();
    expect(foco.hasFocus, isTrue);
    expect(tester.getRect(find.byType(Card)).width, greaterThan(largura));
    await tester.sendKeyEvent(services.LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(cliques, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Reduzir animações mantém o tamanho do cartão ao interagir', (
    tester,
  ) async {
    await tester.pumpWidget(_cartao(reduzir: true, onOpcoes: () {}));
    await tester.pumpAndSettle();
    final cartao = find.byType(Card);
    final antes = tester.getRect(cartao);
    final toque = await tester.startGesture(tester.getCenter(cartao));
    await tester.pumpAndSettle();
    expect(tester.getRect(cartao), antes);
    await toque.up();
    await tester.pumpAndSettle();
    expect(tester.getRect(cartao), antes);
    expect(tester.binding.transientCallbackCount, 0);
    expect(tester.takeException(), isNull);
  });
}
