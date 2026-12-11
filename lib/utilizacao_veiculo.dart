import 'idiomas_app.dart';
import 'regiao_app.dart';

enum UnidadeUtilizacao {
  quilometros('Quilómetros', 'km'),
  horas('Horas de utilização', 'h');

  const UnidadeUtilizacao(this._rotulo, this._simbolo);
  final String _rotulo, _simbolo;
  String get rotulo =>
      this == UnidadeUtilizacao.quilometros && regiaoApp.britanico
      ? t("Milhas")
      : t(_rotulo);
  String get simbolo =>
      this == UnidadeUtilizacao.quilometros ? simboloDistanciaApp : _simbolo;
}

const limiteQuilometrosUtilizacao = 99999999;
const limiteHorasUtilizacao = 9999999.9;

bool horasUtilizacaoValidas(Object? valor) =>
    valor is num &&
    valor.isFinite &&
    valor >= 0 &&
    valor <= limiteHorasUtilizacao &&
    (valor * 10 - (valor * 10).round()).abs() < 0.000001;

int? lerKmUtilizacao(String texto) {
  final s = texto.trim();
  if (!RegExp(r'^(?:\d+|\d{1,3}(?:[. ]\d{3})+)$').hasMatch(s)) {
    return null;
  }
  final n = int.tryParse(s.replaceAll(RegExp(r'[. ]'), ''));
  return n != null && n <= limiteQuilometrosUtilizacao ? n : null;
}

double? lerHorasUtilizacao(String texto) {
  final s = texto.trim().replaceAll(' ', '');
  if (!RegExp(r'^\d+(?:[,.]\d)?$').hasMatch(s)) {
    return null;
  }
  final n = double.tryParse(s.replaceAll(',', '.'));
  return horasUtilizacaoValidas(n) ? n : null;
}

String formatarKmUtilizacao(num valor) => formatarDistanciaApp(valor);

String formatarHorasUtilizacao(double valor) => numeroDecimalApp(valor, 1);

/// Últimos valores confirmados pelo utilizador; não estima utilização.
class UtilizacaoVeiculo {
  const UtilizacaoVeiculo({
    this.quilometros,
    this.horas,
    this.quilometrosEm,
    this.horasEm,
  });
  final num? quilometros;
  final double? horas;
  final DateTime? quilometrosEm, horasEm;
  bool get temLeituras => quilometros != null || horas != null;

  factory UtilizacaoVeiculo.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic> ||
        valor.keys.any(
          (c) =>
              !{'quilometros', 'horas', 'quilometrosEm', 'horasEm'}.contains(c),
        )) {
      throw FormatException(t("Leituras do veículo inválidas."));
    }
    final km = valor['quilometros'];
    final horas = valor['horas'];
    if ((km != null &&
            !distanciaQuilometrosValida(
              km,
              maximo: limiteQuilometrosUtilizacao,
            )) ||
        (horas != null && !horasUtilizacaoValidas(horas))) {
      throw FormatException(t("Valores de utilização inválidos."));
    }
    DateTime? data(String chave, Object? leitura) {
      final s = valor[chave];
      if (s == null) {
        return null;
      }
      final d = s is String ? DateTime.tryParse(s) : null;
      if (leitura == null ||
          d == null ||
          d.year < 1 ||
          d.year > 9999 ||
          d.toIso8601String() != s) {
        throw FormatException(t("Data da leitura inválida."));
      }
      return d;
    }

    return UtilizacaoVeiculo(
      quilometros: km as num?,
      horas: (horas as num?)?.toDouble(),
      quilometrosEm: data('quilometrosEm', km),
      horasEm: data('horasEm', horas),
    );
  }

  UtilizacaoVeiculo atualizar({
    required UnidadeUtilizacao unidade,
    required num valor,
    required DateTime agora,
  }) => UtilizacaoVeiculo.fromJson({
    ...toJson(),
    unidade.name: valor,
    '${unidade.name}Em': agora.toIso8601String(),
  });

  Map<String, Object> toJson() => {
    'quilometros': ?quilometros,
    'horas': ?horas,
    'quilometrosEm': ?quilometrosEm?.toIso8601String(),
    'horasEm': ?horasEm?.toIso8601String(),
  };
}
