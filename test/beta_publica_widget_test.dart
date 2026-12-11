import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/acesso_beta.dart';
import 'package:o_meu_pendura/boas_vindas.dart';
import 'package:o_meu_pendura/consulta_beta_page.dart';
import 'package:o_meu_pendura/conta_page.dart';
import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/copias_seguranca_page.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';

import 'apoio_contas.dart';
import 'apoio_navegacao.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FonteContasTeste fonte;
  late GestorContas contas;
  late GestorAcessoBeta acesso;
  var permitido = true;
  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    fonte = FonteContasTeste();
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
    permitido = true;
    acesso = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async => RespostaAcessoBeta(
        permitido: permitido,
        servidor: DateTime.utc(2027, 1, 1),
        fimExclusivo: DateTime.utc(2027, 2, 1),
        mensagem: 'Teste suspenso.',
      ),
    );
  });
  tearDown(() async {
    acesso.dispose();
    contas.dispose();
    await fonte.fechar();
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
  });
  Future<void> tocar(WidgetTester tester, String chave) async {
    await tocarElemento(tester, find.byKey(ValueKey(chave)));
  }

  testWidgets(
    'BETA impede entrada convidada mesmo com início direto na garagem',
    (tester) async {
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Anterior', matricula: 'A'),
      ]);
      await tester.pumpWidget(
        MyApp(contas: contas, acessoBeta: acesso, iniciarNaGaragem: true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(BoasVindasPage), findsOneWidget);
      expect(find.byKey(const ValueKey('entrarNaGaragem')), findsNothing);
      await tocar(tester, 'consultarDadosConvidado');
      expect(find.byType(ConsultaBetaPage), findsOneWidget);
      expect(find.text('Anterior'), findsOneWidget);
      await tocar(tester, 'exportarDadosBeta');
      expect(find.byType(CopiasSegurancaPage), findsOneWidget);
      expect(find.byKey(const ValueKey('escolherCopia')), findsNothing);
      expect(find.byKey(const ValueKey('restaurarCopia')), findsNothing);
      expect(find.byKey(const ValueKey('exportarCopia')), findsOneWidget);
      expect((await GaragemStorage().carregar()).single.nome, 'Anterior');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Conta obrigatória não oferece continuar como convidado', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(contas: contas, acessoBeta: acesso));
    await tester.pumpAndSettle();
    await tocar(tester, 'abrirContaInicio');
    expect(find.byType(ContaPage), findsOneWidget);
    expect(find.byKey(const ValueKey('continuarConvidadoConta')), findsNothing);
    expect(find.byKey(const ValueKey('criarConta')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Perda de acesso fecha páginas abertas e mantém consulta e conta',
    (tester) async {
      await contas.entrar('teste@example.com', 'segredo123');
      final uid = contas.perfil!.id;
      await GaragemStorage(utilizadorId: uid)
          .guardar([const Veiculo(nome: 'Conta A', matricula: 'AA')]);
      await tester.pumpWidget(
        MyApp(contas: contas, acessoBeta: acesso, iniciarNaGaragem: true),
      );
      await tester.pumpAndSettle();
      expect(find.byType(GaragemPage), findsOneWidget);
      await tocar(tester, 'abrirCopiasSeguranca');
      expect(find.byType(CopiasSegurancaPage), findsOneWidget);
      permitido = false;
      await acesso.verificar();
      await tester.pumpAndSettle();
      expect(find.byType(CopiasSegurancaPage), findsNothing);
      expect(find.byType(ConsultaBetaPage), findsOneWidget);
      expect(find.text('Conta A'), findsOneWidget);
      await tester.tap(find.byTooltip('A minha conta'));
      await tester.pumpAndSettle();
      expect(find.byType(ContaPage), findsOneWidget);
      expect(find.byKey(const ValueKey('abrirEliminarConta')), findsOneWidget);
      expect(
        (await GaragemStorage(utilizadorId: uid).carregar()).single.nome,
        'Conta A',
      );
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Símbolo reduzido e aviso BETA ficam no rodapé sem sobrepor botões',
    (tester) async {
      tester.view.physicalSize = const Size(400, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MyApp(contas: contas, acessoBeta: acesso));
      await tester.pumpAndSettle();
      final simbolo = find.byKey(const ValueKey('simboloMarcaInicio'));
      expect(tester.widget<Opacity>(simbolo).opacity, 0.8);
      final retangulo = tester.getRect(simbolo);
      expect(retangulo.width, closeTo(57.6, 0.01));
      expect(retangulo.height, closeTo(57.6, 0.01));
      expect(retangulo.right, 380);
      expect(retangulo.bottom, 744);
      final rodape = find.byKey(const ValueKey('rodapeInicioBeta'));
      final aviso = find.byKey(const ValueKey('avisoTestePublico'));
      expect(find.descendant(of: rodape, matching: aviso), findsOneWidget);
      expect(tester.widget<Text>(aviso).style?.fontSize, 11);
      expect(
        find.text(
          'A contagem Android é opcional. Escolhe em Privacidade e preferências.',
        ),
        findsNothing,
      );
      final botao = find.byKey(const ValueKey('abrirContaInicio'));
      await tester.ensureVisible(botao);
      await tester.pumpAndSettle();
      expect(tester.getRect(botao).overlaps(tester.getRect(simbolo)), isFalse);
      expect(tester.takeException(), isNull);
    },
  );
}
