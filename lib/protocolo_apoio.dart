import 'idiomas_app.dart';
import 'acesso_beta.dart';
import 'documentos_legais.dart';

class FalhaLimiteApoio implements Exception {
  const FalhaLimiteApoio(this.mensagem);
  final String mensagem;
}

/// Usa exclusivamente readTime, precondições e datas do Firestore.
List<Map<String, Object>> escritasApoioProtegido({
  required String base,
  required String id,
  required String utilizadorId,
  required Map<String, String> campos,
  required Map<String, dynamic> quota,
}) {
  final servidor = lerInstanteBeta(quota['readTime']);
  final anterior = quota['found'];
  var total = 1;
  String? inicio;
  String? atualizacao;
  if (anterior is Map<String, dynamic>) {
    final dados = anterior['fields'];
    if (dados is! Map<String, dynamic> ||
        dados['total'] is! Map ||
        dados['inicioPeriodo'] is! Map ||
        dados['ultimoEnvio'] is! Map) {
      throw FormatException(t("Limite de apoio inválido."));
    }
    final numero = int.tryParse(dados['total']['integerValue'].toString());
    final inicioAnterior = lerInstanteBeta(
      dados['inicioPeriodo']['timestampValue'],
    );
    final ultimo = lerInstanteBeta(dados['ultimoEnvio']['timestampValue']);
    if (numero == null ||
        numero < 1 ||
        numero > 5 ||
        ultimo.isBefore(inicioAnterior) ||
        ultimo.isAfter(servidor) ||
        inicioAnterior.isAfter(servidor)) {
      throw FormatException(t("Limite de apoio inválido."));
    }
    if (servidor.difference(ultimo) < const Duration(minutes: 1)) {
      throw FalhaLimiteApoio(
        t("Aguarda um minuto antes de enviar outra mensagem."),
      );
    }
    if (servidor.difference(inicioAnterior) < const Duration(hours: 1)) {
      if (numero >= 5) {
        throw FalhaLimiteApoio(
          t(
            "Atingiste o limite de cinco mensagens por hora. Tenta mais tarde.",
          ),
        );
      }
      total = numero + 1;
      inicio = inicioAnterior.toIso8601String();
    }
    atualizacao = anterior['updateTime'] as String?;
    lerInstanteBeta(atualizacao);
  }
  final camposMensagem = {
    ...campos.map((k, v) => MapEntry(k, {'stringValue': v})),
    'utilizadorId': {'stringValue': utilizadorId},
    'edicao': {'stringValue': edicaoBeta},
  };
  return [
    {
      'update': {'name': '$base/apoio_mensagens/$id', 'fields': camposMensagem},
      'currentDocument': {'exists': false},
      'updateTransforms': [
        {'fieldPath': 'criadoEm', 'setToServerValue': 'REQUEST_TIME'},
      ],
    },
    {
      'update': {
        'name': '$base/apoio_limites/$utilizadorId',
        'fields': {
          'total': {'integerValue': total.toString()},
          'ultimaMensagem': {'stringValue': id},
          'edicao': {'stringValue': edicaoBeta},
          if (inicio != null) 'inicioPeriodo': {'timestampValue': inicio},
        },
      },
      'currentDocument': atualizacao == null
          ? {'exists': false}
          : {'updateTime': atualizacao},
      'updateTransforms': [
        {'fieldPath': 'ultimoEnvio', 'setToServerValue': 'REQUEST_TIME'},
        if (inicio == null)
          {'fieldPath': 'inicioPeriodo', 'setToServerValue': 'REQUEST_TIME'},
      ],
    },
  ];
}

bool confirmarMensagemApoio({
  required Map<String, dynamic> resposta,
  required String utilizadorId,
  required Map<String, String> campos,
}) {
  final encontrada = resposta['found'];
  if (encontrada is! Map<String, dynamic>) return false;
  final dados = encontrada['fields'];
  if (dados is! Map<String, dynamic> ||
      dados['utilizadorId'] is! Map ||
      dados['utilizadorId']['stringValue'] != utilizadorId ||
      dados['edicao'] is! Map ||
      dados['edicao']['stringValue'] != edicaoBeta) {
    return false;
  }
  for (final entrada in campos.entries) {
    final valor = dados[entrada.key];
    if (valor is! Map || valor['stringValue'] != entrada.value) return false;
  }
  final criado = dados['criadoEm'];
  if (criado is! Map) return false;
  lerInstanteBeta(criado['timestampValue']);
  return true;
}
