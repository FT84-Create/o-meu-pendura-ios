import 'idiomas_app.dart';
import 'tipo_veiculo.dart';

const diasDeAntecedenciaInspecao = 30;
const enderecoCentrosImt =
    'https://www.imt-ip.pt/veiculos/pesquisa-centros-inspecao/';

bool permitePesquisaCentros(TipoVeiculo? tipo) => switch (tipo) {
  TipoVeiculo.automovel ||
  TipoVeiculo.moto ||
  TipoVeiculo.atrelado ||
  TipoVeiculo.autocaravana ||
  TipoVeiculo.comercial => true,
  _ => false,
};

class AvisoInspecao {
  const AvisoInspecao._(this.dias);

  final int dias;

  static AvisoInspecao? paraData(DateTime? data, {DateTime? hoje}) {
    if (data == null) {
      return null;
    }

    final agora = hoje ?? DateTime.now();
    // Compara dias de calendário sem diferenças de hora ou horário de verão.
    final diaAtual = DateTime.utc(agora.year, agora.month, agora.day);
    final diaInspecao = DateTime.utc(data.year, data.month, data.day);
    final dias = diaInspecao.difference(diaAtual).inDays;

    if (dias > diasDeAntecedenciaInspecao) {
      return null;
    }

    return AvisoInspecao._(dias);
  }

  String get mensagem {
    if (dias < 0) {
      final atraso = -dias;
      return atraso == 1
          ? t("Data de inspeção ultrapassada há 1 dia")
          : t("Data de inspeção ultrapassada há {p0} dias", [atraso]);
    }
    if (dias == 0) {
      return t("Inspeção prevista para hoje");
    }
    if (dias == 1) {
      return t("Inspeção dentro de 1 dia");
    }
    return t("Inspeção dentro de {p0} dias", [dias]);
  }
}

Uri criarPesquisaCentros(String localidade) {
  final zona = localidade.trim().replaceAll(RegExp(r'\s+'), ' ');
  final pesquisa = zona.isEmpty
      ? 'centros de inspeção automóvel perto de mim'
      : 'centros de inspeção automóvel em $zona, Portugal';

  return Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': pesquisa,
  });
}
