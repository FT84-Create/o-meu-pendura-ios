import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/acesso_beta.dart';
import 'package:o_meu_pendura/consulta_beta_page.dart';
import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/documentos_legais.dart';
import 'package:o_meu_pendura/conta_page.dart';
import 'package:o_meu_pendura/eliminar_conta_page.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/legais_page.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/privacidade_storage.dart';

import 'apoio_contas.dart';
import 'apoio_navegacao.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late PrivacidadeStorage privacidade;
  late FonteContasTeste fonte;
  late GestorContas contas;
  late GestorAcessoBeta acesso;
  var consultas = 0;
  setUp(() async {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    binding.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    privacidade = PrivacidadeStorage();
    fonte = FonteContasTeste(
      inicial: const PerfilUtilizador(
        id: 'ana',
        email: 'ana@example.com',
        nome: 'Ana',
      ),
    );
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
    consultas = 0;
    acesso = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async {
        consultas++;
        return RespostaAcessoBeta(
          permitido: true,
          servidor: DateTime.utc(2027, 1, 1),
          fimExclusivo: DateTime.utc(2027, 2, 1),
        );
      },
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

  Widget app() => MyApp(
    contas: contas,
    acessoBeta: acesso,
    privacidade: privacidade,
    iniciarNaGaragem: true,
  );

  testWidgets(
    'Primeira utilização impede acesso e contagem antes da aceitação',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(PrimeiraUtilizacaoPage), findsOneWidget);
      expect(consultas, 0);
      expect(
        tester
            .widget<FilledButton>(
              find.byKey(const ValueKey('continuarAposTermos')),
            )
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const ValueKey('consentirContagemBeta')),
            )
            .value,
        isFalse,
      );
      await tocar(tester, 'lerPoliticaPrivacidade');
      expect(find.byType(DocumentoLegalPage), findsOneWidget);
      expect(find.text(politicaPrivacidade.secoes.first.texto), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tocar(tester, 'aceitarTermosBeta');
      await tocar(tester, 'continuarAposTermos');
      expect(find.byType(GaragemPage), findsOneWidget);
      expect(consultas, greaterThan(0));
      expect((await privacidade.carregar()).permiteContagem, isFalse);
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Aceitação permanece após reiniciar e não volta a pedir', (
    tester,
  ) async {
    await privacidade.aceitar(contagem: false);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(PrimeiraUtilizacaoPage), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    expect(find.byType(GaragemPage), findsOneWidget);
    expect(find.byType(PrimeiraUtilizacaoPage), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Sem aceitar pode consultar e exportar os dados anteriores', (
    tester,
  ) async {
    await GaragemStorage(utilizadorId: 'ana')
        .guardar([const Veiculo(nome: 'Guardado', matricula: 'AA')]);
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();
    await tocar(tester, 'consultarSemAceitarTermos');
    expect(find.byType(ConsultaBetaPage), findsOneWidget);
    expect(find.text('Guardado'), findsOneWidget);
    expect(find.byKey(const ValueKey('exportarDadosBeta')), findsOneWidget);
    expect(find.byType(GaragemPage), findsNothing);
    expect(consultas, 0);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Documento antigo exige nova apresentação sem reutilizar consentimento',
    (tester) async {
      await privacidade.guardar(
        PreferenciasPrivacidade(
          documentos: 'betatester-v1-2026-11-30',
          contagem: true,
          aceiteEm: DateTime.utc(2026, 11, 30),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(find.byType(PrimeiraUtilizacaoPage), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.byKey(const ValueKey('consentirContagemBeta')),
            )
            .value,
        isFalse,
      );
      expect(consultas, 0);
    },
  );
  testWidgets('Preferência facultativa pode ser retirada dentro da app', (
    tester,
  ) async {
    await privacidade.aceitar(contagem: true);
    await tester.pumpWidget(
      MaterialApp(
        home: PreferenciasPrivacidadePage(armazenamento: privacidade),
      ),
    );
    await tester.pumpAndSettle();
    await tocar(tester, 'preferenciaContagemBeta');
    expect((await privacidade.carregar()).permiteContagem, isFalse);
    expect((await privacidade.carregar()).termosAceites, isTrue);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Conta existente pode abrir a eliminação sem aceitar novos termos',
    (tester) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      await tocar(tester, 'gerirContaSemAceitarTermos');
      expect(find.byType(ContaPage), findsOneWidget);
      await tocar(tester, 'abrirEliminarConta');
      expect(find.byType(EliminarContaPage), findsOneWidget);
      expect(consultas, 0);
      expect(tester.takeException(), isNull);
    },
  );
}
