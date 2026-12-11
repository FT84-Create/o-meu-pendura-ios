import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'abastecimento.dart';
import 'campo_data.dart';
import 'despesa.dart';
import 'garagem_storage.dart';
import 'revisao.dart';
import 'tipo_veiculo.dart';
import 'utilizacao_veiculo.dart';

typedef GuardarAbastecimentos = Future<Veiculo> Function(
  List<Abastecimento> registos,
  Abastecimento? atualizarLeitura,
);

typedef ConverterDespesaEnergia = Future<Veiculo> Function(
  Despesa origem,
  Abastecimento destino,
  bool atualizarLeitura,
);

Future<Veiculo?> mostrarFormularioAbastecimento({
  required BuildContext context,
  required Veiculo veiculo,
  required Future<Veiculo> Function(Abastecimento, bool) onGuardar,
  Abastecimento? inicial,
  Despesa? despesaInicial,
  DateTime Function()? agora,
}) => showDialog<Veiculo>(
  context: context,
  barrierDismissible: false,
  builder: (_) => _FormularioAbastecimento(
    veiculo: veiculo,
    inicial: inicial,
    despesaInicial: despesaInicial,
    onGuardar: onGuardar,
    agora: agora,
  ),
);

Future<Abastecimento?> escolherAssociacaoEnergia({
  required BuildContext context,
  required Veiculo veiculo,
  required Despesa despesa,
}) {
  final candidatos =
      veiculo.abastecimentos
          .where((a) => correspondeADespesaEnergia(despesa, a))
          .toList()
        ..sort(compararAbastecimentos);
  return showDialog<Abastecimento>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(t("É o mesmo gasto?")),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
          child: Text(
            t(
              "“{p0}” · {p1}. Escolhe o abastecimento que corresponde a esta despesa antiga. A despesa será retirada e o abastecimento mantém-se. O total deixa de contar este gasto duas vezes.",
              [despesa.descricao, formatarValorRevisao(despesa.valorCentimos)],
            ),
          ),
        ),
        for (final r in candidatos)
          SimpleDialogOption(
            key: ValueKey('associarEnergia-${r.id}'),
            onPressed: () => Navigator.pop(context, r),
            child: Text(
              '${r.descricao}\n${formatarData(r.data)} · '
              '${r.data.hour.toString().padLeft(2, '0')}:${r.data.minute.toString().padLeft(2, '0')} · '
              '${formatarValorRevisao(r.valorCentimos)}',
            ),
          ),
        if (candidatos.isEmpty)
          Padding(
            padding: EdgeInsets.all(24),
            child: Text(t("Não há abastecimentos com o mesmo dia e valor.")),
          ),
        SimpleDialogOption(
          onPressed: () => Navigator.pop(context),
          child: Text(t("Cancelar")),
        ),
      ],
    ),
  );
}

class AbastecimentosPage extends StatefulWidget {
  const AbastecimentosPage({
    super.key,
    required this.veiculo,
    required this.onGuardar,
    this.agora,
    this.onConverterDespesa,
  });
  final Veiculo veiculo;
  final GuardarAbastecimentos onGuardar;
  final DateTime Function()? agora;
  final ConverterDespesaEnergia? onConverterDespesa;
  @override
  State<AbastecimentosPage> createState() => _AbastecimentosPageState();
}

