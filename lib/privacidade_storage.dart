import 'idiomas_app.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'documentos_legais.dart';
import 'preferencias_privacidade.dart';

export 'preferencias_privacidade.dart';

class PrivacidadeStorage {
  static const chave = 'o_meu_pendura.privacidade.v1';
  final _preferencias = SharedPreferencesAsync();

  Future<PreferenciasPrivacidade> carregar() async {
    final texto = await _preferencias.getString(chave);
    if (texto == null) return const PreferenciasPrivacidade();
    final dados = jsonDecode(texto);
    if (dados is! Map<String, dynamic> ||
        dados['documentos'] is! String ||
        dados['contagem'] is! bool) {
      throw FormatException(t("Preferências de privacidade inválidas."));
    }
    final instante = dados['aceiteEm'];
    final aceite = instante is String ? DateTime.tryParse(instante) : null;
    return PreferenciasPrivacidade(
      documentos: dados['documentos'] as String,
      contagem: dados['contagem'] as bool,
      aceiteEm: aceite?.isUtc == true ? aceite : null,
    );
  }

  Future<void> aceitar({required bool contagem, DateTime? agora}) => guardar(
    PreferenciasPrivacidade(
      documentos: versaoDocumentosLegais,
      contagem: contagem,
      aceiteEm: (agora ?? DateTime.now()).toUtc(),
    ),
  );

  Future<void> guardar(PreferenciasPrivacidade preferencias) =>
      _preferencias.setString(chave, jsonEncode(preferencias.toJson()));

  Future<void> alterarContagem(bool permitir) async {
    final anteriores = await carregar();
    if (!anteriores.termosAceites && permitir) {
      throw StateError(t("Lê primeiro os termos desta edição."));
    }
    await guardar(
      PreferenciasPrivacidade(
        documentos: anteriores.documentos,
        contagem: permitir,
        aceiteEm: anteriores.aceiteEm,
      ),
    );
  }

  Future<bool> permiteContagem() async {
    try {
      return (await carregar()).permiteContagem;
    } catch (_) {
      return false;
    }
  }
}
