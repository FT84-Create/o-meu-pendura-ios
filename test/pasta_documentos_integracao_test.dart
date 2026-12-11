import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:o_meu_pendura/documento_veiculo.dart';
import 'package:o_meu_pendura/documentos_revisao.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'apoio_copias.dart';

final class _PreferenciasPasta extends InMemorySharedPreferencesAsync {
  _PreferenciasPasta() : super.empty();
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
  late _PreferenciasPasta preferencias;
  late DocumentosMemoriaCopia documentos;
  final hoje = DateTime(2030, 1, 15);
  DocumentoEscolhido pdf({String nome = 'apolice.pdf'}) => DocumentoEscolhido(
    nome: nome,
    bytes: documentoCopia(),
    tipo: TipoDocumentoRevisao.pdf,
  );
  DocumentoVeiculo registo({
    String id = 'p1',
    CategoriaDocumentoVeiculo categoria = CategoriaDocumentoVeiculo.seguro,
  }) => DocumentoVeiculo(
    id: id,
    titulo: id == 'p1' ? 'Apólice automóvel' : 'Inspeção aprovada',
    categoria: categoria,
    ficheiro: AnexoRevisao(
      id: 'documento-original',
      nome: 'apolice.pdf',
      tipo: TipoDocumentoRevisao.pdf,
      tamanho: documentoCopia().length,
    ),
    validade: DateTime(2030, 7, 16),
  );
  setUp(() {
    preferencias = _PreferenciasPasta();
    SharedPreferencesAsyncPlatform.instance = preferencias;
    documentos = DocumentosMemoriaCopia();
  });

  Future<void> tocar(WidgetTester tester, String chave) async {
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.tap(alvo);
    await tester.pumpAndSettle();
  }

  Future<void> campo(WidgetTester tester, String chave, String valor) async {
    final alvo = find.byKey(ValueKey(chave));
    await tester.ensureVisible(alvo);
    await tester.enterText(alvo, valor);
    await tester.pumpAndSettle();
  }