class _AbastecimentosPageState extends State<AbastecimentosPage> {
  late Veiculo _veiculo;
  int _ano = 0, _energia = -1;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _veiculo = widget.veiculo;
  }

  Future<void> _editar([Abastecimento? inicial]) async {
    if (_ocupado) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final atualizado = await mostrarFormularioAbastecimento(
        context: context,
        veiculo: _veiculo,
        inicial: inicial,
        agora: widget.agora,
        onGuardar: (novo, atualizar) => widget.onGuardar([
          ..._veiculo.abastecimentos.where((a) => a.id != novo.id),
          novo,
        ], atualizar ? novo : null),
      );
      if (atualizado != null && mounted) {
        setState(() {
          _veiculo = atualizado;
          _ano = 0;
          _energia = -1;
        });
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _completarDespesa(Despesa d, {bool associar = false}) async {
    final guardar = widget.onConverterDespesa;
    if (_ocupado || guardar == null) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      Veiculo? atualizado;
      if (associar) {
        final destino = await escolherAssociacaoEnergia(
          context: context,
          veiculo: _veiculo,
          despesa: d,
        );
        if (destino != null) {
          atualizado = await guardar(d, destino, false);
        }
      } else {
        atualizado = await mostrarFormularioAbastecimento(
          context: context,
          veiculo: _veiculo,
          despesaInicial: d,
          agora: widget.agora,
          onGuardar: (novo, atualizar) => guardar(d, novo, atualizar),
        );
      }
      final confirmado = atualizado;
      if (confirmado != null && mounted) {
        setState(() => _veiculo = confirmado);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível associar. Os registos foram mantidos."),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Widget _despesaPendente(Despesa d) => Card(
    key: ValueKey('energiaPendente-${d.id}'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(d.descricao, style: Theme.of(context).textTheme.titleMedium),
          Text(
            '${formatarData(d.data)} · ${formatarValorRevisao(d.valorCentimos)}',
          ),
          Text(
            t(
              "Despesa antiga. Já entra no total; faltam os dados para calcular consumo.",
            ),
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(
                key: ValueKey('completarEnergia-${d.id}'),
                onPressed:
                    _ocupado ||
                        widget.onConverterDespesa == null ||
                        _veiculo.abastecimentos.length >=
                            limiteAbastecimentosPorVeiculo
                    ? null
                    : () => _completarDespesa(d),
                child: Text(t("Completar registo")),
              ),
              if (_veiculo.abastecimentos.any(
                (a) => correspondeADespesaEnergia(d, a),
              ))
                TextButton(
                  key: ValueKey('ligarEnergia-${d.id}'),
                  onPressed: _ocupado || widget.onConverterDespesa == null
                      ? null
                      : () => _completarDespesa(d, associar: true),
                  child: Text(t("Já registado aqui")),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  Future<void> _eliminar(Abastecimento registo) async {
    if (_ocupado) {
      return;
    }
    final sim = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t("Eliminar registo?")),
        content: Text(t("O custo e os consumos serão recalculados.")),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t("Cancelar")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t("Eliminar")),
          ),
        ],
      ),
    );
    if (sim != true || !mounted) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final atualizado = await widget.onGuardar([
        ..._veiculo.abastecimentos.where((r) => r.id != registo.id),
      ], null);
      if (mounted) {
        setState(() => _veiculo = atualizado);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível eliminar. O registo foi mantido."),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Widget _cartao(Abastecimento r, List<CicloConsumo> ciclos) => Card(
    key: ValueKey('abastecimento-${r.id}'),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.descricao, style: Theme.of(context).textTheme.titleMedium),
          if (r.descricaoLivre.isNotEmpty) Text(r.descricaoLivre),
          const SizedBox(height: 6),
          Text(
            formatarValorRevisao(r.valorCentimos),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          Text(
            '${formatarData(r.data)} · ${r.data.hour.toString().padLeft(2, '0')}:${r.data.minute.toString().padLeft(2, '0')}',
          ),
          Text(
            '${(r.valorCentimos * 10 / r.quantidadeMilesimos).toStringAsFixed(3).replaceAll('.', regiaoApp.decimal)} €/${r.energia.unidade}',
          ),
          if (r.quilometros case final km?)
            Text('${formatarKmUtilizacao(km)} $simboloDistanciaApp'),
          if (r.horas case final horas?)
            Text('${formatarHorasUtilizacao(horas)} h'),
          Text(r.referencia),
          if (r.local.isNotEmpty) Text(r.local),
          if (r.observacoes.isNotEmpty) Text(r.observacoes),
          if (r.reiniciarConsumo)
            Text(t("Início de uma nova sequência de consumo.")),
          for (final c in ciclos)
            Text(
              t("Ciclo: {p0}", [
                formatarConsumoApp(
                  c.consumo,
                  horas: c.unidade == UnidadeUtilizacao.horas,
                  eletrico: c.fim.energia == EnergiaAbastecimento.eletricidade,
                ),
              ]),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                key: ValueKey('editarAbastecimento-${r.id}'),
                onPressed: _ocupado ? null : () => _editar(r),
                icon: const Icon(Icons.edit_outlined),
                label: Text(t("Editar")),
              ),
              TextButton.icon(
                key: ValueKey('eliminarAbastecimento-${r.id}'),
                onPressed: _ocupado ? null : () => _eliminar(r),
                icon: const Icon(Icons.delete_outline),
                label: Text(t("Eliminar")),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  Widget _resumoConsumo(
    List<Abastecimento> registos,
    List<CicloConsumo> ciclos,
  ) => Card(
    key: const ValueKey('resumoConsumo'),
    color: Theme.of(context).colorScheme.secondaryContainer,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t("Consumo médio"),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (ciclos.isEmpty)
            Text(
              t(
                "Consumo por calcular. São necessárias duas referências com leituras crescentes: depósitos cheios ou cargas terminadas no mesmo nível de bateria. Completa os litros/kWh e os quilómetros ou horas dos registos.",
              ),
            ),
          for (final e in EnergiaAbastecimento.values)
            if (registos.any((r) => r.energia == e)) ...[
              const SizedBox(height: 10),
              Text(e.rotulo, style: Theme.of(context).textTheme.titleMedium),
              if (!ciclos.any((c) => c.fim.energia == e) && ciclos.isNotEmpty)
                Text(
                  t("Faltam duas referências comparáveis para esta energia."),
                ),
              for (final u in UnidadeUtilizacao.values)
                if (consumoMedio(
                      ciclos.where((c) => c.fim.energia == e && c.unidade == u),
                    )
                    case final media?) ...[
                  Text(
                    formatarConsumoApp(
                      media,
                      horas: u == UnidadeUtilizacao.horas,
                      eletrico: e == EnergiaAbastecimento.eletricidade,
                    ),
                    key: ValueKey('consumoMedio-${e.name}-${u.name}'),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  if (u == UnidadeUtilizacao.quilometros)
                    Text(
                      '${numeroDecimalApp(media / 100 * (regiaoApp.britanico ? quilometrosPorMilha : 1), 3)} ${e.unidade}/$simboloDistanciaApp',
                      key: ValueKey('consumoPorKm-${e.name}'),
                    ),
                ],
            ],
          const SizedBox(height: 12),
          Text(
            regiaoApp.britanico
                ? t(
                    "MPG (UK) significa milhas por galão imperial (4,54609 litros). Os abastecimentos são registados em litros. Os veículos elétricos usam kWh/100 mi.",
                  )
                : t(
                    "L/100 km significa litros por cada 100 quilómetros. O primeiro depósito cheio estabelece a referência; o seguinte permite calcular o intervalo.",
                  ),
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    bool incluido(Abastecimento r) =>
        (_ano == 0 || r.data.year == _ano) &&
        (_energia == -1 || r.energia.index == _energia);
    final registos = _veiculo.abastecimentos.where(incluido).toList()
      ..sort((a, b) => compararAbastecimentos(b, a));
    final ciclos = calcularCiclosConsumo(_veiculo.abastecimentos);
    final pendentes =
        _veiculo.despesasEnergiaPendentes
            .where((d) => _energia == -1 && (_ano == 0 || d.data.year == _ano))
            .toList()
          ..sort((a, b) => b.data.compareTo(a.data));
    final porRegisto = <String, List<CicloConsumo>>{};
    for (final c in ciclos) {
      (porRegisto[c.fim.id] ??= []).add(c);
    }
    final anos = {
      (widget.agora?.call() ?? DateTime.now()).year,
      for (final r in _veiculo.abastecimentos) r.data.year,
      for (final d in _veiculo.despesasEnergiaPendentes) d.data.year,
    }.toList()..sort((a, b) => b.compareTo(a));
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            t("Abastecimentos e carregamentos"),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        floatingActionButton: FloatingActionButton(
          key: const ValueKey('adicionarAbastecimento'),
          tooltip: t("Registar abastecimento ou carregamento"),
          onPressed:
              _ocupado ||
                  _veiculo.abastecimentos.length >=
                      limiteAbastecimentosPorVeiculo
              ? null
              : _editar,
          child: const Icon(Icons.add),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
            children: [
              Text(
                _veiculo.nome,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  "Regista o gasto aqui: o resumo de despesas é atualizado automaticamente.",
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                key: ValueKey('anoAbastecimentos-$_ano'),
                initialValue: _ano,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(labelText: t("Período")),
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(t("Todo o histórico")),
                  ),
                  for (final ano in anos)
                    DropdownMenuItem(value: ano, child: Text('$ano')),
                ],
                onChanged: _ocupado
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _ano = v);
                        }
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                key: ValueKey('energiaAbastecimentos-$_energia'),
                initialValue: _energia,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(labelText: t("Energia")),
                items: [
                  DropdownMenuItem(
                    value: -1,
                    child: Text(t("Todas as energias")),
                  ),
                  for (final e in EnergiaAbastecimento.values)
                    DropdownMenuItem(value: e.index, child: Text(e.rotulo)),
                ],
                onChanged: _ocupado
                    ? null
                    : (v) {
                        if (v != null) {
                          setState(() => _energia = v);
                        }
                      },
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(t("Custo no período")),
                      Text(
                        formatarValorRevisao(
                          registos.fold(0, (s, r) => s + r.valorCentimos) +
                              pendentes.fold(0, (s, d) => s + d.valorCentimos),
                        ),
                        key: const ValueKey('totalAbastecimentos'),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      Text(
                        t("{p0} registos", [
                          registos.length + pendentes.length,
                        ]),
                      ),
                    ],
                  ),
                ),
              ),
              _resumoConsumo(
                registos,
                ciclos.where((c) => incluido(c.fim)).toList(),
              ),
              for (final e in EnergiaAbastecimento.values)
                if (registos.any((r) => r.energia == e))
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            e.rotulo,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            t("{p0} {p1} no período", [
                              formatarQuantidadeEnergia(
                                registos
                                    .where((r) => r.energia == e)
                                    .fold(
                                      0,
                                      (s, r) => s + r.quantidadeMilesimos,
                                    ),
                              ),
                              e.unidade,
                            ]),
                          ),
                        ],
                      ),
                    ),
                  ),
              Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  t(
                    "As médias usam ciclos terminados no período, com todos os registos entre níveis equivalentes. Na eletricidade, usa os kWh do carregador ou da fatura; podem incluir perdas de carregamento. Sem duas referências comparáveis, o consumo fica por calcular.",
                  ),
                ),
              ),
              if (registos.isEmpty && pendentes.isEmpty)
                Text(
                  t("Ainda não há registos neste período. Usa + para começar."),
                ),
              if (_veiculo.abastecimentos.length >=
                  limiteAbastecimentosPorVeiculo)
                Text(t("Atingiste o limite de registos deste veículo.")),
              for (final r in registos)
                _cartao(r, porRegisto[r.id] ?? const []),
              if (pendentes.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(
                  t("Despesas antigas a completar"),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  t(
                    "Estes custos já estavam nas despesas. Completar o registo mantém o gasto uma única vez. Se já registaste o mesmo abastecimento, escolhe “Já registado aqui”.",
                  ),
                ),
                for (final d in pendentes) _despesaPendente(d),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FormularioAbastecimento extends StatefulWidget {
  const _FormularioAbastecimento({
    required this.veiculo,
    required this.onGuardar,
    this.inicial,
    this.despesaInicial,
    this.agora,
  });
  final Veiculo veiculo;
  final Abastecimento? inicial;
  final Despesa? despesaInicial;
  final Future<Veiculo> Function(Abastecimento, bool) onGuardar;
  final DateTime Function()? agora;
  @override
  State<_FormularioAbastecimento> createState() =>
      _FormularioAbastecimentoState();
}

class _FormularioAbastecimentoState extends State<_FormularioAbastecimento> {
  final _form = GlobalKey<FormState>();
  final _data = TextEditingController(), _quantidade = TextEditingController();
  final _valor = TextEditingController(), _leitura = TextEditingController();
  final _nivel = TextEditingController(), _local = TextEditingController();
  final _notas = TextEditingController();
  final _descricao = TextEditingController();
  EnergiaAbastecimento? _energia;
  late UnidadeUtilizacao _unidade;
  late TimeOfDay _hora;
  bool _completo = false,
      _reiniciar = false,
      _atualizar = false,
      _ocupado = false;
  String? _erro;
  DateTime get _agora => widget.agora?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    final r = widget.inicial;
    final despesa = widget.despesaInicial;
    final anteriores = [...widget.veiculo.abastecimentos]
      ..sort(compararAbastecimentos);
    _energia =
        r?.energia ??
        (anteriores.isNotEmpty
            ? anteriores.last.energia
            : widget.veiculo.tipo == TipoVeiculo.trotineteEletrica
            ? EnergiaAbastecimento.eletricidade
            : null);
    _unidade =
        r?.horas != null ||
            (r == null &&
                {
                  TipoVeiculo.barco,
                  TipoVeiculo.motoAgua,
                }.contains(widget.veiculo.tipo))
        ? UnidadeUtilizacao.horas
        : UnidadeUtilizacao.quilometros;
    final momento = r?.data ?? despesa?.data ?? _agora;
    _data.text = formatarData(momento);
    _hora = TimeOfDay.fromDateTime(momento);
    if (r != null) {
      _quantidade.text = formatarQuantidadeEnergia(r.quantidadeMilesimos);
      _valor.text = (r.valorCentimos / 100)
          .toStringAsFixed(2)
          .replaceAll('.', regiaoApp.decimal);
      _leitura.text =
          (r.quilometros == null ? null : textoDistanciaApp(r.quilometros!)) ??
          (r.horas == null ? '' : formatarHorasUtilizacao(r.horas!));
      _nivel.text = r.nivelBateria?.toString() ?? '';
      _local.text = r.local;
      _notas.text = r.observacoes;
      _descricao.text = r.descricaoLivre;
      _completo = r.completo;
      _reiniciar = r.reiniciarConsumo;
    } else if (despesa != null) {
      _valor.text = formatarValorRevisao(despesa.valorCentimos)
          .replaceAll(' €', '');
      _notas.text = despesa.observacoes;
      _descricao.text = despesa.descricao;
    }
  }

  @override
  void dispose() {
    for (final c in [
      _data,
      _quantidade,
      _valor,
      _leitura,
      _nivel,
      _local,
      _notas,
      _descricao,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final hoje = DateTime(_agora.year, _agora.month, _agora.day);
    final inicial = lerDataRevisao(_data.text) ?? hoje;
    final data = await showDatePicker(
      context: context,
      initialDate: inicial.isAfter(hoje) ? hoje : inicial,
      firstDate: DateTime(1),
      lastDate: hoje,
    );
    if (data != null && mounted) {
      setState(() => _data.text = formatarData(data));
    }
  }

  Future<void> _guardar() async {
    if (_ocupado || !_form.currentState!.validate()) {
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final data = lerDataRevisao(_data.text)!;
      final momento = DateTime(
        data.year,
        data.month,
        data.day,
        _hora.hour,
        _hora.minute,
      );
      if (momento.isAfter(_agora)) {
        throw FormatException(
          t("A data e a hora do registo não podem ser futuras."),
        );
      }
      final novo = Abastecimento.fromJson(
        Abastecimento(
          id:
              widget.inicial?.id ??
              'abast_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(0x7fffffff)}',
          energia: _energia!,
          data: momento,
          quantidadeMilesimos: lerQuantidadeEnergia(_quantidade.text)!,
          valorCentimos: lerValorCentimos(_valor.text)!,
          quilometros:
              _unidade == UnidadeUtilizacao.quilometros &&
                  _leitura.text.trim().isNotEmpty
              ? lerDistanciaApp(
                  _leitura.text,
                  anterior: widget.inicial?.quilometros,
                )
              : null,
          horas:
              _unidade == UnidadeUtilizacao.horas &&
                  _leitura.text.trim().isNotEmpty
              ? lerHorasUtilizacao(_leitura.text)
              : null,
          completo: _completo,
          nivelBateria:
              _energia == EnergiaAbastecimento.eletricidade && _completo
              ? int.tryParse(_nivel.text.trim())
              : null,
          reiniciarConsumo: _reiniciar,
          local: _local.text.trim(),
          observacoes: _notas.text.trim(),
          descricaoLivre: _descricao.text.trim(),
        ).toJson(),
      );
      if (widget.inicial == null &&
          widget.veiculo.abastecimentos.length >=
              limiteAbastecimentosPorVeiculo) {
        throw FormatException(
          t("Atingiste o limite de registos deste veículo."),
        );
      }
      if (_atualizar) {
        atualizarLeituraAbastecimento(widget.veiculo.utilizacao, novo, _agora);
      }
      final atualizado = await widget.onGuardar(novo, _atualizar);
      if (mounted) {
        Navigator.pop(context, atualizado);
      }
    } on FormatException catch (e) {
      if (mounted) {
        setState(() => _erro = e.message);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível guardar. Os dados anteriores foram mantidos.",
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_ocupado,
    child: AlertDialog(
      scrollable: true,
      title: Text(
        widget.inicial == null ? t("Novo registo") : t("Editar registo"),
      ),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<EnergiaAbastecimento>(
                key: const ValueKey('energiaAbastecimento'),
                initialValue: _energia,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(labelText: t("Tipo de energia")),
                validator: (e) =>
                    e == null ? t("Escolhe o tipo de energia.") : null,
                items: [
                  for (final e in EnergiaAbastecimento.values)
                    DropdownMenuItem(value: e, child: Text(e.rotulo)),
                ],
                onChanged: _ocupado
                    ? null
                    : (e) {
                        if (e != null) {
                          setState(() {
                            _energia = e;
                            _completo = false;
                            _nivel.clear();
                          });
                        }
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('dataAbastecimento'),
                controller: _data,
                enabled: !_ocupado,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: t("Data"),
                  hintText: 'dd/mm/aaaa',
                  suffixIcon: IconButton(
                    tooltip: t("Escolher data"),
                    onPressed: _ocupado ? null : _escolherData,
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                ),
                validator: (v) => lerDataRevisao(v ?? '') == null
                    ? t("Indica uma data válida.")
                    : null,
              ),
              TextButton(
                key: const ValueKey('horaAbastecimento'),
                onPressed: _ocupado
                    ? null
                    : () async {
                        final hora = await showTimePicker(
                          context: context,
                          initialTime: _hora,
                        );
                        if (hora != null && mounted) {
                          setState(() => _hora = hora);
                        }
                      },
                child: Text(
                  t("Hora: {p0}:{p1}", [
                    _hora.hour.toString().padLeft(2, '0'),
                    _hora.minute.toString().padLeft(2, '0'),
                  ]),
                ),
              ),
              TextFormField(
                key: const ValueKey('quantidadeAbastecimento'),
                controller: _quantidade,
                enabled: !_ocupado,
                maxLength: 16,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: t("Quantidade ({p0})", [
                    _energia?.unidade ?? t("L ou kWh"),
                  ]),
                  helperText: _energia == EnergiaAbastecimento.eletricidade
                      ? t(
                          "kWh do carregador ou da fatura · até três casas decimais",
                        )
                      : t("Ex.: 35,250 · até três casas decimais"),
                  helperMaxLines: 3,
                ),
                validator: (v) => lerQuantidadeEnergia(v ?? '') == null
                    ? t("Indica uma quantidade superior a zero.")
                    : null,
              ),
              TextFormField(
                key: const ValueKey('valorAbastecimento'),
                controller: _valor,
                enabled: !_ocupado,
                maxLength: 20,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: t("Custo total (€)"),
                  helperText: t("Indica 0 se não houve custo."),
                ),
                validator: (v) =>
                    (v ?? '').trim().isEmpty ||
                        lerValorCentimos(v ?? '') == null
                    ? t("Indica o custo, incluindo zero se gratuito.")
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<UnidadeUtilizacao>(
                key: const ValueKey('unidadeAbastecimento'),
                initialValue: _unidade,
                isExpanded: true,
                itemHeight: null,
                decoration: InputDecoration(labelText: t("Unidade da leitura")),
                items: [
                  for (final u in UnidadeUtilizacao.values)
                    DropdownMenuItem(value: u, child: Text(u.rotulo)),
                ],
                onChanged: _ocupado
                    ? null
                    : (u) {
                        if (u != null) {
                          setState(() {
                            _unidade = u;
                            _leitura.clear();
                            _atualizar = false;
                          });
                        }
                      },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('leituraAbastecimento'),
                controller: _leitura,
                enabled: !_ocupado,
                maxLength: 16,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: t("Leitura ({p0}, opcional)", [_unidade.simbolo]),
                  helperText: t("Valor total indicado pelo veículo."),
                  helperMaxLines: 3,
                ),
                validator: (v) {
                  if ((v ?? '').trim().isEmpty) {
                    return null;
                  }
                  final n = _unidade == UnidadeUtilizacao.quilometros
                      ? lerDistanciaApp(v!)
                      : lerHorasUtilizacao(v!);
                  return n == null ? t("Indica uma leitura válida.") : null;
                },
              ),
              CheckboxListTile(
                key: const ValueKey('atualizarFichaAbastecimento'),
                contentPadding: EdgeInsets.zero,
                value: _atualizar,
                title: Text(t("Atualizar também a leitura atual da ficha")),
                onChanged: _ocupado
                    ? null
                    : (v) => setState(() => _atualizar = v == true),
              ),
              CheckboxListTile(
                key: const ValueKey('completoAbastecimento'),
                contentPadding: EdgeInsets.zero,
                value: _completo,
                title: Text(
                  _energia == EnergiaAbastecimento.eletricidade
                      ? t("Usar como carga de referência")
                      : t("Depósito cheio"),
                ),
                onChanged: _ocupado || _energia == null
                    ? null
                    : (v) => setState(() => _completo = v == true),
              ),
              if (_energia == EnergiaAbastecimento.eletricidade && _completo)
                TextFormField(
                  key: const ValueKey('nivelBateriaAbastecimento'),
                  controller: _nivel,
                  enabled: !_ocupado,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: t("Bateria no fim (%)"),
                    helperText: t(
                      "Ex.: 80. Compara cargas terminadas no mesmo nível.",
                    ),
                    helperMaxLines: 4,
                  ),
                  validator: (v) {
                    final n = int.tryParse((v ?? '').trim());
                    return n == null || n < 1 || n > 100
                        ? t("Indica um valor entre 1 e 100.")
                        : null;
                  },
                ),
              CheckboxListTile(
                key: const ValueKey('reiniciarConsumoAbastecimento'),
                contentPadding: EdgeInsets.zero,
                value: _reiniciar,
                title: Text(t("Faltam registos antes deste")),
                subtitle: Text(t("Iniciar uma nova sequência de consumo.")),
                onChanged: _ocupado
                    ? null
                    : (v) => setState(() => _reiniciar = v == true),
              ),
              Text(
                t(
                  "Para estimar consumos, regista todas as quantidades entre duas referências com leituras crescentes.",
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const ValueKey('descricaoAbastecimento'),
                controller: _descricao,
                enabled: !_ocupado,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: t("Descrição (opcional)"),
                ),
              ),
              TextFormField(
                key: const ValueKey('localAbastecimento'),
                controller: _local,
                enabled: !_ocupado,
                maxLength: 120,
                decoration: InputDecoration(labelText: t("Local (opcional)")),
              ),
              TextFormField(
                key: const ValueKey('observacoesAbastecimento'),
                controller: _notas,
                enabled: !_ocupado,
                maxLength: 2000,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: t("Observações (opcional)"),
                ),
              ),
              if (_erro != null)
                Text(
                  _erro!,
                  key: const ValueKey('erroAbastecimento'),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          key: const ValueKey('cancelarAbastecimento'),
          onPressed: _ocupado ? null : () => Navigator.pop(context),
          child: Text(t("Cancelar")),
        ),
        FilledButton(
          key: const ValueKey('guardarAbastecimento'),
          onPressed: _ocupado ? null : _guardar,
          child: Text(_ocupado ? t("A guardar…") : t("Guardar")),
        ),
      ],
    ),
  );
}
