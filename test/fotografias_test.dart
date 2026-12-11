import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../tool/preparar_fotografias.dart';

import 'package:o_meu_pendura/aparencia.dart';
import 'package:o_meu_pendura/foto_veiculo.dart';
import 'package:o_meu_pendura/fotografias.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/garagem_visual.dart';
import 'package:o_meu_pendura/main.dart';

class _FotosMemoria implements ArmazenamentoFotos {
  final dados = <String, Uint8List>{};
  final eliminadas = <String>[];
  int _contador = 0;
  bool falharGuardar = false;
  bool falharEliminar = false;
  Uint8List? recuperada;

  @override
  Future<Uint8List?> ler(String id) async => dados[id];
  @override
  Future<String> guardar(Uint8List bytes) async {
    if (falharGuardar) throw StateError('Falha da fotografia');
    final id = 'foto_${_contador++}';
    dados[id] = Uint8List.fromList(bytes);
    return id;
  }

  @override
  Future<void> eliminar(String id) async {
    if (falharEliminar) throw StateError('Falha na limpeza');
    eliminadas.add(id);
    dados.remove(id);
  }

  @override
  Future<Uint8List?> lerRecuperada() async => recuperada;
  @override
  Future<void> eliminarRecuperada() async {
    recuperada = null;
  }
}

final class _PreferenciasFoto extends InMemorySharedPreferencesAsync {
  _PreferenciasFoto() : super.empty();
  bool falharGravacao = false;
  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == GaragemStorage.chave && falharGravacao) {
      throw StateError('Falha dos dados do veículo');
    }
    return super.setString(key, value, options);
  }
}

Uint8List _foto() => img.encodePng(img.Image(width: 40, height: 24));

