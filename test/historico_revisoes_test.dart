import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:o_meu_pendura/documentos_revisao.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/leitura_revisao.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

class _DocumentosMemoria implements ArmazenamentoDocumentosRevisao {
  final dados = <String, Uint8List>{};
  final eliminados = <String>[];
  bool falharGuardar = false;
  @override
  Future<Uint8List?> ler(String id) async => dados[id];
  @override
  Future<String> guardar(Uint8List bytes) async {
    if (falharGuardar) throw StateError('Falha de documento');
    final id = 'doc-${dados.length}';
    dados[id] = Uint8List.fromList(bytes);
    return id;
  }

  @override
  Future<void> eliminar(String id) async {
    eliminados.add(id);
    dados.remove(id);
  }
}

final class _PreferenciasHistorico extends InMemorySharedPreferencesAsync {
  _PreferenciasHistorico() : super.empty();
  bool falhar = false;
  Completer<void>? pendente;
  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == GaragemStorage.chave) {
      await pendente?.future;
      if (falhar) throw StateError('Falha de metadados');
    }
    return super.setString(key, value, options);
  }
}

DocumentoEscolhido _pdf() => DocumentoEscolhido(
  nome: 'fatura.pdf',
  bytes: Uint8List.fromList(utf8.encode('%PDF-1.4\nDocumento de teste')),
  tipo: TipoDocumentoRevisao.pdf,
);

