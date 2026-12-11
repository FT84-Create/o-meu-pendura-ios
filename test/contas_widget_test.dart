import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/legais_page.dart';

import 'apoio_contas.dart';
import 'apoio_navegacao.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FonteContasTeste fonte;
  late GestorContas contas;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    fonte = FonteContasTeste();
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
  });
  tearDown(() async {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    contas.dispose();
    await fonte.fechar();
  });

  Future<void> tocar(WidgetTester tester, String chave) async {
    await tocarElemento(tester, find.byKey(ValueKey(chave)));
  }

  testWidgets(
    'Entra como convidado e recupera o veículo anterior sem criar conta',
    (tester) async {
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Carro anterior', matricula: ''),
      ]);
      await tester.pumpWidget(MyApp(contas: contas));
      await tester.pumpAndSettle();
      expect(find.text('Continuar como convidado'), findsOneWidget);
      await tocar(tester, 'entrarNaGaragem');
      expect(find.text('Carro anterior'), findsOneWidget);
      expect(fonte.entradas, 0);
      expect(fonte.criacoes, 0);
    },
  );

  testWidgets('Valida a confirmação da palavra-passe antes de criar conta', (
    tester,
  ) async {
    await tester.pumpWidget(MyApp(contas: contas));
    await tester.pumpAndSettle();
    await tocar(tester, 'abrirContaInicio');
    await tocar(tester, 'criarConta');
    await tester.enterText(find.byKey(const ValueKey('nomeConta')), 'Fernando');
    await tester.enterText(
      find.byKey(const ValueKey('emailConta')),
      'teste@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('palavraPasseConta')),
      'UmaPalavraPasse123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('confirmacaoPalavraPasse')),
      'OutraPalavraPasse123',
    );
    await tocar(tester, 'submeterConta');
    expect(find.text('As palavras-passe não coincidem.'), findsOneWidget);
    expect(fonte.criacoes, 0);
  });

  testWidgets(
    'Login pelo formulário muda de garagem e fecha a página de entrada',
    (tester) async {
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Carro de convidado', matricula: ''),
      ]);
      await GaragemStorage(utilizadorId: 'conta-a')
          .guardar([const Veiculo(nome: 'Carro da conta', matricula: '')]);
      await tester.pumpWidget(MyApp(contas: contas));
      await tester.pumpAndSettle();
      await tocar(tester, 'abrirContaInicio');
      await tester.enterText(
        find.byKey(const ValueKey('emailConta')),
        'teste@example.com',
      );
      await tester.enterText(
        find.byKey(const ValueKey('palavraPasseConta')),
        'UmaPalavraPasse123',
      );
      await tocar(tester, 'submeterConta');
      expect(find.text('Carro da conta'), findsOneWidget);
      expect(find.text('Carro de convidado'), findsNothing);
      expect(find.byKey(const ValueKey('emailConta')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Terminar sessão retira os dados da conta e mantém a garagem de convidado',
    (tester) async {
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Carro de convidado', matricula: ''),
      ]);
      await GaragemStorage(utilizadorId: 'conta-a')
          .guardar([const Veiculo(nome: 'Carro da conta', matricula: '')]);
      await contas.entrar('teste@example.com', 'UmaPalavraPasse123');
      await tester.pumpWidget(MyApp(contas: contas, iniciarNaGaragem: true));
      await tester.pumpAndSettle();
      expect(find.text('Carro da conta'), findsOneWidget);
      await tocar(tester, 'abrirContaGaragem');
      expect(
        find.byKey(const ValueKey('infoContagemAndroidConta')),
        findsOneWidget,
      );
      await tocar(tester, 'abrirPrivacidadeConta');
      expect(find.byType(PreferenciasPrivacidadePage), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tocar(tester, 'terminarSessao');
      expect(find.text('Carro da conta'), findsNothing);
      await tocar(tester, 'entrarNaGaragem');
      expect(find.text('Carro de convidado'), findsOneWidget);
      expect(
        (await GaragemStorage(utilizadorId: 'conta-a').carregar()).single.nome,
        'Carro da conta',
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Serviço de contas indisponível não bloqueia o acesso como convidado',
    (tester) async {
      final indisponivel = GestorContas();
      await tester.pumpWidget(MyApp(contas: indisponivel));
      await tester.pumpAndSettle();
      await tocar(tester, 'abrirContaInicio');
      expect(
        find.textContaining('Não foi possível ligar ao serviço de contas'),
        findsOneWidget,
      );
      await tocar(tester, 'continuarConvidadoConta');
      expect(find.byType(GaragemPage), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      indisponivel.dispose();
    },
  );
}
