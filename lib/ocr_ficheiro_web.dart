import 'dart:convert';
import 'dart:typed_data';

Future<String> comImagemOcr(
  Uint8List bytes,
  Future<String> Function(String caminho) ler,
) {
  // A imagem é fornecida ao motor no próprio navegador.
  return ler('data:image/png;base64,${base64Encode(bytes)}');
}