Future<void> _tocar(WidgetTester tester, String chave) async {
  final alvo = find.byKey(ValueKey(chave));
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

Future<void> _campo(WidgetTester tester, String chave, String valor) async {
  final alvo = find.byKey(ValueKey(chave));
  await tester.ensureVisible(alvo);
  await tester.enterText(alvo, valor);
  await tester.pumpAndSettle();
}

void main() {
  late _DocumentosMemoria documentos;
  late _PreferenciasHistorico preferencias;
  setUp(() {
    documentos = _DocumentosMemoria();
    preferencias = _PreferenciasHistorico();
    SharedPreferencesAsyncPlatform.instance = preferencias;
  });

  Future<void> abrir(
    WidgetTester tester, {
    List<Revisao> revisoes = const [],
    EscolherDocumentoRevisao? escolher,
    LerDocumentoRevisao? ler,
  }) async {
    await GaragemStorage().guardar([
      Veiculo(nome: 'BMW 318d', matricula: 'AA-00-BB', revisoes: revisoes),
    ]);
    await tester.pumpWidget(
      MyApp(
        iniciarNaGaragem: true,
        documentos: documentos,
        escolherDocumento: escolher ?? (() async => _pdf()),
        lerDocumento:
            ler ??
            ((_) async => const ResultadoLeituraRevisao(
              'Data: 19/11/2026\nKM: 169500\nTOTAL 245,90 €\nFiltro de óleo\nSubstituição do óleo',
            )),
      ),
    );
    await tester.pumpAndSettle();
    final menu = find.byWidgetPredicate(
      (w) => w is Tooltip && w.message == 'Opções de BMW 318d',
    );
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Histórico de intervenções'));
    await tester.pumpAndSettle();
  }

  testWidgets('Acrescenta revisão manual e conserva-a ao voltar a carregar', (
    tester,
  ) async {
    await abrir(tester);
    expect(find.text('Ainda não há intervenções guardadas.'), findsOneWidget);
    await _tocar(tester, 'novaRevisao');
    await _campo(tester, 'revisaoData', '19/11/2026');
    await _campo(tester, 'revisaoKm', '169500');
    await _campo(tester, 'revisaoMateriais', 'Óleo e filtro');
    await _campo(tester, 'revisaoValor', '245,90');
    await _tocar(tester, 'guardarRevisao');
    final guardadas = (await GaragemStorage().carregar()).single.revisoes;
    expect(guardadas, hasLength(1));
    expect(guardadas.single.quilometros, 169500);
    expect(guardadas.single.valorCentimos, 24590);
    expect(guardadas.single.materiais, 'Óleo e filtro');
    expect(documentos.dados, isEmpty);
    expect(find.text('169 500 km'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Importação sugere dados mas só grava após confirmação', (
    tester,
  ) async {
    await abrir(tester);
    await _tocar(tester, 'novaRevisao');
    await _tocar(tester, 'importarDocumentoRevisao');
    expect(documentos.dados, isEmpty);
    expect((await GaragemStorage().carregar()).single.revisoes, isEmpty);
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('revisaoKm')))
          .controller!
          .text,
      '169500',
    );
    await _campo(tester, 'revisaoKm', '169520');
    await _tocar(tester, 'guardarRevisao');
    final revisao = (await GaragemStorage().carregar()).single.revisoes.single;
    expect(revisao.quilometros, 169520);
    expect(revisao.anexo!.nome, 'fatura.pdf');
    expect(documentos.dados[revisao.anexo!.id], _pdf().bytes);
    expect(revisao.textoDocumento, contains('TOTAL'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar importação não guarda documentos ou revisões', (
    tester,
  ) async {
    await abrir(tester);
    await _tocar(tester, 'novaRevisao');
    await _tocar(tester, 'importarDocumentoRevisao');
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(documentos.dados, isEmpty);
    expect((await GaragemStorage().carregar()).single.revisoes, isEmpty);
  });

  testWidgets('Leitura não substitui campos já introduzidos pelo utilizador', (
    tester,
  ) async {
    await abrir(tester);
    await _tocar(tester, 'novaRevisao');
    await _campo(tester, 'revisaoKm', '168000');
    await _tocar(tester, 'importarDocumentoRevisao');
    expect(
      tester
          .widget<TextFormField>(find.byKey(const ValueKey('revisaoKm')))
          .controller!
          .text,
      '168000',
    );
  });

  testWidgets(
    'Falha de leitura permite guardar o documento com dados manuais',
    (tester) async {
      await abrir(
        tester,
        ler: (_) async => throw StateError('OCR indisponível'),
      );
      await _tocar(tester, 'novaRevisao');
      await _tocar(tester, 'importarDocumentoRevisao');
      expect(
        find.textContaining('Não foi possível importar ou ler'),
        findsOneWidget,
      );
      await _campo(tester, 'revisaoData', '19/11/2026');
      await _tocar(tester, 'guardarRevisao');
      expect(
        (await GaragemStorage().carregar()).single.revisoes.single.anexo,
        isNotNull,
      );
    },
  );

  testWidgets(
    'Falha na gravação dos metadados desfaz apenas o documento novo',
    (tester) async {
      await abrir(tester);
      await _tocar(tester, 'novaRevisao');
      await _tocar(tester, 'importarDocumentoRevisao');
      preferencias.falhar = true;
      await _tocar(tester, 'guardarRevisao');
      expect(documentos.dados, isEmpty);
      expect(documentos.eliminados, ['doc-0']);
      expect((await GaragemStorage().carregar()).single.revisoes, isEmpty);
      expect(
        find.textContaining('Não foi possível guardar a intervenção'),
        findsOneWidget,
      );
      preferencias.falhar = false;
      await _tocar(tester, 'guardarRevisao');
      expect((await GaragemStorage().carregar()).single.revisoes, hasLength(1));
    },
  );

  testWidgets(
    'Falha ao guardar documento não grava uma referência inexistente',
    (tester) async {
      await abrir(tester);
      await _tocar(tester, 'novaRevisao');
      await _tocar(tester, 'importarDocumentoRevisao');
      documentos.falharGuardar = true;
      await _tocar(tester, 'guardarRevisao');
      expect((await GaragemStorage().carregar()).single.revisoes, isEmpty);
      expect(documentos.dados, isEmpty);
    },
  );

  testWidgets('Remover documento só o elimina após guardar a revisão', (
    tester,
  ) async {
    documentos.dados['antigo'] = _pdf().bytes;
    final revisao = Revisao(
      id: 'r1',
      titulo: 'Revisão anual',
      data: DateTime(2026, 11, 19),
      anexo: AnexoRevisao(
        id: 'antigo',
        nome: 'fatura.pdf',
        tipo: TipoDocumentoRevisao.pdf,
        tamanho: _pdf().bytes.length,
      ),
    );
    await abrir(tester, revisoes: [revisao]);
    await _tocar(tester, 'editar-revisao-r1');
    await _tocar(tester, 'removerDocumentoRevisao');
    expect(documentos.dados.containsKey('antigo'), isTrue);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(documentos.dados.containsKey('antigo'), isTrue);
    await _tocar(tester, 'editar-revisao-r1');
    await _tocar(tester, 'removerDocumentoRevisao');
    await _tocar(tester, 'guardarRevisao');
    expect(documentos.dados.containsKey('antigo'), isFalse);
    expect(
      (await GaragemStorage().carregar()).single.revisoes.single.anexo,
      isNull,
    );
  });

  testWidgets(
    'Eliminar revisão também limpa o seu documento após confirmação',
    (tester) async {
      documentos.dados['antigo'] = _pdf().bytes;
      await abrir(
        tester,
        revisoes: [
          Revisao(
            id: 'r1',
            titulo: 'Revisão anual',
            data: DateTime(2026, 11, 19),
            anexo: AnexoRevisao(
              id: 'antigo',
              nome: 'fatura.pdf',
              tipo: TipoDocumentoRevisao.pdf,
              tamanho: _pdf().bytes.length,
            ),
          ),
        ],
      );
      await _tocar(tester, 'eliminar-revisao-r1');
      expect(documentos.dados.containsKey('antigo'), isTrue);
      await tester.tap(find.text('Eliminar intervenção'));
      await tester.pumpAndSettle();
      expect((await GaragemStorage().carregar()).single.revisoes, isEmpty);
      expect(documentos.dados, isEmpty);
    },
  );

  testWidgets('Durante a leitura os controlos ficam bloqueados', (
    tester,
  ) async {
    final leitura = Completer<ResultadoLeituraRevisao>();
    await abrir(tester, ler: (_) => leitura.future);
    await _tocar(tester, 'novaRevisao');
    await tester.tap(find.byKey(const ValueKey('importarDocumentoRevisao')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('guardarRevisao')))
          .onPressed,
      isNull,
    );
    leitura.complete(const ResultadoLeituraRevisao('Data: 19/11/2026'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const ValueKey('guardarRevisao')))
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('Editar os dados do veículo conserva o histórico existente', (
    tester,
  ) async {
    await abrir(
      tester,
      revisoes: [
        Revisao(
          id: 'r1',
          titulo: 'Óleo e filtro',
          data: DateTime(2026, 11, 19),
          quilometros: 169500,
        ),
      ],
    );
    Navigator.of(tester.element(find.text('Histórico de intervenções'))).pop();
    await tester.pumpAndSettle();
    final menu = find.byWidgetPredicate(
      (w) => w is Tooltip && w.message == 'Opções de BMW 318d',
    );
    await tester.ensureVisible(menu);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'BMW 318d atualizado',
    );
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    final veiculo = (await GaragemStorage().carregar()).single;
    expect(veiculo.nome, 'BMW 318d atualizado');
    expect(veiculo.revisoes.single.id, 'r1');
    expect(veiculo.revisoes.single.quilometros, 169500);
  });

  test('Valida o conteúdo do documento além da extensão do nome', () {
    expect(identificarDocumento(_pdf().bytes), TipoDocumentoRevisao.pdf);
    expect(
      () => identificarDocumento(Uint8List.fromList(utf8.encode('texto.exe'))),
      throwsA(isA<FalhaDocumento>()),
    );
    expect(
      () => identificarDocumento(Uint8List(limiteDocumentoRevisao + 1)),
      throwsA(isA<FalhaDocumento>()),
    );
  });
}
