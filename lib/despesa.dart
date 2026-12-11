import 'idiomas_app.dart';
import 'revisao.dart' show Revisao, dataIsoRevisao;

enum CategoriaDespesa {
  manutencao('Manutenção'),
  seguro('Seguro'),
  combustivel('Combustível / carregamento'),
  inspecao('Inspeção'),
  outro('Outras despesas');

  const CategoriaDespesa(this._rotulo);
  final String _rotulo;
  String get rotulo => t(_rotulo);
}

const limiteDespesasPorVeiculo = 2000;
const limiteValorDespesaCentimos = 99999999999;

class Despesa {
  const Despesa({
    required this.id,
    required this.descricao,
    required this.categoria,
    required this.data,
    required this.valorCentimos,
    this.observacoes = '',
  });
  final String id, descricao, observacoes;
  final CategoriaDespesa categoria;
  final DateTime data;
  final int valorCentimos;

  factory Despesa.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic> ||
        valor.keys.any(
          (c) => !{
            'id',
            'descricao',
            'categoria',
            'data',
            'valorCentimos',
            'observacoes',
          }.contains(c),
        )) {
      throw FormatException(t("Despesa inválida."));
    }
    final id = valor['id'];
    final descricao = valor['descricao'];
    final textoData = valor['data'];
    final data = textoData is String ? DateTime.tryParse(textoData) : null;
    final centimos = valor['valorCentimos'];
    final observacoes = valor['observacoes'] ?? '';
    if (id is! String ||
        id.trim().isEmpty ||
        id.length > 100 ||
        descricao is! String ||
        descricao.trim().isEmpty ||
        descricao.length > 120 ||
        data == null ||
        data.year < 1 ||
        data.year > 9999 ||
        dataIsoRevisao(data) != textoData ||
        centimos is! int ||
        centimos < 0 ||
        centimos > limiteValorDespesaCentimos ||
        observacoes is! String ||
        observacoes.length > 2000) {
      throw FormatException(t("Dados da despesa inválidos."));
    }
    final categoria = CategoriaDespesa.values.firstWhere(
      (c) => c.name == valor['categoria'],
      orElse: () => throw FormatException(t("Categoria de despesa inválida.")),
    );
    return Despesa(
      id: id,
      descricao: descricao.trim(),
      categoria: categoria,
      data: data,
      valorCentimos: centimos,
      observacoes: observacoes,
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'descricao': descricao,
    'categoria': categoria.name,
    'data': dataIsoRevisao(data),
    'valorCentimos': valorCentimos,
    if (observacoes.isNotEmpty) 'observacoes': observacoes,
  };
}

/// Projeção do histórico: é recalculada, nunca copiada para despesas manuais.
/// Valores em falta são excluídos; um serviço explicitamente gratuito vale zero.
List<Despesa> despesasDoHistorico(Iterable<Revisao> revisoes) => [
  for (final r in revisoes)
    if (r.valorCentimos case final centimos?)
      Despesa(
        id: r.id,
        descricao: r.titulo,
        categoria: CategoriaDespesa.manutencao,
        data: r.data,
        valorCentimos: centimos,
        observacoes: r.observacoes,
      ),
];

bool noPeriodoDespesa(DateTime data, int ano, int? mes) =>
    data.year == ano && (mes == null || data.month == mes);

class ResumoDespesas {
  ResumoDespesas({
    required this.totalCentimos,
    required this.numeroRegistos,
    required Map<CategoriaDespesa, int> porCategoria,
    required List<int> porMes,
  }) : porCategoria = Map.unmodifiable(porCategoria),
       porMes = List.unmodifiable(porMes);
  final int totalCentimos, numeroRegistos;
  final Map<CategoriaDespesa, int> porCategoria;

  /// Janeiro a dezembro, incluindo meses sem despesas.
  final List<int> porMes;
}

ResumoDespesas resumirDespesas(
  Iterable<Despesa> despesas, {
  required int ano,
  int? mes,
}) {
  if (ano < 1 || ano > 9999 || (mes != null && (mes < 1 || mes > 12))) {
    throw ArgumentError(t("Período de despesas inválido."));
  }
  var total = 0, numero = 0;
  final categorias = {for (final c in CategoriaDespesa.values) c: 0};
  final meses = List<int>.filled(12, 0);
  for (final d in despesas) {
    if (!noPeriodoDespesa(d.data, ano, mes)) {
      continue;
    }
    total += d.valorCentimos;
    numero++;
    categorias[d.categoria] = categorias[d.categoria]! + d.valorCentimos;
    meses[d.data.month - 1] += d.valorCentimos;
  }
  return ResumoDespesas(
    totalCentimos: total,
    numeroRegistos: numero,
    porCategoria: categorias,
    porMes: meses,
  );
}
