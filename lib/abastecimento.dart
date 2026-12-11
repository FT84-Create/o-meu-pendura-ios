import 'idiomas_app.dart';
import 'regiao_app.dart';
import 'despesa.dart';
import 'utilizacao_veiculo.dart';

enum EnergiaAbastecimento {
  gasolina('Gasolina', 'L'),
  gasoleo('Gasóleo', 'L'),
  gpl('GPL', 'L'),
  eletricidade('Eletricidade', 'kWh'),
  outro('Outro combustível (litros)', 'L');

  const EnergiaAbastecimento(this._rotulo, this.unidade);
  final String _rotulo, unidade;
  String get rotulo => t(_rotulo);
}

const limiteAbastecimentosPorVeiculo = 2000;
const limiteQuantidadeEnergiaMilesimos = 999999999;

int? lerQuantidadeEnergia(String texto) {
  final s = texto.trim().replaceAll(' ', '');
  if (s.length > 16 || !RegExp(r'^\d+(?:[,.]\d{1,3})?$').hasMatch(s)) {
    return null;
  }
  final partes = s.split(RegExp('[,.]'));
  final inteiro = int.tryParse(partes.first);
  if (inteiro == null) {
    return null;
  }
  final fracao = partes.length == 1 ? 0 : int.parse(partes[1].padRight(3, '0'));
  final valor = inteiro * 1000 + fracao;
  return valor > 0 && valor <= limiteQuantidadeEnergiaMilesimos ? valor : null;
}

String formatarQuantidadeEnergia(int milesimos) =>
    numeroDecimalApp(milesimos / 1000, 3);

class Abastecimento {
  const Abastecimento({
    required this.id,
    required this.energia,
    required this.data,
    required this.quantidadeMilesimos,
    required this.valorCentimos,
    this.quilometros,
    this.horas,
    this.completo = false,
    this.nivelBateria,
    this.reiniciarConsumo = false,
    this.local = '',
    this.observacoes = '',
    this.descricaoLivre = '',
  });

  final String id, local, observacoes, descricaoLivre;
  final EnergiaAbastecimento energia;
  final DateTime data;
  final int quantidadeMilesimos, valorCentimos;
  final num? quilometros;
  final int? nivelBateria;
  final double? horas;
  final bool completo, reiniciarConsumo;

  num? leitura(UnidadeUtilizacao unidade) =>
      unidade == UnidadeUtilizacao.quilometros ? quilometros : horas;

  String get descricao =>
      '${energia == EnergiaAbastecimento.eletricidade ? t("Carregamento") : t("Abastecimento")} · '
      '${energia.rotulo} · ${formatarQuantidadeEnergia(quantidadeMilesimos)} ${energia.unidade}';

  String get referencia => !completo
      ? t("Registo parcial")
      : energia == EnergiaAbastecimento.eletricidade
      ? t("Carga de referência · {p0}%", [nivelBateria])
      : t("Depósito cheio");

