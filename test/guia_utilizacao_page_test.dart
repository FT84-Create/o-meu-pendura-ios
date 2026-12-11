import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/ajuda_page.dart';
import 'package:o_meu_pendura/apoio.dart';
import 'package:o_meu_pendura/boas_vindas.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/guia_utilizacao.dart';
import 'package:o_meu_pendura/guia_utilizacao_page.dart';
import 'package:o_meu_pendura/icone_app.dart';
import 'package:o_meu_pendura/main.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<InformacoesApoio> lerInformacoes() async =>
      const InformacoesApoio(versao: '0.1.0', plataforma: 'Web · Windows');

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

  Future<void> escolherTema(WidgetTester tester, String tema) async {
    await tocar(tester, 'escolherTemaGuia');
    final alvo = find.byKey(ValueKey('temaGuia-$tema'));
    await tester.scrollUntilVisible(
      alvo,
      250,
      scrollable: find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byType(Scrollable),
      ),
    );
    // scrollUntilVisible pode terminar com um salto ainda por desenhar.
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(tester.element(alvo), alignment: 0.5);
    await tester.pumpAndSettle();
    expect(alvo.hitTestable(), findsOneWidget);
    await tester.tap(alvo.hitTestable());
    await tester.pumpAndSettle();
  }

  void verificarProgresso(WidgetTester tester, int passo) {
    final dados = tester
        .getSemantics(find.byType(LinearProgressIndicator))
        .getSemanticsData();
    expect(
      dados.label,
      'Progresso do guia: passo $passo de ${passosGuia.length}',
    );
    expect(
      double.tryParse(dados.value.replaceAll('%', '')),
      ((passo / passosGuia.length) * 100).round().toDouble(),
    );
  }

  testWidgets(
    'O guia abre no início, permite voltar e termina sem alterar a garagem',
    (tester) async {
      // testWidgets gere a acessibilidade e liberta o recurso antes das
      // verificações finais. Um addTearDown manual seria executado depois.
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Carro guardado', matricula: 'AA-00-BB'),
      ]);
      final antes = await SharedPreferencesAsync().getString(
        GaragemStorage.chave,
      );
      await tester.pumpWidget(MyApp(lerInformacoesApp: lerInformacoes));
      await tester.pumpAndSettle();
      expect(find.byType(GuiaUtilizacaoPage), findsNothing);
      expect(
        find.descendant(
          of: find.byType(BoasVindasPage),
          matching: find.byType(IconeApp),
        ),
        findsOneWidget,
      );

      await tocar(tester, 'abrirGuiaInicio');
      expect(find.text('Escolhe como queres entrar'), findsOneWidget);
      verificarProgresso(tester, 1);
      expect(
        tester
            .widget<OutlinedButton>(find.byKey(const ValueKey('anteriorGuia')))
            .onPressed,
        isNull,
      );
      await tocar(tester, 'seguinteGuia');
      expect(find.text('Adiciona a primeira viatura'), findsOneWidget);
      verificarProgresso(tester, 2);
      await tocar(tester, 'anteriorGuia');
      expect(find.text('Escolhe como queres entrar'), findsOneWidget);
      verificarProgresso(tester, 1);

      for (var i = 1; i < passosGuia.length; i++) {
        await tocar(tester, 'seguinteGuia');
        expect(
          find.text('Passo ${i + 1} de ${passosGuia.length}'),
          findsOneWidget,
        );
        verificarProgresso(tester, i + 1);
      }
      expect(find.text('Concluir guia'), findsOneWidget);
      await tocar(tester, 'seguinteGuia');
      expect(find.byType(BoasVindasPage), findsOneWidget);
      expect(find.byType(GuiaUtilizacaoPage), findsNothing);
      expect(
        await SharedPreferencesAsync().getString(GaragemStorage.chave),
        antes,
      );
      expect(tester.takeException(), isNull);
    },
    semanticsEnabled: true,
  );

  testWidgets(
    'A ajuda permite abrir o guia e consultar diretamente a cópia de segurança',
    (tester) async {
      await tester.pumpWidget(
        MyApp(lerInformacoesApp: lerInformacoes, iniciarNaGaragem: true),
      );
      await tester.pumpAndSettle();
      await tocar(tester, 'abrirAjuda');
      await tocar(tester, 'abrirGuiaAjuda');
      await escolherTema(tester, 'copia');
      expect(find.text('Faz uma cópia de segurança'), findsOneWidget);
      expect(
        find.textContaining(
          'A restauração substitui a garagem do perfil ativo',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('não transfere automaticamente os veículos'),
        findsOneWidget,
      );
      expect(find.byType(BottomSheet), findsNothing);

      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(AjudaPage), findsOneWidget);
      expect(find.byType(GuiaUtilizacaoPage), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Texto ampliado mantém os passos e o índice utilizáveis num ecrã estreito',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 740));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(textScaler: TextScaler.linear(2)),
            child: child!,
          ),
          home: const GuiaUtilizacaoPage(),
        ),
      );
      await tester.pumpAndSettle();
      await escolherTema(tester, 'copia');
      final anterior = tester.getRect(
        find.byKey(const ValueKey('anteriorGuia')),
      );
      final seguinte = tester.getRect(
        find.byKey(const ValueKey('seguinteGuia')),
      );
      expect(seguinte.top, greaterThan(anterior.bottom));
      expect(seguinte.right, lessThanOrEqualTo(360));
      expect(seguinte.bottom, lessThanOrEqualTo(740));
      expect(tester.takeException(), isNull);

      await tocar(tester, 'seguinteGuia');
      expect(find.text('Personaliza e organiza a garagem'), findsOneWidget);
      await tester.binding.setSurfaceSize(const Size(1920, 1080));
      await tester.pumpAndSettle();
      expect(find.text('Personaliza e organiza a garagem'), findsOneWidget);
      expect(
        tester.getSize(find.byKey(const ValueKey('conteudoGuia'))).width,
        lessThanOrEqualTo(760),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
