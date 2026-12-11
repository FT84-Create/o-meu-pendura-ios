import 'despesa.dart';
import 'garagem_storage.dart';
import 'manutencao_planeada.dart';
import 'abastecimento.dart';

enum TipoPrazoFicha { seguro, inspecao }

class PrazoFichaVeiculo {
  const PrazoFichaVeiculo({
    required this.tipo,
    required this.data,
    required this.dias,
  });
  final TipoPrazoFicha tipo;
  final DateTime? data;
  final int? dias;
}

class ManutencaoFichaVeiculo {
  const ManutencaoFichaVeiculo({required this.plano, required this.avaliacao});
  final ManutencaoPlaneada plano;
  final AvaliacaoManutencao avaliacao;
}

class ResumoFichaVeiculo {
  ResumoFichaVeiculo._({
    required this.ano,
    required this.despesas,
    required this.intervencoesSemValor,
    required List<PrazoFichaVeiculo> prazos,
    required List<ManutencaoFichaVeiculo> manutencoes,
  }) : prazos = List.unmodifiable(prazos),
       manutencoes = List.unmodifiable(manutencoes);

  final int ano;
  final ResumoDespesas despesas;
  final int intervencoesSemValor;
  final List<PrazoFichaVeiculo> prazos;
  final List<ManutencaoFichaVeiculo> manutencoes;

  factory ResumoFichaVeiculo.calcular(
    Veiculo veiculo,
    DateTime hoje, {
    int diasAvisoManutencao = 7,
  }) {
    PrazoFichaVeiculo prazo(TipoPrazoFicha tipo, DateTime? data) =>
        PrazoFichaVeiculo(
          tipo: tipo,
          data: data,
          dias: data == null
              ? null
              : DateTime.utc(data.year, data.month, data.day)
                    .difference(DateTime.utc(hoje.year, hoje.month, hoje.day))
                    .inDays,
        );
    final prazos =
        [
          prazo(TipoPrazoFicha.seguro, veiculo.seguroAte),
          prazo(TipoPrazoFicha.inspecao, veiculo.proximaInspecao),
        ]..sort((a, b) {
          if (a.dias == null) {
            return b.dias == null ? a.tipo.index.compareTo(b.tipo.index) : 1;
          }
          if (b.dias == null) {
            return -1;
          }
          final dias = a.dias!.compareTo(b.dias!);
          return dias != 0 ? dias : a.tipo.index.compareTo(b.tipo.index);
        });
    final manutencoes =
        [
          for (final plano in veiculo.manutencoes)
            ManutencaoFichaVeiculo(
              plano: plano,
              avaliacao: avaliarManutencao(
                plano,
                veiculo.utilizacao,
                hoje,
                diasAntecedencia: diasAvisoManutencao,
              ),
            ),
        ]..sort((a, b) {
          final estado = b.avaliacao.estado.index.compareTo(
            a.avaliacao.estado.index,
          );
          if (estado != 0) {
            return estado;
          }
          final dataA = a.plano.data, dataB = b.plano.data;
          if (dataA != null && dataB != null) {
            final data = dataA.compareTo(dataB);
            if (data != 0) {
              return data;
            }
          } else if (dataA != null) {
            return -1;
          } else if (dataB != null) {
            return 1;
          }
          final titulo = a.plano.titulo.compareTo(b.plano.titulo);
          return titulo != 0 ? titulo : a.plano.id.compareTo(b.plano.id);
        });
    return ResumoFichaVeiculo._(
      ano: hoje.year,
      despesas: resumirDespesas([
        ...veiculo.despesas,
        ...despesasDoHistorico(veiculo.revisoes),
        ...despesasDosAbastecimentos(veiculo.abastecimentos),
      ], ano: hoje.year),
      intervencoesSemValor: veiculo.revisoes
          .where((r) => r.data.year == hoje.year && r.valorCentimos == null)
          .length,
      prazos: prazos,
      manutencoes: manutencoes,
    );
  }
}
