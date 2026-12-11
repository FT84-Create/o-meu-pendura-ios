import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/ajuda_page.dart';
import 'package:o_meu_pendura/apoio.dart';
import 'package:o_meu_pendura/main.dart';

class _EnvioTeste implements EnvioApoio {
  final pedidos = <MensagemApoio>[];
  Completer<void>? pendente;
  bool falhar = false;
  @override
  Future<void> enviar(MensagemApoio mensagem) async {
    pedidos.add(mensagem);
    await pendente?.future;
    if (falhar) throw const FalhaApoio('Falha simulada. Tenta novamente.');
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const info = InformacoesApoio(
    versao: '1.0.0',
    compilacao: '1',
    plataforma: 'Web · Windows',
  );
  Future<InformacoesApoio> lerInfo() async => info;
  late _EnvioTeste envio;

  setUp(() {
    envio = _EnvioTeste();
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
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> formulario(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MensagemApoioPage(envio: envio, informacoes: Future.value(info)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('O balão está acessível no início e na garagem', (tester) async {
    await tester.pumpWidget(
      MyApp(envioApoio: envio, lerInformacoesApp: lerInfo),
    );
    await tester.pumpAndSettle();
    await tocar(tester, 'abrirAjuda');
    expect(find.text('Ajuda e informações'), findsOneWidget);
    expect(find.text(emailApoio), findsOneWidget);
    // pageBack procura o tooltip inglês; a app está em português.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tocar(tester, 'entrarNaGaragem');
    expect(find.byKey(const ValueKey('abrirAjuda')), findsOneWidget);
    expect(find.text('Adicionar veículo'), findsOneWidget);
    await tocar(tester, 'abrirAjuda');
    expect(find.byType(AjudaPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Comunicar problema abre o formulário com o assunto correto', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: AjudaPage(envio: envio, lerInformacoes: lerInfo),
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, 'comunicarProblema');
    expect(find.text('Problema'), findsOneWidget);
    expect(find.byKey(const ValueKey('mensagemApoio')), findsOneWidget);
  });

  testWidgets('Mensagem curta e email inválido não são enviados', (
    tester,
  ) async {
    await formulario(tester);
    await tester.enterText(
      find.byKey(const ValueKey('mensagemApoio')),
      'Curta',
    );
    await tester.enterText(
      find.byKey(const ValueKey('emailApoio')),
      'invalido',
    );
    await tocar(tester, 'enviarMensagemApoio');
    expect(envio.pedidos, isEmpty);
    expect(find.textContaining('pelo menos 10 caracteres'), findsOneWidget);
    expect(find.textContaining('email válido'), findsOneWidget);
  });

  testWidgets('Sucesso apenas aparece depois da confirmação do servidor', (
    tester,
  ) async {
    envio.pendente = Completer<void>();
    await formulario(tester);
    await tester.enterText(
      find.byKey(const ValueKey('mensagemApoio')),
      'Uma sugestão de teste para a app.',
    );
    final botao = find.byKey(const ValueKey('enviarMensagemApoio'));
    await tester.ensureVisible(botao);
    final enviarNovamente = tester.widget<FilledButton>(botao).onPressed!;
    await tester.tap(botao);
    await tester.pump();
    expect(find.text('Mensagem enviada'), findsNothing);
    expect(envio.pedidos, hasLength(1));
    expect(tester.widget<FilledButton>(botao).onPressed, isNull);
    // Uma ação anterior também não pode duplicar um envio ainda pendente.
    enviarNovamente();
    await tester.pump();
    expect(envio.pedidos, hasLength(1));
    envio.pendente!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Mensagem enviada'), findsOneWidget);
    expect(envio.pedidos.single.email, isEmpty);
  });

  testWidgets('Falha conserva o texto e repete com o mesmo identificador', (
    tester,
  ) async {
    envio.falhar = true;
    await formulario(tester);
    const texto = 'Mensagem que tem de continuar disponível.';
    await tester.enterText(find.byKey(const ValueKey('mensagemApoio')), texto);
    await tocar(tester, 'enviarMensagemApoio');
    expect(find.text('Mensagem enviada'), findsNothing);
    expect(find.text(texto), findsOneWidget);
    expect(find.text('Falha simulada. Tenta novamente.'), findsOneWidget);
    final id = envio.pedidos.single.id;
    envio.falhar = false;
    await tocar(tester, 'enviarMensagemApoio');
    expect(envio.pedidos, hasLength(2));
    expect(envio.pedidos.last.id, id);
    expect(find.text('Mensagem enviada'), findsOneWidget);
  });

  testWidgets('Ajuda e formulário adaptam-se a um ecrã estreito', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MyApp(envioApoio: envio, lerInformacoesApp: lerInfo),
    );
    await tester.pumpAndSettle();
    await tocar(tester, 'abrirAjuda');
    await tocar(tester, 'enviarOpiniao');
    expect(find.byType(MensagemApoioPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
