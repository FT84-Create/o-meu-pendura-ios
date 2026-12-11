import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/boas_vindas.dart';
import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/eliminar_conta_page.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';

import 'apoio_contas.dart';
import 'apoio_copias.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late FonteContasTeste fonte;
  late GestorContas contas;
  late FotosMemoriaCopia fotos;
  late DocumentosMemoriaCopia documentos;

  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    fonte = FonteContasTeste(
      inicial: const PerfilUtilizador(
        id: 'conta-a',
        email: 'teste@example.com',
        nome: 'Conta A',
        emailConfirmado: true,
      ),
    );
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
    fotos = FotosMemoriaCopia()..dados['foto-original'] = fotografiaCopia();
    documentos = DocumentosMemoriaCopia()
      ..dados['documento-original'] = documentoCopia();
    await GaragemStorage(utilizadorId: 'conta-a').guardar([veiculoCopia()]);
    await GaragemStorage().guardar([
      const Veiculo(nome: 'Carro de convidado', matricula: ''),
    ]);
  });

  tearDown(() async {
    binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    contas.dispose();
    await fonte.fechar();
  });

  Future<void> tocar(WidgetTester tester, String chave) async {
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    expect(alvo.hitTestable(), findsOneWidget);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(WidgetTester tester) async {
    await tester.pumpWidget(
      MyApp(
        contas: contas,
        fotos: fotos,
        documentos: documentos,
        iniciarNaGaragem: true,
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, 'abrirContaGaragem');
    await tocar(tester, 'abrirEliminarConta');
    expect(find.byType(EliminarContaPage), findsOneWidget);
  }

  Future<void> confirmar(WidgetTester tester) async {
    await tester.enterText(
      find.byKey(const ValueKey('palavraPasseEliminarConta')),
      'PalavraPasse123',
    );
    await tocar(tester, 'aceitarEliminacaoConta');
    await tocar(tester, 'confirmarEliminacaoConta');
  }

  testWidgets(
    'Exige confirmação e palavra-passe, e cancelar conserva os dados',
    (tester) async {
      await abrir(tester);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('confirmarEliminacaoConta')),
            )
            .onPressed,
        isNull,
      );
      await tocar(tester, 'aceitarEliminacaoConta');
      await tocar(tester, 'confirmarEliminacaoConta');
      expect(
        find.text('Indica a tua palavra-passe para confirmar.'),
        findsOneWidget,
      );
      expect(fonte.eliminacoes, 0);
      await tocar(tester, 'cancelarEliminacaoConta');
      expect(find.byType(EliminarContaPage), findsNothing);
      expect(contas.perfil?.id, 'conta-a');
      expect(
        await GaragemStorage(utilizadorId: 'conta-a').carregar(),
        hasLength(1),
      );
      expect(fotos.eliminados, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma palavra-passe recusada conserva a garagem e permite tentar novamente',
    (tester) async {
      await abrir(tester);
      fonte.falha = const FalhaConta(
        'O email ou a palavra-passe não estão corretos.',
      );
      await confirmar(tester);
      expect(find.byType(EliminarContaPage), findsOneWidget);
      expect(find.byKey(const ValueKey('erroEliminarConta')), findsOneWidget);
      expect(contas.perfil?.id, 'conta-a');
      expect(
        await GaragemStorage(utilizadorId: 'conta-a').carregar(),
        hasLength(1),
      );
      expect(fotos.eliminados, isEmpty);
      expect(documentos.eliminados, isEmpty);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('palavraPasseEliminarConta')),
            )
            .controller!
            .text,
        isEmpty,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Eliminar fecha a conta, apaga o seu perfil e mantém a garagem de convidado',
    (tester) async {
      await abrir(tester);
      await confirmar(tester);
      expect(fonte.eliminacoes, 1);
      expect(contas.convidado, isTrue);
      expect(find.byType(BoasVindasPage), findsOneWidget);
      expect(find.byType(EliminarContaPage), findsNothing);
      expect(find.textContaining('Conta eliminada.'), findsOneWidget);
      expect(await GaragemStorage(utilizadorId: 'conta-a').carregar(), isEmpty);
      expect(fotos.dados, isEmpty);
      expect(documentos.dados, isEmpty);
      await tocar(tester, 'entrarNaGaragem');
      expect(find.text('Carro de convidado'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Concluir uma limpeza pendente não repete a eliminação remota', (
    tester,
  ) async {
    await abrir(tester);
    fotos.falharLimpeza = true;
    await confirmar(tester);
    expect(fonte.eliminacoes, 1);
    expect(find.textContaining('ficou pendente'), findsOneWidget);
    expect(find.byKey(const ValueKey('concluirLimpezaLocal')), findsOneWidget);
    fotos.falharLimpeza = false;
    await tocar(tester, 'concluirLimpezaLocal');
    expect(find.text('Limpeza local concluída.'), findsOneWidget);
    expect(find.byKey(const ValueKey('concluirLimpezaLocal')), findsNothing);
    expect(fonte.eliminacoes, 1);
    expect(await GaragemStorage(utilizadorId: 'conta-a').carregar(), isEmpty);
    expect(fotos.dados, isEmpty);
    expect(documentos.dados, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