Future<void> _abrirApp(
  WidgetTester tester,
  _FotosMemoria fotos, {
  EscolherFotografia? escolher,
}) async {
  await tester.pumpWidget(
    MyApp(
      iniciarNaGaragem: true,
      fotos: fotos,
      escolherFoto: escolher ?? (() async => null),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tocar(WidgetTester tester, String chave) async {
  final elemento = find.byKey(ValueKey(chave));
  await tester.ensureVisible(elemento);
  await tester.tap(elemento);
  await tester.pumpAndSettle();
}

Future<void> _editarFoto(WidgetTester tester) async {
  final menu = find.byWidgetPredicate(
    (widget) => widget is Tooltip && widget.message == 'Opções de BMW 318d',
  );
  await tester.ensureVisible(menu);
  await tester.tap(menu);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Fotografia'));
  await tester.pumpAndSettle();
}

void main() {
  late _FotosMemoria fotos;
  late _PreferenciasFoto preferencias;

  setUp(() {
    fotos = _FotosMemoria();
    preferencias = _PreferenciasFoto();
    SharedPreferencesAsyncPlatform.instance = preferencias;
  });

  Future<void> preparar({String fotoId = ''}) => GaragemStorage().guardar([
    Veiculo(
      nome: 'BMW 318d',
      matricula: 'AA-00-BB',
      fotoId: fotoId,
      seguroAte: DateTime(2030, 7, 14),
    ),
  ]);

  test('Lê veículos antigos e guarda apenas a referência da fotografia', () {
    final antigo = Veiculo.fromJson({'nome': 'Moto', 'matricula': ''});
    expect(antigo.fotoId, isEmpty);
    expect(antigo.toJson().containsKey('fotoId'), isFalse);
    final veiculo = Veiculo.fromJson({
      'nome': 'BMW 318d',
      'matricula': 'AA-00-BB',
      'fotoId': '  foto-1  ',
    });
    expect(veiculo.fotoId, 'foto-1');
    expect(veiculo.toJson()['fotoId'], 'foto-1');
    expect(
      () => Veiculo.fromJson({'nome': 'Moto', 'fotoId': 123}),
      throwsFormatException,
    );
  });

  test('Reduz a imagem, mantém a proporção e produz um JPEG limitado', () {
    final entrada = img.encodePng(img.Image(width: 1600, height: 800));
    final bytes = normalizarFotografia(entrada);
    final foto = img.decodeJpg(bytes)!;
    expect(foto.width, 1280);
    expect(foto.height, 640);
    expect(bytes.length, lessThanOrEqualTo(512 * 1024));
    expect(bytes.take(2), [0xff, 0xd8]);
  });

  test('Corrige a orientação antes de retirar os dados EXIF', () {
    final entrada = img.Image(width: 40, height: 24);
    entrada.exif.imageIfd.orientation = 6;
    final foto = img.decodeJpg(normalizarFotografia(img.encodeJpg(entrada)))!;
    expect(foto.width, 24);
    expect(foto.height, 40);
    expect(foto.exif.imageIfd.orientation, isNot(6));
  });

  test('Recusa ficheiros vazios, inválidos ou demasiado grandes', () {
    for (final bytes in [
      Uint8List(0),
      Uint8List.fromList([1, 2, 3]),
      Uint8List(12 * 1024 * 1024 + 1),
    ]) {
      expect(
        () => normalizarFotografia(bytes),
        throwsA(isA<FalhaFotografia>()),
      );
    }
  });

  test(
    'Acrescenta a descrição iOS sem repetir ou alterar as restantes chaves',
    () {
      const plist =
          '<plist version="1.0"><dict>\n'
          '<key>CFBundleName</key><string>Pendura</string>\n</dict></plist>';
      final atualizado = incluirDescricaoFotografias(plist);
      expect(
        atualizado,
        contains('<key>CFBundleName</key><string>Pendura</string>'),
      );
      expect(atualizado, contains('<key>NSPhotoLibraryUsageDescription</key>'));
      expect(incluirDescricaoFotografias(atualizado), atualizado);
      expect(
        () => incluirDescricaoFotografias('incompleto'),
        throwsFormatException,
      );
    },
  );

  testWidgets('Associa a fotografia ao cartão e recupera-a ao reiniciar', (
    tester,
  ) async {
    await preparar();
    final bytes = _foto();
    await _abrirApp(tester, fotos, escolher: () async => bytes);
    await _editarFoto(tester);
    await _tocar(tester, 'escolherFotoVeiculo');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final veiculo = (await GaragemStorage().carregar()).single;
    expect(veiculo.fotoId, isNotEmpty);
    expect(fotos.dados[veiculo.fotoId], bytes);
    expect(find.byType(FotoGuardadaVeiculo), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await _abrirApp(tester, fotos);
    expect(find.byType(ImagemFotoVeiculo), findsOneWidget);
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar a seleção da galeria mantém a fotografia anterior', (
    tester,
  ) async {
    fotos.dados['anterior'] = _foto();
    await preparar(fotoId: 'anterior');
    await _abrirApp(tester, fotos);
    await _editarFoto(tester);
    await _tocar(tester, 'escolherFotoVeiculo');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect((await GaragemStorage().carregar()).single.fotoId, 'anterior');
    expect(fotos.dados.keys, ['anterior']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Remover é um rascunho até guardar e cancelar conserva a imagem',
    (tester) async {
      fotos.dados['anterior'] = _foto();
      await preparar(fotoId: 'anterior');
      await _abrirApp(tester, fotos);
      await _editarFoto(tester);
      await _tocar(tester, 'removerFotoVeiculo');
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(fotos.dados.containsKey('anterior'), isTrue);
      expect((await GaragemStorage().carregar()).single.fotoId, 'anterior');
      await _editarFoto(tester);
      await _tocar(tester, 'removerFotoVeiculo');
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      final veiculo = (await GaragemStorage().carregar()).single;
      expect(veiculo.fotoId, isEmpty);
      expect(veiculo.seguroAte, DateTime(2030, 7, 14));
      expect(fotos.dados, isEmpty);
      expect(find.byType(FotoGuardadaVeiculo), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Uma falha dos dados repõe a foto anterior e permite repetir', (
    tester,
  ) async {
    fotos.dados['anterior'] = _foto();
    await preparar(fotoId: 'anterior');
    await _abrirApp(tester, fotos, escolher: () async => _foto());
    await _editarFoto(tester);
    await _tocar(tester, 'escolherFotoVeiculo');
    preferencias.falharGravacao = true;
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(
      find.text('Não foi possível guardar o veículo. Tenta novamente.'),
      findsOneWidget,
    );
    expect((await GaragemStorage().carregar()).single.fotoId, 'anterior');
    expect(fotos.dados.keys, ['anterior']);
    preferencias.falharGravacao = false;
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final id = (await GaragemStorage().carregar()).single.fotoId;
    expect(id, isNot('anterior'));
    expect(fotos.dados.keys, [id]);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Uma falha ao guardar a foto não altera o veículo e permite repetir',
    (tester) async {
      await preparar();
      await _abrirApp(tester, fotos, escolher: () async => _foto());
      await _editarFoto(tester);
      await _tocar(tester, 'escolherFotoVeiculo');
      fotos.falharGuardar = true;
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect((await GaragemStorage().carregar()).single.fotoId, isEmpty);
      fotos.falharGuardar = false;
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect((await GaragemStorage().carregar()).single.fotoId, isNotEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Bloqueia guardar e fechar enquanto a galeria está aberta', (
    tester,
  ) async {
    await preparar();
    final conclusao = Completer<Uint8List?>();
    await _abrirApp(tester, fotos, escolher: () => conclusao.future);
    await _editarFoto(tester);
    final selecionar = find.byKey(const ValueKey('escolherFotoVeiculo'));
    await tester.ensureVisible(selecionar);
    await tester.tap(selecionar);
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
          .onPressed,
      isNull,
    );
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.byType(EditorFotografiaVeiculo), findsOneWidget);
    conclusao.complete(null);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Guardar'))
          .onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('A foto recuperada só é consumida após confirmar o veículo', (
    tester,
  ) async {
    await preparar();
    fotos.recuperada = _foto();
    await _abrirApp(tester, fotos);
    await _editarFoto(tester);
    await _tocar(tester, 'usarFotoRecuperada');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(fotos.recuperada, isNotNull);
    await _editarFoto(tester);
    await _tocar(tester, 'usarFotoRecuperada');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect((await GaragemStorage().carregar()).single.fotoId, isNotEmpty);
    expect(fotos.recuperada, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Uma fotografia indisponível não impede editar os dados', (
    tester,
  ) async {
    await preparar(fotoId: 'inexistente');
    await _abrirApp(tester, fotos);
    expect(find.text('BMW 318d'), findsOneWidget);
    await _editarFoto(tester);
    expect(find.text('Fotografia indisponível'), findsOneWidget);
    await _tocar(tester, 'removerFotoVeiculo');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect((await GaragemStorage().carregar()).single.fotoId, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Eliminar o veículo limpa a fotografia depois de guardar a lista',
    (tester) async {
      fotos.dados['anterior'] = _foto();
      await preparar(fotoId: 'anterior');
      await _abrirApp(tester, fotos);
      final menu = find.byWidgetPredicate(
        (widget) => widget is Tooltip && widget.message == 'Opções de BMW 318d',
      );
      await tester.ensureVisible(menu);
      await tester.tap(menu);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Eliminar'));
      await tester.pumpAndSettle();
      expect(await GaragemStorage().carregar(), isEmpty);
      expect(fotos.dados, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A fotografia preenche o cartão sem aumentar o tamanho nem bloquear ações',
    (tester) async {
      fotos.dados['imagem'] = _foto();
      var cliques = 0;
      Future<void> mostrar(String fotoId, Brightness brilho) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: criarTema(const PreferenciasVisuais(), brilho),
            home: Scaffold(
              body: SingleChildScrollView(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    width: 320,
                    child: CartaoVeiculo(
                      veiculo: Veiculo(
                        nome: 'BMW 318d',
                        matricula: 'AA-00-BB',
                        fotoId: fotoId,
                        seguroAte: DateTime(2030, 7, 14),
                      ),
                      fotos: fotos,
                      menu: IconButton(
                        key: const ValueKey('acoesCartao'),
                        onPressed: () => cliques++,
                        icon: const Icon(Icons.more_vert),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      for (final brilho in Brightness.values) {
        await mostrar('', brilho);
        final semFoto = tester.getSize(find.byType(Card));
        await mostrar('imagem', brilho);
        expect(tester.getSize(find.byType(Card)), semFoto);
        expect(
          tester.getRect(find.byType(ImagemFotoVeiculo)),
          tester.getRect(find.byType(Card)),
        );
        final iconeOpcoes = find.descendant(
          of: find.byKey(const ValueKey('acoesCartao')),
          matching: find.byIcon(Icons.more_vert),
        );
        expect(IconTheme.of(tester.element(iconeOpcoes)).color, Colors.white);
        await tester.tap(find.byKey(const ValueKey('acoesCartao')));
        await tester.pumpAndSettle();
        expect(find.text('Seguro até 14/07/2030'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      expect(cliques, 2);
    },
  );

  testWidgets(
    'O fundo acompanha o cartão com texto aumentado em ecrã pequeno',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      fotos.dados['imagem'] = _foto();
      await tester.pumpWidget(
        MaterialApp(
          theme: criarTema(
            const PreferenciasVisuais(textoMaior: true),
            Brightness.light,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: CartaoVeiculo(
                  veiculo: const Veiculo(
                    nome: 'A minha moto elétrica para todos os dias',
                    matricula: 'AA-00-BB',
                    fotoId: 'imagem',
                  ),
                  fotos: fotos,
                  menu: IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.more_vert),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester.getRect(find.byType(ImagemFotoVeiculo)),
        tester.getRect(find.byType(Card)),
      );
      expect(
        find.text('A minha moto elétrica para todos os dias'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
