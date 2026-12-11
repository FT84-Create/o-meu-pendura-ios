import 'idiomas_app.dart';
import 'regiao_app.dart';
import 'revisao.dart' show dataIsoRevisao;
import 'utilizacao_veiculo.dart';

class ManutencaoPlaneada {
  const ManutencaoPlaneada({
    required this.id,
    required this.titulo,
    this.data,
    this.quilometros,
    this.horas,
    this.avisarKm = 500,
    this.avisarHoras = 10,
    this.observacoes = '',
  });

  final String id, titulo, observacoes;
  final DateTime? data;
  final num? quilometros;
  final double? horas;
  final num avisarKm;
  final double avisarHoras;
  UnidadeUtilizacao? get unidade => quilometros != null
      ? UnidadeUtilizacao.quilometros
      : horas != null
      ? UnidadeUtilizacao.horas
      : null;

  factory ManutencaoPlaneada.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic> ||
        valor.keys.any(
          (c) => !{
            'id',
            'titulo',
            'data',
            'observacoes',
            'quilometros',
            'horas',
            'avisarKm',
            'avisarHoras',
          }.contains(c),
        )) {
      throw FormatException(t("Manutenção planeada inválida."));
    }
    final id = valor['id'];
    final titulo = valor['titulo'];
    final textoData = valor['data'];
    final observacoes = valor['observacoes'] ?? '';
    final data = textoData is String ? DateTime.tryParse(textoData) : null;
    final km = valor['quilometros'];
    final horas = valor['horas'];
    final avisarKm = valor['avisarKm'] ?? 500;
    final avisarHoras = valor['avisarHoras'] ?? 10;
    if (id is! String ||
        id.isEmpty ||
        id.length > 100 ||
        titulo is! String ||
        titulo.trim().isEmpty ||
        titulo.length > 120 ||
        (textoData != null &&
            (data == null ||
                data.year < 1 ||
                data.year > 9999 ||
                dataIsoRevisao(data) != textoData)) ||
        (data == null && km == null && horas == null) ||
        (km != null && horas != null) ||
        (km != null &&
            (!distanciaQuilometrosValida(
                  km,
                  maximo: limiteQuilometrosUtilizacao,
                ) ||
                km == 0)) ||
        (horas != null && (!horasUtilizacaoValidas(horas) || horas == 0)) ||
        !distanciaQuilometrosValida(
          avisarKm,
          maximo: limiteQuilometrosUtilizacao,
        ) ||
        !horasUtilizacaoValidas(avisarHoras) ||
        observacoes is! String ||
        observacoes.length > 2000) {
      throw FormatException(t("Dados da manutenção planeada inválidos."));
    }
    return ManutencaoPlaneada(
      id: id,
      titulo: titulo.trim(),
      data: data,
      quilometros: km as num?,
      horas: (horas as num?)?.toDouble(),
      avisarKm: avisarKm as num,
      avisarHoras: (avisarHoras as num).toDouble(),
      observacoes: observacoes,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'titulo': titulo,
    if (data != null) 'data': dataIsoRevisao(data!),
    if (quilometros != null) ...{
      'quilometros': quilometros!,
      'avisarKm': avisarKm,
    },
    if (horas != null) ...{'horas': horas!, 'avisarHoras': avisarHoras},
    if (observacoes.isNotEmpty) 'observacoes': observacoes,
  };
}

enum EstadoManutencao { planeada, leituraEmFalta, proxima, vencida }

class AvaliacaoManutencao {
  const AvaliacaoManutencao({
    required this.estado,
    this.diasRestantes,
    this.kmRestantes,
    this.horasRestantes,
    this.leituraEmFalta = false,
  });
  final EstadoManutencao estado;
  final int? diasRestantes;
  final num? kmRestantes;
  final double? horasRestantes;
  final bool leituraEmFalta;
  bool get requerAtencao => estado.index >= EstadoManutencao.proxima.index;
  String get rotulo => switch (estado) {
    EstadoManutencao.planeada => t("Planeada"),
    EstadoManutencao.leituraEmFalta => t("Leitura em falta"),
    EstadoManutencao.proxima => t("A aproximar-se"),
    EstadoManutencao.vencida => t("Prazo atingido"),
  };
}

/// Data e utilização são independentes: basta um dos limites ser atingido.
AvaliacaoManutencao avaliarManutencao(
  ManutencaoPlaneada plano,
  UtilizacaoVeiculo utilizacao,
  DateTime hoje, {
  int diasAntecedencia = 7,
}) {
  var estado = EstadoManutencao.planeada;
  void verificar(num restante, num antecedencia) {
    final candidato = restante <= 0
        ? EstadoManutencao.vencida
        : restante <= antecedencia
        ? EstadoManutencao.proxima
        : EstadoManutencao.planeada;
    if (candidato.index > estado.index) {
      estado = candidato;
    }
  }

  int? dias;
  num? km;
  double? horas;
  if (plano.data case final data?) {
    dias = DateTime.utc(
      data.year,
      data.month,
      data.day,
    ).difference(DateTime.utc(hoje.year, hoje.month, hoje.day)).inDays;
    verificar(dias, diasAntecedencia);
  }
  if (plano.quilometros case final limite?) {
    if (utilizacao.quilometros case final leitura?) {
      km = normalizarQuilometros(limite - leitura);
      verificar(km, plano.avisarKm);
    }
  }
  if (plano.horas case final limite?) {
    if (utilizacao.horas case final leitura?) {
      horas = ((limite - leitura) * 10).round() / 10;
      verificar(horas, plano.avisarHoras);
    }
  }
  final emFalta =
      (plano.quilometros != null && km == null) ||
      (plano.horas != null && horas == null);
  if (emFalta && estado == EstadoManutencao.planeada) {
    estado = EstadoManutencao.leituraEmFalta;
  }
  return AvaliacaoManutencao(
    estado: estado,
    diasRestantes: dias,
    kmRestantes: km,
    horasRestantes: horas,
    leituraEmFalta: emFalta,
  );
}
