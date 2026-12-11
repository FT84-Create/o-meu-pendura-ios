import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/pesquisa_garagem.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';

final class _PreferenciasDeTeste extends InMemorySharedPreferencesAsync {
  _PreferenciasDeTeste() : super.empty();

  bool falharLeitura = false;
  bool falharGravacao = false;
  int escritas = 0;
  Completer<void>? gravacaoPendente;

  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async {
    if (falharLeitura) {
      throw StateError('Falha de leitura simulada.');
    }
    return super.getString(key, options);
  }

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    escritas++;
    await gravacaoPendente?.future;

    if (falharGravacao) {
      throw StateError('Falha de gravação simulada.');
    }
    return super.setString(key, value, options);
  }
}

Future<void> _preencherFormulario(
  WidgetTester tester, {
  required String nome,
  String matricula = '',
}) async {
  await tester.tap(find.text('Adicionar veículo'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextFormField).at(0), nome);
  await tester.enterText(find.byType(TextFormField).at(1), matricula);
}

Future<void> _abrirGaragemComDoisVeiculos(WidgetTester tester) async {
  await SharedPreferencesAsync().setString(
    GaragemStorage.chave,
    jsonEncode([
      {'nome': 'BMW 318d', 'matricula': 'AA-00-BB'},
      {'nome': 'Bicicleta', 'matricula': ''},
    ]),
  );
  await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
  await tester.pumpAndSettle();
}

Future<void> _escolherAcaoDoVeiculo(
  WidgetTester tester, {
  required String nome,
  required String acao,
}) async {
  final opcoes = find.byWidgetPredicate(
    (widget) => widget is Tooltip && widget.message == 'Opções de $nome',
  );
  await tester.ensureVisible(opcoes);
  await tester.tap(opcoes);
  await tester.pumpAndSettle();
  await tester.tap(find.text(acao));
  await tester.pumpAndSettle();
}

Future<void> _abrirCalendario(WidgetTester tester, String campo) async {
  final botao = find.byKey(ValueKey(campo));
  await tester.ensureVisible(botao);
  await tester.tap(botao);
  await tester.pumpAndSettle();
}

Future<void> _introduzirData(WidgetTester tester, String data) async {
  final calendario = find.byType(DatePickerDialog);
  await tester.tap(
    find.descendant(of: calendario, matching: find.byIcon(Icons.edit_outlined)),
  );
  await tester.pumpAndSettle();
  await tester.enterText(
    find.descendant(of: calendario, matching: find.byType(TextFormField)),
    data,
  );
}