  Future<void> abrir(
    WidgetTester tester, {
    Veiculo? veiculo,
    EscolherDocumentoRevisao? escolher,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1000, 1800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await GaragemStorage().guardar([
      veiculo ?? const Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB'),
    ]);
    await tester.pumpWidget(
      MyApp(
        iniciarNaGaragem: true,
        agora: () => hoje,
        documentos: documentos,
        escolherDocumento: escolher ?? (() async => pdf()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opções de BMW 318d'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pasta de documentos'));
    await tester.pumpAndSettle();
  }

  Veiculo comPasta({
    List<DocumentoVeiculo>? pasta,
    List<Revisao> revisoes = const [],
  }) => Veiculo(
    nome: 'BMW 318d',
    matricula: 'AA-00-BB',
    documentos: pasta ?? [registo()],
    revisoes: revisoes,
  );

  testWidgets(
    'Adiciona um PDF ao veículo e mantém o documento ao reabrir a pasta',
    (tester) async {
      await abrir(tester);
      expect(find.text('Ainda não há documentos nesta pasta.'), findsOneWidget);
      await tocar(tester, 'adicionarDocumentoVeiculo');
      await tocar(tester, 'escolherDocumentoVeiculo');
      await campo(tester, 'tituloDocumentoVeiculo', 'Seguro da carrinha');
      await campo(tester, 'validadeDocumentoVeiculo', '16/07/2030');
      await campo(
        tester,
        'observacoesDocumentoVeiculo',
        'Contacto da assistência',
      );
      await tocar(tester, 'guardarDocumentoVeiculo');
      final pasta = (await GaragemStorage().carregar()).single.documentos;
      expect(pasta, hasLength(1));
      expect(pasta.single.titulo, 'Seguro da carrinha');
      expect(pasta.single.validade, DateTime(2030, 7, 16));
      expect(documentos.dados[pasta.single.ficheiro.id], documentoCopia());
      expect(find.text('Seguro da carrinha'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Opções de BMW 318d'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Pasta de documentos'));
      await tester.pumpAndSettle();
      expect(find.text('Seguro da carrinha'), findsOneWidget);
    },
  );

  testWidgets('Pede um ficheiro e valida a data antes de gravar', (
    tester,
  ) async {
    await abrir(tester);
    await tocar(tester, 'adicionarDocumentoVeiculo');
    await campo(tester, 'tituloDocumentoVeiculo', 'Documento');
    await tocar(tester, 'guardarDocumentoVeiculo');
    expect(
      find.text('Escolhe um documento PDF ou uma fotografia JPG/PNG.'),
      findsOneWidget,
    );
    await tocar(tester, 'escolherDocumentoVeiculo');
    await campo(tester, 'validadeDocumentoVeiculo', '30/02/2030');
    await tocar(tester, 'guardarDocumentoVeiculo');
    expect(find.text('Indica uma data válida: dd/mm/aaaa.'), findsOneWidget);
    expect(documentos.tentativas, 0);
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect((await GaragemStorage().carregar()).single.documentos, isEmpty);
  });

  testWidgets('Cancelar a seleção ou a edição mantém a pasta e os ficheiros', (
    tester,
  ) async {
    documentos.dados['documento-original'] = documentoCopia();
    await abrir(tester, veiculo: comPasta(), escolher: () async => null);
    await tocar(tester, 'editarDocumento-p1');
    await tocar(tester, 'escolherDocumentoVeiculo');
    await campo(tester, 'tituloDocumentoVeiculo', 'Alteração cancelada');
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(
      (await GaragemStorage().carregar()).single.documentos.single.titulo,
      'Apólice automóvel',
    );
    expect(documentos.tentativas, 0);
    expect(documentos.eliminados, isEmpty);
  });

  testWidgets(
    'Uma falha ao substituir limpa o novo ficheiro e permite repetir',
    (tester) async {
      documentos.dados['documento-original'] = documentoCopia();
      await abrir(
        tester,
        veiculo: comPasta(),
        escolher: () async => pdf(nome: 'nova-apolice.pdf'),
      );
      await tocar(tester, 'editarDocumento-p1');
      await tocar(tester, 'escolherDocumentoVeiculo');
      preferencias.falhar = true;
      await tocar(tester, 'guardarDocumentoVeiculo');
      expect(
        find.textContaining('Não foi possível guardar o documento.'),
        findsOneWidget,
      );
      expect(documentos.dados.keys, ['documento-original']);
      expect(
        (await GaragemStorage().carregar())
            .single
            .documentos
            .single
            .ficheiro
            .id,
        'documento-original',
      );
      preferencias.falhar = false;
      await tocar(tester, 'guardarDocumentoVeiculo');
      final ficheiro =
          (await GaragemStorage().carregar()).single.documentos.single.ficheiro;
      expect(ficheiro.nome, 'nova-apolice.pdf');
      expect(ficheiro.id, isNot('documento-original'));
      expect(documentos.dados.keys, [ficheiro.id]);
    },
  );

  testWidgets(
    'Editar o nome e a categoria conserva o ficheiro e atualiza o filtro',
    (tester) async {
      documentos.dados['documento-original'] = documentoCopia();
      await abrir(tester, veiculo: comPasta());
      await tocar(tester, 'filtroDocumentos-todas');
      await tester.tap(find.text('Seguro').last);
      await tester.pumpAndSettle();
      await tocar(tester, 'editarDocumento-p1');
      await campo(tester, 'tituloDocumentoVeiculo', 'Certificado');
      await tocar(tester, 'categoriaDocumentoVeiculo');
      await tester.tap(find.text('Outros').last);
      await tester.pumpAndSettle();
      await tocar(tester, 'guardarDocumentoVeiculo');
      expect(
        find.byKey(const ValueKey('filtroDocumentos-todas')),
        findsOneWidget,
      );
      expect(find.text('Certificado'), findsOneWidget);
      final documento =
          (await GaragemStorage().carregar()).single.documentos.single;
      expect(documento.categoria, CategoriaDocumentoVeiculo.outros);
      expect(documento.ficheiro.id, 'documento-original');
      expect(documentos.tentativas, 0);
    },
  );

  testWidgets(
    'Eliminar a referência da pasta conserva um anexo usado no histórico',
    (tester) async {
      documentos.dados['documento-original'] = documentoCopia();
      await abrir(
        tester,
        veiculo: comPasta(
          revisoes: [
            Revisao(
              id: 'r1',
              titulo: 'Intervenção',
              data: hoje,
              anexo: registo().ficheiro,
            ),
          ],
        ),
      );
      await tocar(tester, 'eliminarDocumento-p1');
      await tocar(tester, 'confirmarEliminarDocumento');
      final veiculo = (await GaragemStorage().carregar()).single;
      expect(veiculo.documentos, isEmpty);
      expect(veiculo.revisoes.single.anexo!.id, 'documento-original');
      expect(documentos.dados.containsKey('documento-original'), isTrue);
      expect(documentos.eliminados, isEmpty);
    },
  );

  testWidgets('Só elimina os bytes depois de confirmar e guardar a remoção', (
    tester,
  ) async {
    documentos.dados['documento-original'] = documentoCopia();
    await abrir(tester, veiculo: comPasta());
    await tocar(tester, 'eliminarDocumento-p1');
    await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
    await tester.pumpAndSettle();
    expect(documentos.eliminados, isEmpty);
    preferencias.falhar = true;
    await tocar(tester, 'eliminarDocumento-p1');
    await tocar(tester, 'confirmarEliminarDocumento');
    expect(documentos.eliminados, isEmpty);
    expect((await GaragemStorage().carregar()).single.documentos, hasLength(1));
    preferencias.falhar = false;
    await tocar(tester, 'eliminarDocumento-p1');
    await tocar(tester, 'confirmarEliminarDocumento');
    expect((await GaragemStorage().carregar()).single.documentos, isEmpty);
    expect(documentos.dados, isEmpty);
    expect(documentos.eliminados, ['documento-original']);
  });

  testWidgets('Abre fotografias e apresenta a validade terminada', (
    tester,
  ) async {
    final bytes = fotografiaCopia();
    documentos.dados['imagem'] = bytes;
    await abrir(
      tester,
      veiculo: comPasta(
        pasta: [
          DocumentoVeiculo(
            id: 'foto',
            titulo: 'Documento fotografado',
            categoria: CategoriaDocumentoVeiculo.identificacao,
            ficheiro: AnexoRevisao(
              id: 'imagem',
              nome: 'documento.png',
              tipo: TipoDocumentoRevisao.png,
              tamanho: bytes.length,
            ),
            validade: DateTime(2029, 12, 31),
          ),
        ],
      ),
    );
    expect(find.text('Validade terminada em 31/12/2029'), findsOneWidget);
    await tocar(tester, 'abrirDocumento-foto');
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (w) => w is Image && w.semanticLabel == 'documento.png',
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('Recusa ficheiros de formato diferente antes de os copiar', (
    tester,
  ) async {
    await abrir(
      tester,
      escolher: () async => DocumentoEscolhido(
        nome: 'falso.pdf',
        bytes: Uint8List.fromList(utf8.encode('Não é um PDF')),
        tipo: TipoDocumentoRevisao.pdf,
      ),
    );
    await tocar(tester, 'adicionarDocumentoVeiculo');
    await tocar(tester, 'escolherDocumentoVeiculo');
    expect(
      find.text('Escolhe uma fotografia JPG/PNG ou um documento PDF.'),
      findsOneWidget,
    );
    expect(documentos.tentativas, 0);
  });
}
