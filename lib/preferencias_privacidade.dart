import 'documentos_legais.dart';

class PreferenciasPrivacidade {
  const PreferenciasPrivacidade({
    this.documentos = '',
    this.contagem = false,
    this.aceiteEm,
  });
  final String documentos;
  final bool contagem;
  final DateTime? aceiteEm;
  bool get termosAceites =>
      documentos == versaoDocumentosLegais && aceiteEm != null;
  bool get permiteContagem => termosAceites && contagem;

  Map<String, Object?> toJson() => {
    'documentos': documentos,
    'contagem': contagem,
    'aceiteEm': aceiteEm?.toUtc().toIso8601String(),
  };
}
