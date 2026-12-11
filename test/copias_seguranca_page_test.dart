import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/ficheiros_copia.dart';
import 'package:o_meu_pendura/formato_copia.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/main.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'apoio_copias.dart';

final class _PreferenciasCopia extends InMemorySharedPreferencesAsync {
  _PreferenciasCopia() : super.empty();
  bool falhar = false;
  int escritas = 0;

  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    if (key == GaragemStorage.chave) {
      if (falhar) throw StateError('Falha da garagem');
      escritas++;
    }
    return super.setString(key, value, options);
  }
}

Future<void> _tocar(WidgetTester tester, String chave) async {
  final alvo = find.byKey(ValueKey(chave));
  await tester.ensureVisible(alvo);
  await tester.tap(alvo);
  await tester.pumpAndSettle();
}

void main() {
  late _PreferenciasCopia preferencias;
  late FotosMemoriaCopia fotos;
  late DocumentosMemoriaCopia documentos;
  setUp(() {
    preferencias = _PreferenciasCopia();
    SharedPreferencesAsyncPlatform.instance = preferencias;
    fotos = FotosMemoriaCopia();
    documentos = DocumentosMemoriaCopia();
  });

  Future<void> abrir(
    WidgetTester tester, {
    EscolherCopiaSeguranca? escolher,
    GuardarFicheiroCopia? guardar,
    List<Veiculo>? atuais,
    bool garagemCorrompida = false,
  }) async {
    await GaragemStorage().guardar(
      atuais ??
          [const Veiculo(nome: 'Viatura anterior', matricula: '11-AA-22')],
    );
    preferencias.escritas = 0;
    if (garagemCorrompida) {
      await SharedPreferencesAsync().setString(
        GaragemStorage.chave,
        '{inválido',
      );
      preferencias.escritas = 0;
    }
    await tester.pumpWidget(
      MyApp(
        iniciarNaGaragem: true,
        fotos: fotos,
        documentos: documentos,
        escolherCopia:
            escolher ??
            (() async => FicheiroCopiaSeguranca(
              nome: 'garagem.pendura.json',
              bytes: ficheiroCopiaTeste(),
            )),
        guardarCopia:
            guardar ?? ((_, bytes) async => ResultadoGuardarCopia.guardado),
        lerCopia: (bytes) async => lerCopiaSeguranca(bytes),
        // O mesmo codificador, sem tarefas externas ao relógio dos testes.
        prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
        agora: () => DateTime(2026, 11, 21, 12),
      ),
    );
    await tester.pumpAndSettle();
    await _tocar(tester, 'abrirCopiasSeguranca');
  }

  testWidgets('Mostra o conteúdo da cópia sem alterar a garagem', (
    tester,
  ) async {
    await abrir(tester);
    await _tocar(tester, 'escolherCopia');
    expect(find.text('Veículos: 1'), findsOneWidget);
    expect(find.text('Intervenções: 1'), findsOneWidget);
    expect(find.text('Fotografias: 1'), findsOneWidget);
    expect(find.text('Documentos: 1'), findsOneWidget);
    expect(preferencias.escritas, 0);
    expect(fotos.tentativas, 0);
    expect(documentos.tentativas, 0);
    expect((await GaragemStorage().carregar()).single.nome, 'Viatura anterior');
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cancelar a seleção ou a confirmação mantém todos os dados', (
    tester,
  ) async {
    var cancelar = true;
    await abrir(
      tester,
      escolher: () async => cancelar
          ? null
          : FicheiroCopiaSeguranca(
              nome: 'garagem.pendura.json',
              bytes: ficheiroCopiaTeste(),
            ),
    );
    await _tocar(tester, 'escolherCopia');
    expect(find.byKey(const ValueKey('restaurarCopia')), findsNothing);
    cancelar = false;
    await _tocar(tester, 'escolherCopia');
    await _tocar(tester, 'restaurarCopia');
    expect(find.text('Substituir a garagem atual?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(preferencias.escritas, 0);
    expect(fotos.tentativas, 0);
    expect(documentos.tentativas, 0);
    expect((await GaragemStorage().carregar()).single.nome, 'Viatura anterior');
  });

  testWidgets('Uma cópia inválida não permite restaurar nem altera a garagem', (
    tester,
  ) async {
    await abrir(
      tester,
      escolher: () async => FicheiroCopiaSeguranca(
        nome: 'outro.json',
        bytes: Uint8List.fromList([1, 2, 3]),
      ),
    );
    await _tocar(tester, 'escolherCopia');
    expect(find.byKey(const ValueKey('restaurarCopia')), findsNothing);
    expect(find.textContaining('Não foi possível ler a cópia'), findsOneWidget);
    expect(preferencias.escritas, 0);
    expect((await GaragemStorage().carregar()).single.nome, 'Viatura anterior');
  });

  testWidgets(
    'Só elimina os ficheiros antigos depois de confirmar o restauro',
    (tester) async {
      Uint8List? exportada;
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      final anterior = Veiculo.fromJson({
        ...veiculoCopia().toJson(),
        'nome': 'Viatura anterior',
      });
      await abrir(
        tester,
        atuais: [anterior],
        guardar: (_, bytes) async {
          exportada = bytes;
          return ResultadoGuardarCopia.guardado;
        },
      );
      await _tocar(tester, 'escolherCopia');
      await _tocar(tester, 'restaurarCopia');
      expect(fotos.dados.keys, ['foto-original']);
      expect(documentos.dados.keys, ['documento-original']);
      await _tocar(tester, 'confirmarRestauro');
      expect(find.text('Garagem restaurada com sucesso.'), findsOneWidget);
      final atual = (await GaragemStorage().carregar()).single;
      expect(atual.nome, 'BMW 318d');
      expect(atual.fotoId, isNot('foto-original'));
      expect(atual.revisoes.single.anexo!.id, isNot('documento-original'));
      expect(fotos.dados.keys, [atual.fotoId]);
      expect(documentos.dados.keys, [atual.revisoes.single.anexo!.id]);
      expect(fotos.dados[atual.fotoId], fotografiaCopia());
      expect(
        documentos.dados[atual.revisoes.single.anexo!.id],
        documentoCopia(),
      );
      await _tocar(tester, 'exportarCopia');
      expect(exportada, isNotNull);
      expect(
        lerCopiaSeguranca(exportada!).veiculos.single.toJson(),
        atual.toJson(),
      );
      Navigator.of(tester.element(find.text('Cópia de segurança'))).pop();
      await tester.pumpAndSettle();
      expect(find.text('BMW 318d'), findsOneWidget);
      expect(find.text('Viatura anterior'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma falha de gravação preserva a garagem anterior e permite repetir',
    (tester) async {
      await abrir(tester);
      await _tocar(tester, 'escolherCopia');
      preferencias.falhar = true;
      await _tocar(tester, 'restaurarCopia');
      await _tocar(tester, 'confirmarRestauro');
      expect(
        find.textContaining('A garagem anterior foi mantida'),
        findsOneWidget,
      );
      expect(
        (await GaragemStorage().carregar()).single.nome,
        'Viatura anterior',
      );
      expect(fotos.dados, isEmpty);
      expect(documentos.dados, isEmpty);
      preferencias.falhar = false;
      await _tocar(tester, 'restaurarCopia');
      await _tocar(tester, 'confirmarRestauro');
      expect((await GaragemStorage().carregar()).single.nome, 'BMW 318d');
    },
  );

  testWidgets('Permite recuperar uma garagem que não consegue abrir', (
    tester,
  ) async {
    await abrir(tester, garagemCorrompida: true);
    final exportar = tester.widget<FilledButton>(
      find.byKey(const ValueKey('exportarCopia')),
    );
    expect(exportar.onPressed, isNull);
    await _tocar(tester, 'escolherCopia');
    await _tocar(tester, 'restaurarCopia');
    await _tocar(tester, 'confirmarRestauro');
    expect((await GaragemStorage().carregar()).single.nome, 'BMW 318d');
    Navigator.of(tester.element(find.text('Cópia de segurança'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('BMW 318d'), findsOneWidget);
    expect(find.text('Não foi possível carregar a garagem.'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Cancelar a gravação do ficheiro não apresenta uma exportação concluída',
    (tester) async {
      var tentativas = 0;
      await abrir(
        tester,
        guardar: (_, bytes) async {
          tentativas++;
          return ResultadoGuardarCopia.cancelado;
        },
      );
      await _tocar(tester, 'exportarCopia');
      expect(tentativas, 1);
      expect(find.text('Exportação cancelada.'), findsOneWidget);
      expect(find.textContaining('Cópia exportada.'), findsNothing);
      expect(preferencias.escritas, 0);
      expect(
        (await GaragemStorage().carregar()).single.nome,
        'Viatura anterior',
      );
    },
  );

  testWidgets(
    'Uma cópia vazia exige confirmação explícita antes de esvaziar a garagem',
    (tester) async {
      final dados = conteudoCopia(veiculos: []);
      dados['fotografias'] = <String, String>{};
      dados['documentos'] = <String, String>{};
      await abrir(
        tester,
        escolher: () async => FicheiroCopiaSeguranca(
          nome: 'vazia.pendura.json',
          bytes: codificarConteudoCopia(dados),
        ),
      );
      await _tocar(tester, 'escolherCopia');
      await _tocar(tester, 'restaurarCopia');
      expect(
        find.textContaining('O restauro deixará a garagem sem veículos'),
        findsOneWidget,
      );
      expect((await GaragemStorage().carregar()), hasLength(1));
      await _tocar(tester, 'confirmarRestauro');
      expect(await GaragemStorage().carregar(), isEmpty);
    },
  );

  testWidgets('Durante o restauro impede ações repetidas e a saída da página', (
    tester,
  ) async {
    await abrir(tester);
    await _tocar(tester, 'escolherCopia');
    fotos.pendente = Completer<void>();
    await _tocar(tester, 'restaurarCopia');
    await tester.tap(find.byKey(const ValueKey('confirmarRestauro')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    final exportar = tester.widget<FilledButton>(
      find.byKey(const ValueKey('exportarCopia')),
    );
    expect(exportar.onPressed, isNull);
    expect(fotos.tentativas, 1);
    final contexto = tester.element(find.text('Cópia de segurança'));
    expect(await Navigator.of(contexto).maybePop(), isTrue);
    await tester.pump();
    expect(find.text('Cópia de segurança'), findsOneWidget);
    fotos.pendente!.complete();
    await tester.pumpAndSettle();
    expect(find.text('Garagem restaurada com sucesso.'), findsOneWidget);
    expect(preferencias.escritas, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Exportar entrega um ficheiro completo e não modifica a garagem',
    (tester) async {
      Uint8List? entregue;
      String? nome;
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      await abrir(
        tester,
        atuais: [veiculoCopia()],
        guardar: (n, bytes) async {
          nome = n;
          entregue = bytes;
          return ResultadoGuardarCopia.guardado;
        },
      );
      await _tocar(tester, 'exportarCopia');
      expect(entregue, isNotNull);
      expect(nome, 'o_meu_pendura_2026-11-21_120000.pendura.json');
      final copia = lerCopiaSeguranca(entregue!);
      expect(copia.veiculos.single.toJson(), veiculoCopia().toJson());
      expect(copia.documentos.values.single, documentoCopia());
      expect(preferencias.escritas, 0);
      expect(find.textContaining('Cópia exportada.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Uma transferência do navegador não é apresentada como cancelada',
    (tester) async {
      Uint8List? entregue;
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      await abrir(
        tester,
        atuais: [veiculoCopia()],
        guardar: (_, bytes) async {
          entregue = bytes;
          return ResultadoGuardarCopia.transferenciaIniciada;
        },
      );
      await _tocar(tester, 'exportarCopia');
      expect(entregue, isNotNull);
      expect(
        lerCopiaSeguranca(entregue!).veiculos.single.toJson(),
        veiculoCopia().toJson(),
      );
      expect(
        find.textContaining('Transferência da cópia iniciada.'),
        findsOneWidget,
      );
      expect(find.text('Exportação cancelada.'), findsNothing);
      expect(find.textContaining('Cópia exportada.'), findsNothing);
      expect(preferencias.escritas, 0);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'A pré-visualização adapta-se a ecrãs pequenos e texto aumentado',
    (tester) async {
      tester.view.physicalSize = const Size(320, 700);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await abrir(tester);
      await _tocar(tester, 'escolherCopia');
      await tester.ensureVisible(find.byKey(const ValueKey('restaurarCopia')));
      expect(find.text('Veículos: 1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
