import 'idiomas_app.dart';

import 'dart:convert';

/// Mantém a garagem anterior como convidado e separa as contas pelo UID.
/// O namespace organiza os dados locais; não os cifra nem os envia para a nuvem.
String chaveLocalDoPerfil(String base, String? utilizadorId) {
  if (utilizadorId == null) return base;
  if (utilizadorId.isEmpty || utilizadorId.length > 128) {
    throw ArgumentError.value(utilizadorId, 'utilizadorId', t("UID inválido."));
  }
  final id = base64Url.encode(utf8.encode(utilizadorId)).replaceAll('=', '');
  return '$base.conta.$id';
}
