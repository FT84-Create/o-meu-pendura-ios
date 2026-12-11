import 'idiomas_app.dart';
import 'despesa.dart';
import 'garagem_storage.dart';
import 'revisao.dart';
import 'abastecimento.dart';

DateTime _diaRelatorio(DateTime data) =>
    DateTime.utc(data.year, data.month, data.day);

class OpcoesRelatorioVeiculo {
  const OpcoesRelatorioVeiculo({
    this.desde,
    this.ate,
    this.incluirDespesas = true,
    this.incluirIdentificacao = false,
    this.incluirObservacoes = false,
    this.incluirFotografia = true,
  });

  final DateTime? desde, ate;
  final bool incluirDespesas,
      incluirIdentificacao,
      incluirObservacoes,
      incluirFotografia;

  void validar() {
    for (final data in [desde, ate].whereType<DateTime>()) {
      if (data.year < 1 || data.year > 9999) {
        throw FormatException(t("Período inválido."));
      }
    }
    if (desde != null &&
        ate != null &&
        _diaRelatorio(desde!).isAfter(_diaRelatorio(ate!))) {
      throw FormatException(
        t("A data inicial deve ser anterior ou igual à data final."),
      );
    }
  }

  bool incluiData(DateTime data) =>
      (desde == null || !_diaRelatorio(data).isBefore(_diaRelatorio(desde!))) &&
      (ate == null || !_diaRelatorio(data).isAfter(_diaRelatorio(ate!)));

  String get periodo => desde == null && ate == null
      ? t("Todo o histórico")
      : desde == null
      ? t("Até {p0}", [dataRelatorio(ate!)])
      : ate == null
      ? t("Desde {p0}", [dataRelatorio(desde!)])
      : '${dataRelatorio(desde!)} a ${dataRelatorio(ate!)}';
}

class DadosRelatorioVeiculo {
  DadosRelatorioVeiculo._({
    required this.veiculo,
    required this.opcoes,
    required this.geradoEm,
    required List<Revisao> intervencoes,
    required List<Despesa> despesasAdicionais,
    required List<Abastecimento> abastecimentos,
    required List<CicloConsumo> ciclosConsumo,
  }) : intervencoes = List.unmodifiable(intervencoes),
       despesasAdicionais = List.unmodifiable(despesasAdicionais),
       abastecimentos = List.unmodifiable(abastecimentos),
       ciclosConsumo = List.unmodifiable(ciclosConsumo);

  factory DadosRelatorioVeiculo.preparar(
    Veiculo veiculo,
    OpcoesRelatorioVeiculo opcoes,
    DateTime geradoEm,
  ) {
    opcoes.validar();
    final atual = Veiculo.fromJson(veiculo.toJson());
    final intervencoes =
        atual.revisoes.where((r) => opcoes.incluiData(r.data)).toList()
          ..sort((a, b) {
            final data = b.data.compareTo(a.data);
            return data != 0 ? data : a.id.compareTo(b.id);
          });
    final adicionais = opcoes.incluirDespesas
        ? atual.despesas.where((d) => opcoes.incluiData(d.data)).toList()
        : <Despesa>[];
    adicionais.sort((a, b) {
      final data = b.data.compareTo(a.data);
      return data != 0 ? data : a.id.compareTo(b.id);
    });
    return DadosRelatorioVeiculo._(
      veiculo: atual,
      opcoes: opcoes,
      geradoEm: geradoEm,
      intervencoes: intervencoes,
      despesasAdicionais: adicionais,
      abastecimentos:
          atual.abastecimentos.where((r) => opcoes.incluiData(r.data)).toList()
            ..sort((a, b) => compararAbastecimentos(b, a)),
      ciclosConsumo: calcularCiclosConsumo(atual.abastecimentos)
          .where((c) => opcoes.incluiData(c.fim.data))
          .toList(),
    );
  }

  final Veiculo veiculo;
  final OpcoesRelatorioVeiculo opcoes;
  final DateTime geradoEm;
  final List<Revisao> intervencoes;
  final List<Despesa> despesasAdicionais;
  final List<Abastecimento> abastecimentos;
  final List<CicloConsumo> ciclosConsumo;

  int get intervencoesSemValor =>
      intervencoes.where((r) => r.valorCentimos == null).length;
  int get custoIntervencoes => opcoes.incluirDespesas
      ? intervencoes.fold(0, (total, r) => total + (r.valorCentimos ?? 0))
      : 0;
  int get custoAdicional =>
      despesasAdicionais.fold(0, (total, d) => total + d.valorCentimos);
  int get custoAbastecimentos => opcoes.incluirDespesas
      ? abastecimentos.fold(0, (total, r) => total + r.valorCentimos)
      : 0;
  int get totalCentimos =>
      custoIntervencoes + custoAdicional + custoAbastecimentos;
  Map<CategoriaDespesa, int> get porCategoria {
    final resultado = {
      for (final categoria in CategoriaDespesa.values) categoria: 0,
    };
    if (opcoes.incluirDespesas) {
      for (final despesa in [
        ...despesasAdicionais,
        ...despesasDoHistorico(intervencoes),
        ...despesasDosAbastecimentos(abastecimentos),
      ]) {
        resultado[despesa.categoria] =
            resultado[despesa.categoria]! + despesa.valorCentimos;
      }
    }
    return Map.unmodifiable(resultado);
  }

  String get nomeFicheiro {
    final base = veiculo.matricula.isEmpty ? veiculo.nome : veiculo.matricula;
    var identificador = base
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    if (identificador.isEmpty) {
      identificador = 'veiculo';
    }
    if (identificador.length > 60) {
      identificador = identificador.substring(0, 60);
    }
    String dois(int n) => n.toString().padLeft(2, '0');
    return 'relatorio_${identificador}_${dataIsoRevisao(geradoEm)}_'
        '${dois(geradoEm.hour)}${dois(geradoEm.minute)}${dois(geradoEm.second)}.pdf';
  }
}

String dataRelatorio(DateTime data) =>
    '${data.day.toString().padLeft(2, '0')}/'
    '${data.month.toString().padLeft(2, '0')}/${data.year.toString().padLeft(4, '0')}';
