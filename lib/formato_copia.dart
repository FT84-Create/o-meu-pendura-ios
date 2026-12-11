import 'idiomas_app.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

const limiteCopiaSeguranca = 50 * 1024 * 1024;
const limiteDadosCopia = 32 * 1024 * 1024;
const _formato = 'o_meu_pendura.copia_seguranca';

class FalhaCopiaSeguranca implements Exception {
  const FalhaCopiaSeguranca(this.mensagem);
  final String mensagem;

  @override
  String toString() => mensagem;
}

/// A soma verifica alterações acidentais; o ficheiro não é encriptado.
Uint8List codificarConteudoCopia(Map<String, Object> dados) {
  final conteudo = jsonEncode(dados);
  final bytesConteudo = utf8.encode(conteudo);
  if (bytesConteudo.length > limiteCopiaSeguranca) {
    throw FalhaCopiaSeguranca(t("A cópia ultrapassa o limite de 50 MB."));
  }
  final bytes = utf8.encode(
    jsonEncode({
      'formato': _formato,
      'versao': 1,
      'conteudo': conteudo,
      'sha256': sha256.convert(bytesConteudo).toString(),
    }),
  );
  if (bytes.length > limiteCopiaSeguranca) {
    throw FalhaCopiaSeguranca(t("A cópia ultrapassa o limite de 50 MB."));
  }
  return Uint8List.fromList(bytes);
}

Map<String, dynamic> descodificarConteudoCopia(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > limiteCopiaSeguranca) {
    throw FalhaCopiaSeguranca(t("Escolhe uma cópia com até 50 MB."));
  }
  try {
    final envelope = jsonDecode(utf8.decode(bytes));
    if (envelope is! Map<String, dynamic> || envelope['formato'] != _formato) {
      throw FalhaCopiaSeguranca(
        t("Este ficheiro não é uma cópia de segurança do O Meu Pendura."),
      );
    }
    if (envelope['versao'] is! int || envelope['versao'] != 1) {
      throw FalhaCopiaSeguranca(
        t(
          "Esta versão da cópia não é suportada. Verifica se a app está atualizada.",
        ),
      );
    }
    final conteudo = envelope['conteudo'];
    final soma = envelope['sha256'];
    if (conteudo is! String ||
        soma is! String ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(soma) ||
        sha256.convert(utf8.encode(conteudo)).toString() != soma) {
      throw FalhaCopiaSeguranca(
        t("A cópia está incompleta ou foi alterada. Escolhe outro ficheiro."),
      );
    }
    final dados = jsonDecode(conteudo);
    if (dados is! Map<String, dynamic>) {
      throw FormatException(t("Conteúdo inválido."));
    }
    return dados;
  } on FalhaCopiaSeguranca {
    rethrow;
  } catch (_) {
    throw FalhaCopiaSeguranca(
      t("Não foi possível ler a cópia. Escolhe um ficheiro válido."),
    );
  }
}