  factory Abastecimento.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic> ||
        valor.keys.any(
          (k) => !{
            'id',
            'energia',
            'data',
            'quantidadeMilesimos',
            'valorCentimos',
            'quilometros',
            'horas',
            'completo',
            'nivelBateria',
            'reiniciarConsumo',
            'local',
            'observacoes',
            'descricaoLivre',
          }.contains(k),
        )) {
      throw FormatException(t("Abastecimento ou carregamento inválido."));
    }
    final id = valor['id'];
    final dataTexto = valor['data'];
    final data = dataTexto is String ? DateTime.tryParse(dataTexto) : null;
    final quantidade = valor['quantidadeMilesimos'];
    final custo = valor['valorCentimos'];
    final km = valor['quilometros'], horas = valor['horas'];
    final completo = valor['completo'] ?? false;
    final reiniciar = valor['reiniciarConsumo'] ?? false;
    final nivel = valor['nivelBateria'];
    final local = valor['local'] ?? '', notas = valor['observacoes'] ?? '';
    final descricao = valor['descricaoLivre'] ?? '';
    if (id is! String ||
        id.trim().isEmpty ||
        id.length > 100 ||
        data == null ||
        data.year < 1 ||
        data.year > 9999 ||
        data.toIso8601String() != dataTexto ||
        quantidade is! int ||
        quantidade <= 0 ||
        quantidade > limiteQuantidadeEnergiaMilesimos ||
        custo is! int ||
        custo < 0 ||
        custo > limiteValorDespesaCentimos ||
        (km != null &&
            !distanciaQuilometrosValida(
              km,
              maximo: limiteQuilometrosUtilizacao,
            )) ||
        (horas != null && !horasUtilizacaoValidas(horas)) ||
        (km != null && horas != null) ||
        completo is! bool ||
        reiniciar is! bool ||
        local is! String ||
        local.length > 120 ||
        notas is! String ||
        notas.length > 2000 ||
        descricao is! String ||
        descricao.length > 120) {
      throw FormatException(
        t("Dados do abastecimento ou carregamento inválidos."),
      );
    }
    final energia = EnergiaAbastecimento.values.firstWhere(
      (e) => e.name == valor['energia'],
      orElse: () => throw FormatException(t("Tipo de energia inválido.")),
    );
    if (energia == EnergiaAbastecimento.eletricidade && completo) {
      if (nivel is! int || nivel < 1 || nivel > 100) {
        throw FormatException(
          t("Indica o nível final da bateria, entre 1 e 100%."),
        );
      }
    } else if (nivel != null) {
      throw FormatException(
        t("O nível da bateria só pertence a uma carga de referência."),
      );
    }
    return Abastecimento(
      id: id,
      energia: energia,
      data: data,
      quantidadeMilesimos: quantidade,
      valorCentimos: custo,
      quilometros: km as num?,
      horas: (horas as num?)?.toDouble(),
      completo: completo,
      nivelBateria: nivel as int?,
      reiniciarConsumo: reiniciar,
      local: local.trim(),
      observacoes: notas,
      descricaoLivre: descricao.trim(),
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'energia': energia.name,
    'data': data.toIso8601String(),
    'quantidadeMilesimos': quantidadeMilesimos,
    'valorCentimos': valorCentimos,
    'quilometros': ?quilometros,
    'horas': ?horas,
    'completo': completo,
    'nivelBateria': ?nivelBateria,
    'reiniciarConsumo': reiniciarConsumo,
    if (local.isNotEmpty) 'local': local,
    if (observacoes.isNotEmpty) 'observacoes': observacoes,
    if (descricaoLivre.isNotEmpty) 'descricaoLivre': descricaoLivre,
  };
}

/// Sugere uma associação; valores iguais nunca são fundidos automaticamente.
bool correspondeADespesaEnergia(Despesa despesa, Abastecimento registo) =>
    despesa.categoria == CategoriaDespesa.combustivel &&
    despesa.valorCentimos == registo.valorCentimos &&
    despesa.data.year == registo.data.year &&
    despesa.data.month == registo.data.month &&
    despesa.data.day == registo.data.day;

/// Projeção: o custo é calculado a partir do registo, nunca duplicado nas despesas manuais.
List<Despesa> despesasDosAbastecimentos(Iterable<Abastecimento> registos) => [
  for (final r in registos)
    Despesa(
      id: r.id,
      descricao: r.descricaoLivre.isEmpty ? r.descricao : r.descricaoLivre,
      categoria: CategoriaDespesa.combustivel,
      data: DateTime(r.data.year, r.data.month, r.data.day),
      valorCentimos: r.valorCentimos,
      observacoes: r.observacoes,
    ),
];

int compararAbastecimentos(Abastecimento a, Abastecimento b) {
  final data = a.data.compareTo(b.data);
  return data != 0 ? data : a.id.compareTo(b.id);
}

class CicloConsumo {
  const CicloConsumo({
    required this.inicio,
    required this.fim,
    required this.unidade,
    required this.quantidadeMilesimos,
    required this.distancia,
    required this.custoCentimos,
  });
  final Abastecimento inicio, fim;
  final UnidadeUtilizacao unidade;
  final int quantidadeMilesimos, custoCentimos;
  final double distancia;
  double get consumo =>
      quantidadeMilesimos /
      1000 /
      distancia *
      (unidade == UnidadeUtilizacao.quilometros ? 100 : 1);
  String get unidadeConsumo =>
      '${fim.energia.unidade}/'
      '${unidade == UnidadeUtilizacao.quilometros ? '100 km' : 'h'}';
}

