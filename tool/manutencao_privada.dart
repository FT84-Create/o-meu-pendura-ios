import 'package:o_meu_pendura/documentos_legais.dart';

/// Aceita só a edição atual e registos antigos identificados da BETA 0.2.1.
/// Não seleciona contas Auth, dados de viaturas, nem documentos de produção.
bool registoBetaParaLimpeza(Map<String, dynamic> doc, DateTime lidoEm) {
  final campos = doc['fields'];
  if (campos is! Map<String, dynamic>) return false;
  String? texto(String campo) {
    final valor = campos[campo];
    return valor is Map ? valor['stringValue'] as String? : null;
  }

  final edicao = texto('edicao');
  if (edicao != edicaoBeta && !(edicao == null && texto('versao') == '0.2.1')) {
    return false;
  }
  for (final chave in ['criadoEm', 'criadaEm', 'ultimoEnvio']) {
    final valor = campos[chave];
    if (valor is Map && valor['timestampValue'] is String) {
      final data = DateTime.tryParse(valor['timestampValue'] as String);
      return data != null && data.isUtc && !data.isAfter(lidoEm);
    }
  }
  return false;
}

DateTime limiteConservacaoBeta(DateTime fimExclusivo) =>
    fimExclusivo.add(const Duration(days: diasConservacaoBeta));
