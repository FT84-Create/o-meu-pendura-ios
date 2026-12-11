import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/documentos_revisao.dart';
import 'package:o_meu_pendura/ficha_veiculo_page.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

import 'apoio_copias.dart';

final class _PreferenciasFicha extends InMemorySharedPreferencesAsync {
  _PreferenciasFicha() : super.empty();
  bool falhar = false;
  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (falhar && key == GaragemStorage.chave) {
      throw StateError('Falha de gravação');
    }
    return super.setString(key, value, options);
  }
}

void main() {
  final hoje = DateTime(2030, 3, 30);
  late _PreferenciasFicha preferencias;
  late FotosMemoriaCopia fotos;
  late DocumentosMemoriaCopia documentos;

  setUp(() {
    preferencias = _PreferenciasFicha();
    SharedPreferencesAsyncPlatform.instance = preferencias;
    fotos = FotosMemoriaCopia();
    documentos = DocumentosMemoriaCopia();
  });

  Veiculo carro() => Veiculo(
    nome: 'BMW 318d',
    matricula: 'AA-00-BB',
    tipo: TipoVeiculo.automovel,
    numeroIdentificacao: 'WBA12345678901234',
    utilizacao: UtilizacaoVeiculo(quilometros: 170000, quilometrosEm: hoje),
    seguroAte: DateTime(2030, 7, 16),
    proximaInspecao: DateTime(2030, 4, 20),
  );

  void ecran(WidgetTester tester, {Size tamanho = const Size(1000, 1800)}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = tamanho;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  Future<void> abrir(
    WidgetTester tester, {
    List<Veiculo>? veiculos,
    String nome = 'BMW 318d',
  }) async {
    ecran(tester);
    await GaragemStorage().guardar(veiculos ?? [carro()]);
    await tester.pumpWidget(
      MyApp(
        iniciarNaGaragem: true,
        agora: () => hoje,
        fotos: fotos,
        documentos: documentos,
        escolherFoto: () async => fotografiaCopia(),
        escolherDocumento: () async => DocumentoEscolhido(
          nome: 'apolice.pdf',
          bytes: documentoCopia(),
          tipo: TipoDocumentoRevisao.pdf,
        ),
      ),
    );
    await tester.pumpAndSettle();
    final alvo = find.text(nome);
    await tester.scrollUntilVisible(
      alvo,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> tocar(WidgetTester tester, String chave) async {
    final alvo = find.byKey(ValueKey(chave));
    final lista = find.descendant(
      of: find.byKey(const ValueKey('listaFichaVeiculo')),
      matching: find.byType(Scrollable),
    );
    if (lista.evaluate().isNotEmpty && alvo.evaluate().isEmpty) {
      await tester.scrollUntilVisible(alvo, 300, scrollable: lista.first);
    }
    await tester.ensureVisible(alvo);
    await tester.pumpAndSettle();
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> campo(WidgetTester tester, String chave, String valor) async {
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.enterText(alvo, valor);
    await tester.pumpAndSettle();
  }

  Future<void> voltar(WidgetTester tester) async {
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
  }

  testWidgets('Tocar no cartão abre a ficha do veículo escolhido', (
    tester,
  ) async {
    await abrir(
      tester,
      veiculos: [
        carro(),
        const Veiculo(
          nome: 'A minha moto',
          matricula: 'CC-22-DD',
          tipo: TipoVeiculo.moto,
        ),
      ],
      nome: 'A minha moto',
    );
    expect(find.text('Ficha do veículo'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('fichaNome'))).data,
      'A minha moto',
    );
    expect(find.text('CC-22-DD'), findsOneWidget);
    expect(find.text('Ainda não há uma leitura registada.'), findsOneWidget);
    await voltar(tester);
    expect(find.text('Adicionar veículo'), findsOneWidget);
  });

  testWidgets(
    'Atualizar a leitura pela ficha persiste e regressa ao mesmo veículo',
    (tester) async {
      await abrir(tester);
      await tocar(tester, 'fichaAtualizarLeitura');
      await campo(tester, 'valorLeitura', '170500');
      await tocar(tester, 'guardarLeitura');
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('fichaQuilometros')))
            .data,
        '170 500 km',
      );
      expect(
        (await GaragemStorage().carregar()).single.utilizacao.quilometros,
        170500,
      );
      await voltar(tester);
      expect(find.text('Última leitura · 170 500 km'), findsOneWidget);
    },
  );

  testWidgets('Uma falha de gravação mantém a leitura e permite repetir', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, 'fichaAtualizarLeitura');
    await campo(tester, 'valorLeitura', '170500');
    preferencias.falhar = true;
    await tocar(tester, 'guardarLeitura');
    expect(
      find.text('Não foi possível guardar. A leitura anterior foi mantida.'),
      findsOneWidget,
    );
    expect(
      (await GaragemStorage().carregar()).single.utilizacao.quilometros,
      170000,
    );
    preferencias.falhar = false;
    await tocar(tester, 'guardarLeitura');
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('fichaQuilometros'))).data,
      '170 500 km',
    );
  });

  testWidgets(
    'Editar nome e fotografia atualiza o cabeçalho e conserva os restantes dados',
    (tester) async {
      await abrir(tester);
      await tocar(tester, 'fichaEditar');
      await tester.enterText(
        find.byType(TextFormField).first,
        'A minha carrinha',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('fichaNome'))).data,
        'A minha carrinha',
      );
      await tocar(tester, 'fichaFotografia');
      final escolher = find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text('Adicionar fotografia'),
      );
      await tester.ensureVisible(escolher);
      await tester.tap(escolher);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Guardar'));
      await tester.pumpAndSettle();
      expect(find.text('Alterar fotografia'), findsOneWidget);
      final atualizado = (await GaragemStorage().carregar()).single;
      expect(atualizado.fotoId, isNotEmpty);
      expect(atualizado.utilizacao.quilometros, 170000);
      expect(atualizado.numeroIdentificacao, carro().numeroIdentificacao);
    },
  );

  testWidgets(
    'Adicionar uma intervenção atualiza o resumo de despesas ao voltar',
    (tester) async {
      await abrir(tester);
      await tocar(tester, 'fichaHistorico');
      await tocar(tester, 'novaRevisao');
      await campo(tester, 'revisaoTitulo', 'Troca de pneus');
      await campo(tester, 'revisaoData', '30/03/2030');
      await campo(tester, 'revisaoValor', '200,50');
      await tocar(tester, 'guardarRevisao');
      await voltar(tester);
      await tocar(tester, 'fichaDespesas');
      expect(
        tester.widget<Text>(find.byKey(const ValueKey('totalDespesas'))).data,
        '200,50 €',
      );
      await voltar(tester);
      final total = find.byKey(const ValueKey('fichaTotalDespesas'));
      await tester.ensureVisible(total);
      expect(tester.widget<Text>(total).data, '200,50 €');
      expect((await GaragemStorage().carregar()).single.revisoes, hasLength(1));
    },
  );

  testWidgets(
    'Adicionar um documento pela ficha atualiza a pasta e os contadores',
    (tester) async {
      await abrir(tester);
      await tocar(tester, 'fichaDocumentos');
      await tocar(tester, 'adicionarDocumentoVeiculo');
      await tocar(tester, 'escolherDocumentoVeiculo');
      await tocar(tester, 'guardarDocumentoVeiculo');
      await voltar(tester);
      final contador = find.text('1 documento');
      await tester.ensureVisible(contador);
      expect(contador, findsOneWidget);
      expect(
        (await GaragemStorage().carregar()).single.documentos,
        hasLength(1),
      );
    },
  );

  testWidgets('Concluir manutenção pela ficha atualiza o plano e o histórico', (
    tester,
  ) async {
    await abrir(
      tester,
      veiculos: [
        carro().comManutencoes([
          ManutencaoPlaneada(id: 'p1', titulo: 'Filtro de óleo', data: hoje),
        ]),
      ],
    );
    await tocar(tester, 'fichaManutencoes');
    await tester.scrollUntilVisible(
      find.text('Concluir'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Concluir'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Concluir'));
    await tester.pumpAndSettle();
    await voltar(tester);
    final contador = find.text('1 intervenção');
    await tester.ensureVisible(contador);
    expect(contador, findsOneWidget);
    final lido = (await GaragemStorage().carregar()).single;
    expect(lido.manutencoes, isEmpty);
    expect(lido.revisoes.single.titulo, 'Filtro de óleo');
    expect(lido.revisoes.single.quilometros, 170000);
  });

  testWidgets('Os botões de opções do cartão mantêm a sua ação própria', (
    tester,
  ) async {
    ecran(tester);
    await GaragemStorage().guardar([carro()]);
    await tester.pumpWidget(MyApp(iniciarNaGaragem: true, fotos: fotos));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opções de BMW 318d'));
    await tester.pumpAndSettle();
    expect(find.byType(FichaVeiculoPage), findsNothing);
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    expect(find.text('Editar veículo'), findsOneWidget);
    expect(find.byType(FichaVeiculoPage), findsNothing);
  });

  testWidgets('Um barco começa a atualização pelo contador de horas', (
    tester,
  ) async {
    await abrir(
      tester,
      veiculos: const [
        Veiculo(nome: 'Barco', matricula: '', tipo: TipoVeiculo.barco),
      ],
      nome: 'Barco',
    );
    await tocar(tester, 'fichaAtualizarLeitura');
    final unidade = tester.widget<DropdownButtonFormField<UnidadeUtilizacao>>(
      find.byKey(const ValueKey('unidadeLeitura')),
    );
    expect(unidade.initialValue, UnidadeUtilizacao.horas);
    await campo(tester, 'valorLeitura', '150,5');
    await tocar(tester, 'guardarLeitura');
    expect(find.text('150,5 h'), findsOneWidget);
    expect((await GaragemStorage().carregar()).single.utilizacao.horas, 150.5);
  });

  testWidgets(
    'A ficha bloqueia ações simultâneas e atualiza depois da confirmação',
    (tester) async {
      ecran(tester);
      final pendente = Completer<Veiculo>();
      var chamadas = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: FichaVeiculoPage(
            veiculo: carro(),
            fotos: fotos,
            onAcao: (_) {
              chamadas++;
              return pendente.future;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('fichaEditar')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('fichaEditar')));
      await tester.pump();
      expect(chamadas, 1);
      pendente.complete(
        Veiculo.fromJson({...carro().toJson(), 'nome': 'Nome atualizado'}),
      );
      await tester.pumpAndSettle();
      expect(find.text('Nome atualizado'), findsOneWidget);
    },
  );

  testWidgets(
    'A ficha adapta-se a um ecrã pequeno, texto grande e ambos os temas',
    (tester) async {
      ecran(tester, tamanho: const Size(390, 844));
      fotos.dados['foto'] = fotografiaCopia();
      for (final brilho in [Brightness.light, Brightness.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brilho),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(1.7)),
              child: child!,
            ),
            home: FichaVeiculoPage(
              veiculo: Veiculo.fromJson({
                ...carro().toJson(),
                'fotoId': 'foto',
              }),
              fotos: fotos,
              agora: () => hoje,
              onAcao: (_) async => carro(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const ValueKey('fichaCentros')),
          300,
          scrollable: find
              .descendant(
                of: find.byKey(const ValueKey('listaFichaVeiculo')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
      }
    },
  );
}
