import 'idiomas_app.dart';

import 'dart:math';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

import 'revisao.dart';

class FalhaDocumento implements Exception {
  const FalhaDocumento(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class DocumentoEscolhido {
  const DocumentoEscolhido({
    required this.nome,
    required this.bytes,
    required this.tipo,
  });
  final String nome;
  final Uint8List bytes;
  final TipoDocumentoRevisao tipo;
}

typedef EscolherDocumentoRevisao = Future<DocumentoEscolhido?> Function();

TipoDocumentoRevisao identificarDocumento(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > limiteDocumentoRevisao) {
    throw FalhaDocumento(t("Escolhe um documento com até 10 MB."));
  }
  if (bytes.length >= 5 &&
      bytes[0] == 37 &&
      bytes[1] == 80 &&
      bytes[2] == 68 &&
      bytes[3] == 70 &&
      bytes[4] == 45) {
    return TipoDocumentoRevisao.pdf;
  }
  if (bytes.length >= 3 &&
      bytes[0] == 255 &&
      bytes[1] == 216 &&
      bytes[2] == 255) {
    return TipoDocumentoRevisao.jpeg;
  }
  const png = [137, 80, 78, 71, 13, 10, 26, 10];
  if (bytes.length >= 8 && listEquals(bytes.sublist(0, 8), png)) {
    return TipoDocumentoRevisao.png;
  }
  throw FalhaDocumento(
    t("Escolhe uma fotografia JPG/PNG ou um documento PDF."),
  );
}

Future<DocumentoEscolhido?> escolherDocumentoRevisao() async {
  final ficheiro = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    dialogTitle: t("Escolher documento (PDF ou imagem)"),
  );
  if (ficheiro == null) return null;
  final tamanho = await ficheiro.length();
  if (tamanho != null && tamanho > limiteDocumentoRevisao) {
    throw FalhaDocumento(t("O documento ultrapassa o limite de 10 MB."));
  }
  final blocos = <Uint8List>[];
  var tamanhoLido = 0;
  await for (final bloco in ficheiro.readAsByteStream()) {
    tamanhoLido += bloco.length;
    if (tamanhoLido > limiteDocumentoRevisao) {
      throw FalhaDocumento(t("O documento ultrapassa o limite de 10 MB."));
    }
    blocos.add(bloco);
  }
  final bytes = Uint8List(tamanhoLido);
  var posicao = 0;
  for (final bloco in blocos) {
    bytes.setRange(posicao, posicao + bloco.length, bloco);
    posicao += bloco.length;
  }
  return DocumentoEscolhido(
    nome: ficheiro.name.split(RegExp(r'[/\\]')).last,
    bytes: bytes,
    tipo: identificarDocumento(bytes),
  );
}

abstract interface class ArmazenamentoDocumentosRevisao {
  Future<Uint8List?> ler(String id);
  Future<String> guardar(Uint8List bytes);
  Future<void> eliminar(String id);
}

class DocumentosRevisaoLocais implements ArmazenamentoDocumentosRevisao {
  const DocumentosRevisaoLocais();
  static Future<LazyBox<Uint8List>>? _abertura;

  static Future<LazyBox<Uint8List>> _abrir() async {
    try {
      await Hive.initFlutter('o_meu_pendura');
      return await Hive.openLazyBox<Uint8List>(
        'o_meu_pendura_documentos_revisao_v1',
      );
    } catch (_) {
      _abertura = null;
      rethrow;
    }
  }

  Future<LazyBox<Uint8List>> _caixa() => _abertura ??= _abrir();

  @override
  Future<Uint8List?> ler(String id) async => (await _caixa()).get(id);

  @override
  Future<String> guardar(Uint8List bytes) async {
    identificarDocumento(bytes);
    final caixa = await _caixa();
    final aleatorio = Random.secure();
    String id;
    do {
      id =
          'documento_${DateTime.now().microsecondsSinceEpoch}_'
          '${aleatorio.nextInt(0x7fffffff)}';
    } while (caixa.containsKey(id));
    await caixa.put(id, Uint8List.fromList(bytes));
    return id;
  }

  @override
  Future<void> eliminar(String id) async => (await _caixa()).delete(id);
}

Future<void> eliminarDocumentoSemInterromper(
  ArmazenamentoDocumentosRevisao documentos,
  String id,
) async {
  try {
    await documentos.eliminar(id);
  } catch (_) {
    // A limpeza não invalida uma gravação de dados já confirmada.
  }
}
