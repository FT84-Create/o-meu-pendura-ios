import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/ajuda_page.dart';
import 'package:o_meu_pendura/apoio.dart';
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

  Future<void> tamanho(WidgetTester tester, Size dimensoes) async {
    await tester.binding.setSurfaceSize(dimensoes);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, Finder alvo) async {
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  void verificarArea(
    WidgetTester tester,
    double larguraJanela,
    double larguraApp,
  ) {
    final pagina = find.byType(Scaffold);
    expect(pagina, findsOneWidget);
    final retangulo = tester.getRect(pagina);
    expect(retangulo.width, closeTo(larguraApp, 0.01));
    expect(retangulo.center.dx, closeTo(larguraJanela / 2, 0.01));
    expect(
      MediaQuery.sizeOf(tester.element(pagina)).width,
      closeTo(larguraApp, 0.01),
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets('Início, garagem e ajuda ficam centrados numa janela grande', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tamanho(tester, const Size(1920, 1080));
    await tester.pumpWidget(MyApp(lerInformacoesApp: lerInformacoes));
    await tester.pumpAndSettle();
    verificarArea(tester, 1920, 1120);

    await tocar(tester, find.byKey(const ValueKey('entrarNaGaragem')));
    verificarArea(tester, 1920, 1120);
    await tocar(tester, find.byKey(const ValueKey('abrirAjuda')));
    expect(find.byType(AjudaPage), findsOneWidget);
    verificarArea(tester, 1920, 1120);
    await tocar(tester, find.byType(BackButton));
    expect(find.byType(GaragemPage), findsOneWidget);
    verificarArea(tester, 1920, 1120);
  });

  testWidgets('Redimensionar mantém a página aberta e o texto do formulário', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tamanho(tester, const Size(1920, 1080));
    await tester.pumpWidget(MyApp(lerInformacoesApp: lerInformacoes));
    await tester.pumpAndSettle();
    await tocar(tester, find.byKey(const ValueKey('abrirAjuda')));
    await tocar(tester, find.byKey(const ValueKey('enviarOpiniao')));
    final campo = find.byKey(const ValueKey('mensagemApoio'));
    const texto = 'O meu rascunho deve continuar disponível.';
    await tester.enterText(campo, texto);

    for (final largura in [390.0, 1000.0, 1920.0]) {
      await tamanho(tester, Size(largura, 844));
      expect(find.byType(MensagemApoioPage), findsOneWidget);
      expect(tester.widget<TextFormField>(campo).controller!.text, texto);
      verificarArea(tester, largura, largura > 1120 ? 1120 : largura);
    }
  });

  testWidgets('O formulário de veículo abre dentro da área enquadrada', (
    tester,
  ) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tamanho(tester, const Size(1920, 1080));
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    final area = tester.getRect(find.byType(Scaffold));
    await tocar(tester, find.text('Adicionar veículo'));
    final dialogo = find.byType(Dialog);
    expect(dialogo, findsOneWidget);
    final retangulo = tester.getRect(dialogo);
    expect(retangulo.left, greaterThanOrEqualTo(area.left));
    expect(retangulo.right, lessThanOrEqualTo(area.right));
    expect(retangulo.center.dx, closeTo(area.center.dx, 0.01));
    expect(tester.takeException(), isNull);
  });
}
