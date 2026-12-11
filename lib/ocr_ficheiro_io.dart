import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

Future<String> comImagemOcr(
  Uint8List bytes,
  Future<String> Function(String caminho) ler,
) async {
  final pasta = await (await getTemporaryDirectory()).createTemp(
    'pendura_ocr_',
  );
  try {
    final ficheiro = File('${pasta.path}/pagina.png');
    await ficheiro.writeAsBytes(bytes, flush: true);
    return await ler(ficheiro.path);
  } finally {
    try {
      await pasta.delete(recursive: true);
    } catch (_) {
      // O sistema pode limpar ficheiros temporários ainda ocupados pelo motor.
    }
  }
}
