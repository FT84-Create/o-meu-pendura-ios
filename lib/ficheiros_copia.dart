import 'idiomas_app.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'formato_copia.dart';

class FicheiroCopiaSeguranca {
  const FicheiroCopiaSeguranca({required this.nome, required this.bytes});
  final String nome;
  final Uint8List bytes;
}

typedef EscolherCopiaSeguranca = Future<FicheiroCopiaSeguranca?> Function();

enum ResultadoGuardarCopia { guardado, cancelado, transferenciaIniciada }

typedef GuardarFicheiroCopia = Future<ResultadoGuardarCopia> Function(
  String nome,
  Uint8List bytes,
);

Future<FicheiroCopiaSeguranca?> escolherFicheiroCopia() async {
  final ficheiro = await FilePicker.pickFile(
    type: FileType.custom,
    allowedExtensions: ['json'],
    dialogTitle: t("Escolher cópia de segurança"),
  );
  if (ficheiro == null) return null;
  final tamanho = await ficheiro.length();
  if (tamanho != null && tamanho > limiteCopiaSeguranca) {
    throw FalhaCopiaSeguranca(t("Escolhe uma cópia com até 50 MB."));
  }
  final blocos = <Uint8List>[];
  var total = 0;
  await for (final bloco in ficheiro.readAsByteStream()) {
    total += bloco.length;
    if (total > limiteCopiaSeguranca) {
      throw FalhaCopiaSeguranca(t("Escolhe uma cópia com até 50 MB."));
    }
    blocos.add(bloco);
  }
  final bytes = Uint8List(total);
  var posicao = 0;
  for (final bloco in blocos) {
    bytes.setRange(posicao, posicao + bloco.length, bloco);
    posicao += bloco.length;
  }
  return FicheiroCopiaSeguranca(
    nome: ficheiro.name.split(RegExp(r'[/\\]')).last,
    bytes: bytes,
  );
}

Future<ResultadoGuardarCopia> guardarFicheiroCopia(
  String nome,
  Uint8List bytes,
) async {
  final destino = await FilePicker.saveFile(
    fileName: nome,
    bytes: bytes,
    mimeType: 'application/json',
    dialogTitle: t("Guardar cópia de segurança"),
  );
  // No modo padrão do navegador, o seletor inicia a transferência e devolve
  // null. Esse resultado não confirma uma gravação nem um cancelamento.
  if (kIsWeb) return ResultadoGuardarCopia.transferenciaIniciada;
  return destino == null
      ? ResultadoGuardarCopia.cancelado
      : ResultadoGuardarCopia.guardado;
}