/// Fecha intervalos entre níveis equivalentes. A quantidade do primeiro
/// enchimento estabelece a referência e fica fora do numerador desse ciclo.
/// Registos parciais intermédios entram no ciclo seguinte. Uma falta, uma
/// leitura inferior ou um nível de bateria diferente interrompe a referência.
List<CicloConsumo> calcularCiclosConsumo(Iterable<Abastecimento> registos) {
  final todos = registos.map((r) => Abastecimento.fromJson(r.toJson())).toList()
    ..sort(compararAbastecimentos);
  final ciclos = <CicloConsumo>[];
  for (final energia in EnergiaAbastecimento.values) {
    final entradas = todos.where((r) => r.energia == energia);
    for (final unidade in UnidadeUtilizacao.values) {
      Abastecimento? inicio;
      num? ultimaLeitura;
      var quantidade = 0, custo = 0;
      num? leitura(Abastecimento r) => unidade == UnidadeUtilizacao.quilometros
          ? r.quilometros
          : r.horas == null
          ? null
          : (r.horas! * 10).round();
      for (final r in entradas) {
        final outraUnidade = unidade == UnidadeUtilizacao.quilometros
            ? r.horas != null
            : r.quilometros != null;
        if (outraUnidade) {
          inicio = null;
          ultimaLeitura = null;
          quantidade = custo = 0;
          continue;
        }
        final atual = leitura(r);
        if (r.reiniciarConsumo ||
            (atual != null && ultimaLeitura != null && atual < ultimaLeitura)) {
          inicio = null;
          quantidade = custo = 0;
        }
        if (atual != null) {
          ultimaLeitura = atual;
        }
        if (inicio == null) {
          if (r.completo && atual != null) {
            inicio = r;
          }
          continue;
        }
        quantidade += r.quantidadeMilesimos;
        custo += r.valorCentimos;
        if (!r.completo || atual == null) {
          continue;
        }
        final mesmaReferencia =
            energia != EnergiaAbastecimento.eletricidade ||
            inicio.nivelBateria == r.nivelBateria;
        final delta = atual - leitura(inicio)!;
        if (mesmaReferencia && delta > 0 && r.data.isAfter(inicio.data)) {
          ciclos.add(
            CicloConsumo(
              inicio: inicio,
              fim: r,
              unidade: unidade,
              quantidadeMilesimos: quantidade,
              custoCentimos: custo,
              distancia: unidade == UnidadeUtilizacao.quilometros
                  ? delta.toDouble()
                  : delta / 10,
            ),
          );
        }
        inicio = r;
        quantidade = custo = 0;
      }
    }
  }
  ciclos.sort((a, b) => compararAbastecimentos(a.fim, b.fim));
  return List.unmodifiable(ciclos);
}

double? consumoMedio(Iterable<CicloConsumo> ciclos) {
  final lista = ciclos.toList();
  if (lista.isEmpty) {
    return null;
  }
  if (lista.any(
    (c) =>
        c.fim.energia != lista.first.fim.energia ||
        c.unidade != lista.first.unidade,
  )) {
    throw ArgumentError(t("Não se misturam energias ou unidades de consumo."));
  }
  final quantidade = lista.fold(0, (s, c) => s + c.quantidadeMilesimos);
  final distancia = lista.fold(0.0, (s, c) => s + c.distancia);
  return quantidade /
      1000 /
      distancia *
      (lista.first.unidade == UnidadeUtilizacao.quilometros ? 100 : 1);
}

/// Atualização opcional e explícita da ficha, sem recuar uma leitura confirmada.
UtilizacaoVeiculo atualizarLeituraAbastecimento(
  UtilizacaoVeiculo anterior,
  Abastecimento registo,
  DateTime agora,
) {
  final r = Abastecimento.fromJson(registo.toJson());
  if (r.data.isAfter(agora)) {
    throw FormatException(t("A leitura atual não pode ter uma data futura."));
  }
  var resultado = anterior;
  var atualizou = false;
  for (final unidade in UnidadeUtilizacao.values) {
    final valor = r.leitura(unidade);
    if (valor == null) {
      continue;
    }
    final atual = unidade == UnidadeUtilizacao.quilometros
        ? anterior.quilometros
        : anterior.horas;
    final data = unidade == UnidadeUtilizacao.quilometros
        ? anterior.quilometrosEm
        : anterior.horasEm;
    if ((atual != null && valor < atual) ||
        (data != null && r.data.isBefore(data))) {
      throw FormatException(
        t(
          "Já existe uma leitura superior ou mais recente na ficha. Guarda este registo sem atualizar a ficha.",
        ),
      );
    }
    resultado = resultado.atualizar(
      unidade: unidade,
      valor: valor,
      agora: r.data,
    );
    atualizou = true;
  }
  if (!atualizou) {
    throw FormatException(t("Indica uma leitura para atualizar a ficha."));
  }
  return resultado;
}