Future<void> _escolherData(
  WidgetTester tester, {
  required String campo,
  required String data,
}) async {
  await _abrirCalendario(tester, campo);
  await _introduzirData(tester, data);
  await tester.tap(
    find.descendant(
      of: find.byType(DatePickerDialog),
      matching: find.text('Confirmar'),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _selecionarTipo(WidgetTester tester, TipoVeiculo tipo) async {
  final campo = find.byKey(const ValueKey('tipoVeiculo'));
  await tester.ensureVisible(campo);
  await tester.tap(campo);
  await tester.pumpAndSettle();

  final opcao = find.text(tipo.rotulo).last;
  if (opcao.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      opcao,
      80,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(opcao);
  await tester.tap(opcao);
  await tester.pumpAndSettle();
}

Future<void> _preencherIdentificacao(WidgetTester tester, String numero) async {
  final campo = find.byKey(const ValueKey('numeroIdentificacao'));
  await tester.ensureVisible(campo);
  await tester.enterText(campo, numero);
}

void main() {
  late _PreferenciasDeTeste preferencias;

  setUp(() {
    preferencias = _PreferenciasDeTeste();
    SharedPreferencesAsyncPlatform.instance = preferencias;
  });

  testWidgets('Mostra a garagem vazia ao iniciar', (tester) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('O Meu Pendura'), findsOneWidget);
    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Valida o formulário e adiciona um veículo', (tester) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: '   ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Preenche a marca e o modelo.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), '  BMW 318d  ');
    await tester.enterText(find.byType(TextFormField).at(1), '  aa-00-bb  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('AA-00-BB'), findsOneWidget);
    expect(find.text('A tua garagem está vazia'), findsNothing);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite cancelar e adicionar sem matrícula', (tester) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'Veículo cancelado');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    expect(find.text('Veículo cancelado'), findsNothing);

    await _preencherFormulario(tester, nome: 'Bicicleta');
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    expect(find.text('Bicicleta'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recupera todos os veículos ao reiniciar a app', (tester) async {
    await tester.pumpWidget(
      const MyApp(iniciarNaGaragem: true, limiteVeiculos: null),
    );
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'BMW 318d', matricula: 'AA-00-BB');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'Bicicleta');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('AA-00-BB'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Lê um registo com a matrícula em falta', () async {
    await SharedPreferencesAsync().setString(
      GaragemStorage.chave,
      jsonEncode([
        {'nome': 'Bicicleta'},
      ]),
    );

    final veiculos = await GaragemStorage().carregar();
    expect(veiculos.single.nome, 'Bicicleta');
    expect(veiculos.single.matricula, isEmpty);
    expect(veiculos.single.seguroAte, isNull);
    expect(veiculos.single.proximaInspecao, isNull);
    expect(veiculos.single.tipo, isNull);
    expect(veiculos.single.numeroIdentificacao, isEmpty);
  });

  testWidgets('Preserva dados inválidos e permite repetir a leitura', (
    tester,
  ) async {
    const conteudoInvalido = '{';
    final preferenciasAsync = SharedPreferencesAsync();
    await preferenciasAsync.setString(GaragemStorage.chave, conteudoInvalido);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('Não foi possível carregar a garagem.'), findsOneWidget);
    final botaoAdicionar = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Adicionar veículo'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    expect(botaoAdicionar.onPressed, isNull);
    expect(
      await preferenciasAsync.getString(GaragemStorage.chave),
      conteudoInvalido,
    );

    await preferenciasAsync.setString(
      GaragemStorage.chave,
      jsonEncode([
        {'nome': 'Veículo recuperado', 'matricula': ''},
      ]),
    );
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();

    expect(find.text('Veículo recuperado'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite repetir uma leitura que falhou', (tester) async {
    preferencias.falharLeitura = true;
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    expect(find.text('Não foi possível carregar a garagem.'), findsOneWidget);

    preferencias.falharLeitura = false;
    await tester.tap(find.text('Tentar novamente'));
    await tester.pumpAndSettle();
    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Mantém os campos após uma falha e grava uma única vez', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'BMW 318d', matricula: 'AA-00-BB');

    preferencias.falharGravacao = true;
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsOneWidget);
    expect(
      find.text('Não foi possível guardar o veículo. Tenta novamente.'),
      findsOneWidget,
    );
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(
      await SharedPreferencesAsync().getString(GaragemStorage.chave),
      isNull,
    );

    preferencias.falharGravacao = false;
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados, hasLength(1));
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Bloqueia novas ações durante uma gravação', (tester) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'BMW 318d');

    final conclusao = Completer<void>();
    preferencias.gravacaoPendente = conclusao;
    await tester.tap(find.text('Guardar'));
    await tester.pump();

    expect(find.text('A guardar…'), findsOneWidget);
    final cancelar = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Cancelar'),
    );
    expect(cancelar.onPressed, isNull);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(preferencias.escritas, 1);

    conclusao.complete();
    await tester.pumpAndSettle();

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(preferencias.escritas, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Pesquisa, filtra e ordena os cartões pelas datas', (
    tester,
  ) async {
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'Automóvel da família',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
        seguroAte: DateTime(2030, 6, 1),
      ),
      Veiculo(
        nome: 'Moto de passeio',
        matricula: 'CC-11-DD',
        tipo: TipoVeiculo.moto,
        seguroAte: DateTime(2030, 5, 1),
      ),
      const Veiculo(
        nome: 'Bicicleta urbana',
        matricula: '',
        tipo: TipoVeiculo.bicicleta,
      ),
    ]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    final ordem = find.byKey(const ValueKey('ordemGaragem'));
    await tester.ensureVisible(ordem);
    await tester.pumpAndSettle();
    await tester.tap(ordem);
    await tester.pumpAndSettle();
    final seguro = find.byWidgetPredicate(
      (widget) =>
          widget is CheckedPopupMenuItem<OrdemGaragem> &&
          widget.value == OrdemGaragem.seguro,
    );
    await tester.ensureVisible(seguro);
    await tester.pumpAndSettle();
    await tester.tap(seguro.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Ordenar veículos: Próximo seguro'), findsOneWidget);

    final auto = find.byKey(const ValueKey('cartaoVeiculo-0'));
    final moto = find.byKey(const ValueKey('cartaoVeiculo-1'));
    expect(tester.getTopLeft(moto).dy, lessThan(tester.getTopLeft(auto).dy));

    final filtro = find.byKey(const ValueKey('filtroTipoGaragem'));
    await tester.ensureVisible(filtro);
    await tester.pumpAndSettle();
    await tester.tap(filtro);
    await tester.pumpAndSettle();
    final tipoMoto = find.byWidgetPredicate(
      (widget) =>
          widget is CheckedPopupMenuItem<(TipoVeiculo?,)> &&
          widget.value == (TipoVeiculo.moto,),
    );
    await tester.ensureVisible(tipoMoto);
    await tester.pumpAndSettle();
    await tester.tap(tipoMoto.hitTestable());
    await tester.pumpAndSettle();
    expect(find.byTooltip('Filtrar por tipo: Moto'), findsOneWidget);
    expect(auto, findsNothing);
    expect(moto, findsOneWidget);

    final pesquisa = find.byKey(const ValueKey('pesquisaGaragem'));
    await tester.enterText(pesquisa, 'aa00bb');
    await tester.pumpAndSettle();
    expect(
      find.text('Nenhum veículo corresponde à pesquisa ou ao filtro.'),
      findsOneWidget,
    );

    await tester.enterText(pesquisa, 'cc11dd');
    await tester.pumpAndSettle();
    expect(moto, findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();

    await _escolherAcaoDoVeiculo(
      tester,
      nome: 'Moto de passeio',
      acao: 'Editar',
    );
    final campos = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(EditableText),
    );
    expect(
      tester.widget<EditableText>(campos.first).controller.text,
      'Moto de passeio',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ativa a pesquisa ao terceiro veículo e limpa-a ao reduzir', (
    tester,
  ) async {
    await GaragemStorage().guardar([
      const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
    ]);
    await tester.pumpWidget(
      const MyApp(iniciarNaGaragem: true, limiteVeiculos: null),
    );
    await tester.pumpAndSettle();

    final pesquisa = find.byKey(const ValueKey('pesquisaGaragem'));
    final filtro = find.byKey(const ValueKey('filtroTipoGaragem'));
    final ordem = find.byKey(const ValueKey('ordemGaragem'));
    expect(pesquisa, findsNothing);
    expect(filtro, findsNothing);
    expect(ordem, findsNothing);

    await _preencherFormulario(tester, nome: 'Bicicleta urbana');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(pesquisa, findsNothing);
    expect(filtro, findsNothing);
    expect(ordem, findsNothing);
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('Bicicleta urbana'), findsOneWidget);

    await _preencherFormulario(tester, nome: 'Trotinete elétrica');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(pesquisa, findsOneWidget);
    expect(filtro, findsOneWidget);
    expect(ordem, findsOneWidget);

    await tester.enterText(pesquisa, 'BMW');
    await tester.pumpAndSettle();
    expect(find.text('Bicicleta urbana'), findsNothing);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Eliminar');
    await tester.tap(find.widgetWithText(FilledButton, 'Eliminar'));
    await tester.pumpAndSettle();
    expect(pesquisa, findsNothing);
    expect(filtro, findsNothing);
    expect(ordem, findsNothing);
    expect(find.text('Bicicleta urbana'), findsOneWidget);
    expect(find.text('Trotinete elétrica'), findsOneWidget);
    expect(
      find.text('Nenhum veículo corresponde à pesquisa ou ao filtro.'),
      findsNothing,
    );

    await _preencherFormulario(tester, nome: 'Moto extra');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(pesquisa).controller!.text, isEmpty);
    expect(find.byTooltip('Filtrar por tipo: Todos os tipos'), findsOneWidget);
    expect(
      find.byTooltip('Ordenar veículos: Ordem de registo'),
      findsOneWidget,
    );
    expect(find.text('Moto extra'), findsOneWidget);
    expect((await GaragemStorage().carregar()).length, 3);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edita um veículo e recupera a alteração ao reiniciar', (
    tester,
  ) async {
    await _abrirGaragemComDoisVeiculos(tester);
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Editar');

    expect(find.text('Editar veículo'), findsOneWidget);
    final campos = tester
        .widgetList<EditableText>(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(EditableText),
          ),
        )
        .toList();
    expect(campos[0].controller.text, 'BMW 318d');
    expect(campos[1].controller.text, 'AA-00-BB');

    await tester.enterText(find.byType(TextFormField).at(0), '  BMW 320d  ');
    await tester.enterText(find.byType(TextFormField).at(1), '  cc-11-dd  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados, hasLength(2));
    expect(guardados[0].nome, 'BMW 320d');
    expect(guardados[0].matricula, 'CC-11-DD');
    expect(guardados[1].nome, 'Bicicleta');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('BMW 320d'), findsOneWidget);
    expect(find.text('CC-11-DD'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(find.text('BMW 318d'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite cancelar a eliminação e guardar a garagem vazia', (
    tester,
  ) async {
    await _abrirGaragemComDoisVeiculos(tester);
    final escritasIniciais = preferencias.escritas;
    await _escolherAcaoDoVeiculo(tester, nome: 'Bicicleta', acao: 'Eliminar');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    expect(find.text('Bicicleta'), findsOneWidget);
    expect(preferencias.escritas, escritasIniciais);

    await _escolherAcaoDoVeiculo(tester, nome: 'Bicicleta', acao: 'Eliminar');
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('Bicicleta'), findsNothing);
    expect(find.text('BMW 318d'), findsOneWidget);
    final restantes = await GaragemStorage().carregar();
    expect(restantes, hasLength(1));
    expect(restantes.single.nome, 'BMW 318d');

    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Eliminar');
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    expect(find.text('A tua garagem está vazia'), findsOneWidget);
    expect(await GaragemStorage().carregar(), isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite repetir uma eliminação que falhou', (tester) async {
    await _abrirGaragemComDoisVeiculos(tester);
    preferencias.falharGravacao = true;
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Eliminar');
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(
      find.text('Não foi possível eliminar o veículo. Tenta novamente.'),
      findsOneWidget,
    );
    expect(await GaragemStorage().carregar(), hasLength(2));

    preferencias.falharGravacao = false;
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Eliminar');
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados, hasLength(1));
    expect(guardados.single.nome, 'Bicicleta');
    expect(find.text('BMW 318d'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Edita o veículo correto após eliminar o primeiro', (
    tester,
  ) async {
    await _abrirGaragemComDoisVeiculos(tester);
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Eliminar');
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();

    await _escolherAcaoDoVeiculo(tester, nome: 'Bicicleta', acao: 'Editar');
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Bicicleta urbana',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados, hasLength(1));
    expect(guardados.single.nome, 'Bicicleta urbana');
    expect(guardados.single.matricula, isEmpty);
    expect(find.text('Bicicleta urbana'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('Guarda e recupera datas de calendário em formato ISO', () async {
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'BMW 318d',
        matricula: 'AA-00-BB',
        seguroAte: DateTime(2030, 7, 14),
        proximaInspecao: DateTime(2031, 8, 28),
      ),
    ]);

    final conteudo = await SharedPreferencesAsync().getString(
      GaragemStorage.chave,
    );
    final dados = jsonDecode(conteudo!) as List;
    expect(dados.single['seguroAte'], '2030-07-14');
    expect(dados.single['proximaInspecao'], '2031-08-28');

    final veiculos = await GaragemStorage().carregar();
    expect(veiculos.single.seguroAte, DateTime(2030, 7, 14));
    expect(veiculos.single.proximaInspecao, DateTime(2031, 8, 28));
  });

  testWidgets('Escolhe seguro e inspeção e recupera as datas ao reiniciar', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'BMW 318d');
    await _escolherData(
      tester,
      campo: 'Validade do seguro',
      data: '14/07/2030',
    );
    await _escolherData(tester, campo: 'Próxima inspeção', data: '28/08/2031');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    expect(find.text('Seguro até 14/07/2030'), findsOneWidget);
    expect(find.text('Inspeção em 28/08/2031'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('Seguro até 14/07/2030'), findsOneWidget);
    expect(find.text('Inspeção em 28/08/2031'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Preserva as datas ao editar apenas o nome', (tester) async {
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'BMW 318d',
        matricula: 'AA-00-BB',
        seguroAte: DateTime(2030, 7, 14),
        proximaInspecao: DateTime(2031, 8, 28),
      ),
    ]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Editar');
    await tester.enterText(find.byType(TextFormField).at(0), 'BMW 320d');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final veiculos = await GaragemStorage().carregar();
    expect(veiculos.single.nome, 'BMW 320d');
    expect(veiculos.single.seguroAte, DateTime(2030, 7, 14));
    expect(veiculos.single.proximaInspecao, DateTime(2031, 8, 28));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar o calendário preserva a data escolhida', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'BMW 318d');
    await _escolherData(
      tester,
      campo: 'Validade do seguro',
      data: '14/07/2030',
    );

    await _abrirCalendario(tester, 'Validade do seguro');
    await _introduzirData(tester, '15/08/2031');
    await tester.tap(
      find.descendant(
        of: find.byType(DatePickerDialog),
        matching: find.text('Cancelar'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final veiculos = await GaragemStorage().carregar();
    expect(veiculos.single.seguroAte, DateTime(2030, 7, 14));
    expect(veiculos.single.proximaInspecao, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite remover as datas guardadas', (tester) async {
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'BMW 318d',
        matricula: 'AA-00-BB',
        seguroAte: DateTime(2030, 7, 14),
        proximaInspecao: DateTime(2031, 8, 28),
      ),
    ]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _escolherAcaoDoVeiculo(tester, nome: 'BMW 318d', acao: 'Editar');

    final removerSeguro = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
          widget.message == 'Remover data · Validade do seguro',
    );
    await tester.ensureVisible(removerSeguro);
    await tester.tap(removerSeguro);
    await tester.pumpAndSettle();
    final removerInspecao = find.byWidgetPredicate(
      (widget) =>
          widget is Tooltip &&
          widget.message == 'Remover data · Próxima inspeção',
    );
    await tester.ensureVisible(removerInspecao);
    await tester.tap(removerInspecao);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final veiculos = await GaragemStorage().carregar();
    expect(veiculos.single.seguroAte, isNull);
    expect(veiculos.single.proximaInspecao, isNull);
    expect(find.text('Seguro até 14/07/2030'), findsNothing);
    expect(find.text('Inspeção em 28/08/2031'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  test('Rejeita uma data inválida e preserva o conteúdo guardado', () async {
    final conteudo = jsonEncode([
      {'nome': 'BMW 318d', 'matricula': 'AA-00-BB', 'seguroAte': '2030-02-31'},
    ]);
    final preferenciasAsync = SharedPreferencesAsync();
    await preferenciasAsync.setString(GaragemStorage.chave, conteudo);

    await expectLater(GaragemStorage().carregar(), throwsFormatException);
    expect(await preferenciasAsync.getString(GaragemStorage.chave), conteudo);
  });

  test(
    'Guarda e recupera todos os tipos de veículo e identificações',
    () async {
      final veiculos = [
        for (final tipo in TipoVeiculo.values)
          Veiculo(
            nome: 'Veículo ${tipo.rotulo}',
            matricula: '',
            tipo: tipo,
            numeroIdentificacao: '  ID-${tipo.name}  ',
          ),
      ];
      await GaragemStorage().guardar(veiculos);
      final recuperados = await GaragemStorage().carregar();

      expect(recuperados, hasLength(TipoVeiculo.values.length));
      for (var indice = 0; indice < TipoVeiculo.values.length; indice++) {
        final tipo = TipoVeiculo.values[indice];
        expect(recuperados[indice].tipo, tipo);
        expect(recuperados[indice].numeroIdentificacao, 'ID-${tipo.name}');
      }
    },
  );

  testWidgets('Adiciona uma moto com VIN e recupera os dados ao reiniciar', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(
      tester,
      nome: 'Moto de teste',
      matricula: 'AA-00-BB',
    );
    await _selecionarTipo(tester, TipoVeiculo.moto);
    await _preencherIdentificacao(tester, '  ABC12345678901234  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.tipo, TipoVeiculo.moto);
    expect(guardados.single.numeroIdentificacao, 'ABC12345678901234');

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();

    expect(find.text('Moto de teste'), findsOneWidget);
    expect(find.text('AA-00-BB'), findsOneWidget);
    expect(find.text('Tipo · Moto'), findsOneWidget);
    expect(
      find.text('VIN / n.º de chassis · ABC12345678901234'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.two_wheeler), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adiciona um atrelado com identificação em branco', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'Atrelado de teste');
    await _selecionarTipo(tester, TipoVeiculo.atrelado);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.tipo, TipoVeiculo.atrelado);
    expect(guardados.single.numeroIdentificacao, isEmpty);
    expect(find.text('Tipo · Atrelado'), findsOneWidget);
    expect(find.byIcon(Icons.rv_hookup), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Adiciona um barco com identificação do casco', (tester) async {
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _preencherFormulario(tester, nome: 'Barco de teste');
    await _selecionarTipo(tester, TipoVeiculo.barco);
    expect(find.text('N.º do casco (opcional)'), findsOneWidget);
    await _preencherIdentificacao(tester, '  PT-CASCO-001  ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.tipo, TipoVeiculo.barco);
    expect(guardados.single.numeroIdentificacao, 'PT-CASCO-001');
    expect(find.text('Tipo · Barco'), findsOneWidget);
    expect(find.text('N.º do casco · PT-CASCO-001'), findsOneWidget);
    expect(find.byIcon(Icons.directions_boat_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Altera o tipo e conserva identificação e prazos', (
    tester,
  ) async {
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'Veículo de teste',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
        numeroIdentificacao: 'Abc-001',
        seguroAte: DateTime(2030, 7, 14),
        proximaInspecao: DateTime(2031, 8, 28),
      ),
    ]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _escolherAcaoDoVeiculo(
      tester,
      nome: 'Veículo de teste',
      acao: 'Editar',
    );
    final estadoTipo = tester.state<FormFieldState<TipoVeiculo>>(
      find.byKey(const ValueKey('tipoVeiculo')),
    );
    expect(estadoTipo.value, TipoVeiculo.automovel);

    await _selecionarTipo(tester, TipoVeiculo.outro);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'Veículo reclassificado',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.nome, 'Veículo reclassificado');
    expect(guardados.single.tipo, TipoVeiculo.outro);
    expect(guardados.single.numeroIdentificacao, 'Abc-001');
    expect(guardados.single.seguroAte, DateTime(2030, 7, 14));
    expect(guardados.single.proximaInspecao, DateTime(2031, 8, 28));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Abre a consulta e permite completar tipo e VIN em Editar', (
    tester,
  ) async {
    await _abrirGaragemComDoisVeiculos(tester);
    await _escolherAcaoDoVeiculo(
      tester,
      nome: 'BMW 318d',
      acao: 'Consultar recalls',
    );
    expect(
      find.textContaining('Define o tipo de veículo em Editar'),
      findsOneWidget,
    );
    await tester.tap(find.text('Editar veículo'));
    await tester.pumpAndSettle();
    expect(find.text('Editar veículo'), findsOneWidget);

    await _selecionarTipo(tester, TipoVeiculo.automovel);
    await _preencherIdentificacao(tester, 'ABC12345678901234');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final guardados = await GaragemStorage().carregar();
    expect(guardados[0].tipo, TipoVeiculo.automovel);
    expect(guardados[0].numeroIdentificacao, 'ABC12345678901234');
    expect(guardados[1].nome, 'Bicicleta');

    await _escolherAcaoDoVeiculo(
      tester,
      nome: 'BMW 318d',
      acao: 'Consultar recalls',
    );
    expect(find.text('Abrir portal da ACAP'), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('Bicicleta'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'O aviso de inspeção abre a pesquisa e mantém os dados guardados',
    (tester) async {
      final hoje = DateTime(2026, 11, 18);
      final veiculo = Veiculo(
        nome: 'Automóvel com inspeção',
        matricula: 'AA-00-BB',
        tipo: TipoVeiculo.automovel,
        numeroIdentificacao: 'ABC12345678901234',
        proximaInspecao: hoje.add(const Duration(days: 30)),
      );
      await GaragemStorage().guardar([veiculo]);
      final conteudoAntes = await SharedPreferencesAsync().getString(
        GaragemStorage.chave,
      );
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      expect(find.text('Inspeção dentro de 30 dias'), findsOneWidget);

      final procurar = find.text('Procurar centros próximos');
      await tester.ensureVisible(procurar);
      await tester.tap(procurar);
      await tester.pumpAndSettle();
      expect(find.text('Marcar inspeção'), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();
      expect(
        await SharedPreferencesAsync().getString(GaragemStorage.chave),
        conteudoAntes,
      );
      expect(find.text('Automóvel com inspeção'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Atualiza o aviso ao retomar a app e permite pesquisa antecipada',
    (tester) async {
      var hoje = DateTime(2026, 11, 18);
      await GaragemStorage().guardar([
        Veiculo(
          nome: 'Automóvel com inspeção futura',
          matricula: 'AA-00-BB',
          tipo: TipoVeiculo.automovel,
          proximaInspecao: hoje.add(const Duration(days: 31)),
        ),
      ]);
      await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
      await tester.pumpAndSettle();
      expect(find.text('Procurar centros próximos'), findsNothing);

      await _escolherAcaoDoVeiculo(
        tester,
        nome: 'Automóvel com inspeção futura',
        acao: 'Procurar centros de inspeção',
      );
      expect(find.text('Marcar inspeção'), findsOneWidget);
      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      hoje = hoje.add(const Duration(days: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Inspeção dentro de 30 dias'), findsOneWidget);
      expect(find.text('Procurar centros próximos'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('O aviso de um veículo antigo permite definir o tipo', (
    tester,
  ) async {
    final hoje = DateTime(2026, 11, 18);
    await GaragemStorage().guardar([
      Veiculo(
        nome: 'Veículo antigo',
        matricula: 'AA-00-BB',
        proximaInspecao: hoje,
      ),
    ]);
    await tester.pumpWidget(MyApp(iniciarNaGaragem: true, agora: () => hoje));
    await tester.pumpAndSettle();
    expect(find.text('Inspeção prevista para hoje'), findsOneWidget);
    expect(find.text('Procurar centros próximos'), findsNothing);
    final definir = find.text('Definir tipo de veículo');
    await tester.ensureVisible(definir);
    await tester.tap(definir);
    await tester.pumpAndSettle();
    await _selecionarTipo(tester, TipoVeiculo.automovel);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Procurar centros próximos'), findsOneWidget);
    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.proximaInspecao, hoje);
    expect(guardados.single.matricula, 'AA-00-BB');
    expect(guardados.single.tipo, TipoVeiculo.automovel);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Permite remover uma identificação guardada', (tester) async {
    await GaragemStorage().guardar([
      const Veiculo(
        nome: 'Automóvel de teste',
        matricula: '',
        tipo: TipoVeiculo.automovel,
        numeroIdentificacao: 'ABC12345678901234',
      ),
    ]);
    await tester.pumpWidget(const MyApp(iniciarNaGaragem: true));
    await tester.pumpAndSettle();
    await _escolherAcaoDoVeiculo(
      tester,
      nome: 'Automóvel de teste',
      acao: 'Editar',
    );
    await _preencherIdentificacao(tester, '   ');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardados = await GaragemStorage().carregar();
    expect(guardados.single.tipo, TipoVeiculo.automovel);
    expect(guardados.single.numeroIdentificacao, isEmpty);
    expect(find.text('VIN / n.º de chassis · ABC12345678901234'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
