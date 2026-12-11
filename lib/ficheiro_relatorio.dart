import 'idiomas_app.dart';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:printing/printing.dart';

enum ResultadoGuardarRelatorio { guardado, cancelado, transferenciaIniciada }

typedef GuardarRelatorioPdf = Future<ResultadoGuardarRelatorio> Function(
  String nome,
  Uint8List bytes,
);
typedef PartilharRelatorioPdf = Future<bool> Function(
  String nome,
  Uint8List bytes,
  Rect origem,
);

bool get podePartilharRelatorio =>
    !kIsWeb &&
    {
      TargetPlatform.android,
      TargetPlatform.iOS,
    }.contains(defaultTargetPlatform);

Future<ResultadoGuardarRelatorio> guardarRelatorioPdf(
  String nome,
  Uint8List bytes,
) async {
  final destino = await FilePicker.saveFile(
    fileName: nome,
    bytes: Uint8List.fromList(bytes),
    mimeType: 'application/pdf',
    dialogTitle: t("Guardar relatório do veículo"),
  );
  if (kIsWeb) {
    return ResultadoGuardarRelatorio.transferenciaIniciada;
  }
  return destino == null
      ? ResultadoGuardarRelatorio.cancelado
      : ResultadoGuardarRelatorio.guardado;
}

Future<bool> partilharRelatorioPdf(String nome, Uint8List bytes, Rect origem) =>
    Printing.sharePdf(
      bytes: Uint8List.fromList(bytes),
      filename: nome,
      bounds: origem,
      subject: t("Relatório do veículo - O Meu Pendura"),
    );
