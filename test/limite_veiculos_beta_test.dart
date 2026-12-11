import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/garagem_convidado.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/limites_beta.dart';
import 'package:o_meu_pendura/main.dart';

import 'apoio_copias.dart';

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

  test('O teste público admite o primeiro veículo e recusa aumentar acima do limite', () {
    expect(podeAdicionarVeiculo(0, limiteVeiculosTestePublico), isTrue);
    expect(podeAdicionarVeiculo(1, limiteVeiculosTestePublico), isFalse);
    expect(() => validarCrescimentoGaragem(0, 1, 1), returnsNormally);
    expect(() => validarCrescimentoGaragem(1, 2, 1), throwsFormatException);
    expect(() => validarCrescimentoGaragem(2, 3, 1), throwsFormatException);
    expect(() => validarCrescimentoGaragem(2, 2, 1), returnsNormally);
    expect(() => validarCrescimentoGaragem(2, 1, 1), returnsNormally);
  });

  testWidgets('A entrada informa que é um teste público com uma viatura', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    expect(find.text(avisoTestePublico), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'A segunda adição apresenta o limite e conserva a garagem guardada',
    (tester) async {
      final storage = GaragemStorage();
      await storage.guardar([
        const Veiculo(nome: 'BMW do teste', matricula: 'AA-00-BB'),
      ]);
      await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar veículo'));
      await tester.pumpAndSettle();
      expect(find.text('Limite desta BETA'), findsOneWidget);
      expect(find.text(mensagemLimiteTestePublico), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
      expect((await storage.carregar()).single.nome, 'BMW do teste');
      await tester.tap(find.text('Entendi'));
      await tester.pumpAndSettle();
      expect(find.text('BMW do teste'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma garagem vazia continua a poder adicionar o primeiro veículo',
    (tester) async {
      await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Adicionar veículo'));
      await tester.pumpAndSettle();
      expect(find.byType(TextFormField), findsWidgets);
      expect(find.text('Limite desta BETA'), findsNothing);
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );

  test('O restauro com dois veículos é recusado antes de gravar ficheiros ou dados', () async {
    final fotos = FotosMemoriaCopia();
    final documentos = DocumentosMemoriaCopia();
    fotos.dados['foto-original'] = fotografiaCopia();
    documentos.dados['documento-original'] = documentoCopia();
    final servico = ServicoCopiasSeguranca(
      fotos: fotos,
      documentos: documentos,
      limiteVeiculos: limiteVeiculosTestePublico,
    );
    final copia = lerCopiaSeguranca(
      await servico.exportar([veiculoCopia(), veiculoCopia()]),
    );
    var guardou = false;
    await expectLater(
      servico.restaurar(
        copia,
        guardar: (_) async {
          guardou = true;
        },
      ),
      throwsA(
        isA<FalhaCopiaSeguranca>().having(
          (e) => e.mensagem,
          'limite',
          mensagemLimiteTestePublico,
        ),
      ),
    );
    expect(guardou, isFalse);
    expect(fotos.tentativas, 0);
    expect(documentos.tentativas, 0);
    expect(fotos.dados.keys, ['foto-original']);
    expect(documentos.dados.keys, ['documento-original']);
  });

  test(
    'A cópia de convidado com dois veículos é recusada sem apagar os originais',
    () async {
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Primeiro', matricula: ''),
        const Veiculo(nome: 'Segundo', matricula: ''),
      ]);
      final fotos = FotosMemoriaCopia(), documentos = DocumentosMemoriaCopia();
      final servico = ServicoCopiasSeguranca(
        fotos: fotos,
        documentos: documentos,
        limiteVeiculos: limiteVeiculosTestePublico,
      );
      await expectLater(
        copiarGaragemConvidado(
          utilizadorId: 'conta-beta',
          servico: servico,
          sessaoValida: () => true,
        ),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
      expect(await GaragemStorage().carregar(), hasLength(2));
      expect(
        await GaragemStorage(utilizadorId: 'conta-beta').carregar(),
        isEmpty,
      );
      expect(fotos.tentativas, 0);
      expect(documentos.tentativas, 0);
    },
  );
}
