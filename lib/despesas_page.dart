import 'idiomas_app.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'despesa.dart';
import 'garagem_storage.dart';
import 'revisao.dart';
import 'abastecimento.dart';
import 'abastecimentos_page.dart';

List<String> get _mesesDespesas => [
  t("Janeiro"),
  t("Fevereiro"),
  t("Março"),
  t("Abril"),
  t("Maio"),
  t("Junho"),
  t("Julho"),
  t("Agosto"),
  t("Setembro"),
  t("Outubro"),
  t("Novembro"),
  t("Dezembro"),
];

IconData _iconeCategoria(CategoriaDespesa categoria) => switch (categoria) {
  CategoriaDespesa.manutencao => Icons.build_outlined,
  CategoriaDespesa.seguro => Icons.shield_outlined,
  CategoriaDespesa.combustivel => Icons.local_gas_station_outlined,
  CategoriaDespesa.inspecao => Icons.fact_check_outlined,
  CategoriaDespesa.outro => Icons.receipt_long_outlined,
};

String _nomeVeiculo(Veiculo v) =>
    '${v.nome}${v.matricula.isEmpty ? '' : ' · ${v.matricula}'}';

class _Movimento {
  const _Movimento(
    this.indice,
    this.despesa, {
    this.doHistorico = false,
    this.doAbastecimento = false,
  });
  final int indice;
  final Despesa despesa;
  final bool doHistorico;
  final bool doAbastecimento;
}

class _EntradaEnergia {
  const _EntradaEnergia(this.indice, this.dados, this.origem);
  final int indice;
  final Despesa dados;
  final Despesa? origem;
}

class DespesasPage extends StatefulWidget {
  const DespesasPage({
    super.key,
    required this.veiculos,
    required this.onGuardar,
    this.indiceInicial,
    this.agora,
    this.onGuardarEnergia,
  });
  final List<Veiculo> veiculos;
  final Future<void> Function(int, List<Despesa>) onGuardar;
  final int? indiceInicial;
  final DateTime Function()? agora;
  final Future<Veiculo> Function(int, Abastecimento, bool, Despesa?)?
  onGuardarEnergia;
  @override
  State<DespesasPage> createState() => _DespesasPageState();
}

class _DespesasPageState extends State<DespesasPage> {
  late List<Veiculo> _veiculos;
  late int _indice, _ano;
  int _mes = 0;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _veiculos = [...widget.veiculos];
    final inicial = widget.indiceInicial;
    _indice = inicial != null && inicial >= 0 && inicial < _veiculos.length
        ? inicial
        : -1;
    _ano = (widget.agora?.call() ?? DateTime.now()).year;
  }

  List<_Movimento> get _movimentos => [
    for (var i = 0; i < _veiculos.length; i++)
      if (_indice == -1 || _indice == i) ...[
        for (final d in _veiculos[i].despesas) _Movimento(i, d),
        for (final d in despesasDoHistorico(_veiculos[i].revisoes))
          _Movimento(i, d, doHistorico: true),
        for (final d in despesasDosAbastecimentos(_veiculos[i].abastecimentos))
          _Movimento(i, d, doAbastecimento: true),
      ],
  ];

  Future<void> _editar([_Movimento? movimento]) async {
    if (_ocupado || _veiculos.isEmpty) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final entrada = await showDialog<_EntradaEnergia>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _FormularioDespesa(
          veiculos: _veiculos,
          indiceInicial: movimento?.indice ?? (_indice == -1 ? null : _indice),
          inicial: movimento?.despesa,
          agora: widget.agora,
          permiteEnergia: widget.onGuardarEnergia != null,
          onGuardar: (indice, nova) async {
            if (nova.categoria == CategoriaDespesa.combustivel) {
              throw FormatException(t("Usa o formulário de abastecimentos."));
            }
            final despesas = [
              ..._veiculos[indice].despesas.where((d) => d.id != nova.id),
              nova,
            ];
            final veiculo = _veiculos[indice].comDespesas(despesas);
            await widget.onGuardar(indice, despesas);
            if (mounted) {
              setState(() {
                _veiculos[indice] = veiculo;
                _ano = nova.data.year;
                if (_mes != 0) {
                  _mes = nova.data.month;
                }
              });
            }
          },
        ),
      );
      if (entrada != null && mounted) {
        await _formularioEnergia(
          entrada.indice,
          dados: entrada.dados,
          origem: entrada.origem,
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _formularioEnergia(
    int indice, {
    Abastecimento? inicial,
    Despesa? dados,
    Despesa? origem,
  }) async {
    final guardar = widget.onGuardarEnergia;
    if (guardar == null) {
      return;
    }
    await mostrarFormularioAbastecimento(
      context: context,
      veiculo: _veiculos[indice],
      inicial: inicial,
      despesaInicial: dados,
      agora: widget.agora,
      onGuardar: (novo, atualizar) async {
        final atualizado = await guardar(indice, novo, atualizar, origem);
        if (mounted) {
          setState(() {
            _veiculos[indice] = atualizado;
            _ano = novo.data.year;
            if (_mes != 0) {
              _mes = novo.data.month;
            }
          });
        }
        return atualizado;
      },
    );
  }

  Future<void> _editarEnergia(_Movimento m, {bool associar = false}) async {
    final guardar = widget.onGuardarEnergia;
    if (_ocupado || guardar == null) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      if (associar) {
        final destino = await escolherAssociacaoEnergia(
          context: context,
          veiculo: _veiculos[m.indice],
          despesa: m.despesa,
        );
        if (destino != null) {
          final atualizado = await guardar(m.indice, destino, false, m.despesa);
          if (mounted) {
            setState(() => _veiculos[m.indice] = atualizado);
          }
        }
      } else if (m.doAbastecimento) {
        await _formularioEnergia(
          m.indice,
          inicial: _veiculos[m.indice].abastecimentos.firstWhere(
            (a) => a.id == m.despesa.id,
          ),
        );
      } else {
        await _formularioEnergia(m.indice, dados: m.despesa, origem: m.despesa);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                "Não foi possível abrir ou associar. Os registos foram mantidos.",
              ),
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

  Future<void> _eliminar(_Movimento m) async {
    if (_ocupado || m.doHistorico || m.doAbastecimento) {
      return;
    }
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(t("Eliminar despesa?")),
        content: Text(
          t("Queres eliminar “{p0}”? O resumo será recalculado.", [
            m.despesa.descricao,
          ]),
        ),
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
    if (confirmado != true || !mounted) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final lista = _veiculos[m.indice].despesas
          .where((d) => d.id != m.despesa.id)
          .toList();
      final veiculo = _veiculos[m.indice].comDespesas(lista);
      await widget.onGuardar(m.indice, lista);
      if (mounted) {
        setState(() => _veiculos[m.indice] = veiculo);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível eliminar. A despesa anterior foi mantida."),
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

  Widget _cartaoMovimento(_Movimento m) {
    final d = m.despesa;
    return Card(
      key: ValueKey(
        'movimento-${m.indice}-${m.doAbastecimento ? 'energia' : m.doHistorico}-${d.id}',
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(d.descricao, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              formatarValorRevisao(d.valorCentimos),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text('${formatarData(d.data)} · ${d.categoria.rotulo}'),
            Text(_nomeVeiculo(_veiculos[m.indice])),
            if (d.observacoes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(d.observacoes),
            ],
            if (m.doHistorico || m.doAbastecimento)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  m.doAbastecimento
                      ? t(
                          "Registo de Abastecimentos e carregamentos. O custo é contado uma única vez.",
                        )
                      : t(
                          "Do histórico de intervenções. Para alterar este valor, edita a intervenção no histórico do veículo.",
                        ),
                ),
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  TextButton.icon(
                    key: ValueKey('editarDespesa-${d.id}'),
                    onPressed: _ocupado ? null : () => _editar(m),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(t("Editar")),
                  ),
                  TextButton.icon(
                    key: ValueKey('eliminarDespesa-${d.id}'),
                    onPressed: _ocupado ? null : () => _eliminar(m),
                    icon: const Icon(Icons.delete_outline),
                    label: Text(t("Eliminar")),
                  ),
                ],
              ),
            if (!m.doHistorico &&
                widget.onGuardarEnergia != null &&
                (m.doAbastecimento ||
                    d.categoria == CategoriaDespesa.combustivel))
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  TextButton(
                    key: ValueKey('editarEnergiaDespesa-${d.id}'),
                    onPressed: _ocupado ? null : () => _editarEnergia(m),
                    child: Text(
                      m.doAbastecimento
                          ? t("Editar abastecimento")
                          : t("Completar abastecimento"),
                    ),
                  ),
                  if (!m.doAbastecimento &&
                      _veiculos[m.indice].abastecimentos.any(
                        (a) => correspondeADespesaEnergia(d, a),
                      ))
                    TextButton(
                      key: ValueKey('associarEnergiaDespesa-${d.id}'),
                      onPressed: _ocupado
                          ? null
                          : () => _editarEnergia(m, associar: true),
                      child: Text(t("Já registado em abastecimentos")),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final movimentos = _movimentos;
    final resumo = resumirDespesas(
      movimentos.map((m) => m.despesa),
      ano: _ano,
      mes: _mes == 0 ? null : _mes,
    );
    final anos = {
      _ano,
      (widget.agora?.call() ?? DateTime.now()).year,
      for (final m in movimentos) m.despesa.data.year,
    }.toList()..sort((a, b) => b.compareTo(a));
    final selecionados =
        movimentos
            .where(
              (m) => noPeriodoDespesa(
                m.despesa.data,
                _ano,
                _mes == 0 ? null : _mes,
              ),
            )
            .toList()
          ..sort((a, b) {
            final data = b.despesa.data.compareTo(a.despesa.data);
            return data != 0
                ? data
                : a.despesa.descricao.compareTo(b.despesa.descricao);
          });
    final semValor = [
      for (var i = 0; i < _veiculos.length; i++)
        if (_indice == -1 || _indice == i)
          for (final r in _veiculos[i].revisoes)
            if (r.valorCentimos == null &&
                noPeriodoDespesa(r.data, _ano, _mes == 0 ? null : _mes))
              r,
    ].length;
    final maximo = resumo.porMes.reduce((a, b) => a > b ? a : b);
    final podeAdicionar =
        _veiculos.isNotEmpty &&
        (_indice == -1
            ? _veiculos.any(
                (v) =>
                    v.despesas.length < limiteDespesasPorVeiculo ||
                    v.abastecimentos.length < limiteAbastecimentosPorVeiculo,
              )
            : _veiculos[_indice].despesas.length < limiteDespesasPorVeiculo ||
                  _veiculos[_indice].abastecimentos.length <
                      limiteAbastecimentosPorVeiculo);
    final tema = Theme.of(context);
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(t("Resumo de despesas"))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              DropdownButtonFormField<int>(
                key: const ValueKey('filtroVeiculoDespesas'),
                initialValue: _indice,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Veículo")),
                items: [
                  DropdownMenuItem(
                    value: -1,
                    child: Text(
                      t("Todos os veículos"),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (var i = 0; i < _veiculos.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        _nomeVeiculo(_veiculos[i]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _ocupado
                    ? null
                    : (i) {
                        if (i != null) {
                          setState(() => _indice = i);
                        }
                      },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                key: ValueKey('filtroAnoDespesas-$_ano'),
                initialValue: _ano,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Ano")),
                items: [
                  for (final ano in anos)
                    DropdownMenuItem(value: ano, child: Text('$ano')),
                ],
                onChanged: _ocupado
                    ? null
                    : (a) {
                        if (a != null) {
                          setState(() => _ano = a);
                        }
                      },
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<int>(
                key: ValueKey('filtroMesDespesas-$_mes'),
                initialValue: _mes,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Mês")),
                items: [
                  DropdownMenuItem(
                    value: 0,
                    child: Text(
                      t("Ano completo"),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  for (var i = 0; i < 12; i++)
                    DropdownMenuItem(
                      value: i + 1,
                      child: Text(
                        _mesesDespesas[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _ocupado
                    ? null
                    : (m) {
                        if (m != null) {
                          setState(() => _mes = m);
                        }
                      },
              ),
              const SizedBox(height: 20),
              Card(
                color: tema.colorScheme.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _mes == 0
                            ? t("Total em {p0}", [_ano])
                            : '${_mesesDespesas[_mes - 1]} de $_ano',
                        style: tema.textTheme.titleMedium?.copyWith(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatarValorRevisao(resumo.totalCentimos),
                        key: const ValueKey('totalDespesas'),
                        style: tema.textTheme.headlineMedium?.copyWith(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                      Text(
                        '${resumo.numeroRegistos} ${resumo.numeroRegistos == 1 ? 'registo' : 'registos'}',
                        style: TextStyle(
                          color: tema.colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                t(
                  "Combustível e carregamentos usam o mesmo registo que a secção de abastecimentos. Os custos de energia e das intervenções entram uma única vez.",
                ),
              ),
              if (semValor > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    t("{p0} {p1} no total.", [
                      semValor,
                      semValor == 1
                          ? t("intervenção sem valor registado; não incluída")
                          : t(
                              "intervenções sem valor registado; não incluídas",
                            ),
                    ]),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('adicionarDespesa'),
                onPressed: _ocupado || !podeAdicionar ? null : _editar,
                icon: const Icon(Icons.add),
                label: Text(t("Registar despesa")),
              ),
              if (_veiculos.isEmpty)
                Text(
                  t(
                    "Adiciona um veículo à garagem para começar a registar despesas.",
                  ),
                ),
              if (_veiculos.isNotEmpty && !podeAdicionar)
                Text(
                  t(
                    "Atingiste o limite de despesas. Elimina ou corrige registos antes de acrescentar novos.",
                  ),
                ),
              const SizedBox(height: 24),
              Text(t("Por categoria"), style: tema.textTheme.titleLarge),
              const SizedBox(height: 8),
              for (final c in CategoriaDespesa.values)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      Icon(_iconeCategoria(c), color: tema.colorScheme.primary),
                      const SizedBox(width: 10),
                      Expanded(child: Text(c.rotulo)),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          formatarValorRevisao(resumo.porCategoria[c]!),
                          textAlign: TextAlign.end,
                        ),
                      ),
                    ],
                  ),
                ),
              if (_mes == 0) ...[
                const SizedBox(height: 24),
                Text(
                  t("Por mês · {p0}", [_ano]),
                  style: tema.textTheme.titleLarge,
                ),
                Text(t("Toca num mês para ver os respetivos registos.")),
                const SizedBox(height: 8),
                for (var i = 0; i < 12; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: InkWell(
                      key: ValueKey('mesDespesas-${i + 1}'),
                      borderRadius: BorderRadius.circular(8),
                      onTap: _ocupado
                          ? null
                          : () => setState(() => _mes = i + 1),
                      child: Semantics(
                        button: true,
                        label:
                            '${_mesesDespesas[i]}: ${formatarValorRevisao(resumo.porMes[i])}',
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 42,
                                child: Text(_mesesDespesas[i].substring(0, 3)),
                              ),
                              Expanded(
                                child: LinearProgressIndicator(
                                  value: maximo == 0
                                      ? 0
                                      : resumo.porMes[i] / maximo,
                                  minHeight: 8,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: Text(
                                  formatarValorRevisao(resumo.porMes[i]),
                                  textAlign: TextAlign.end,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 24),
              Text(t("Registos do período"), style: tema.textTheme.titleLarge),
              const SizedBox(height: 10),
              if (selecionados.isEmpty)
                Text(t("Ainda não há despesas registadas neste período.")),
              for (final m in selecionados) _cartaoMovimento(m),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormularioDespesa extends StatefulWidget {
  const _FormularioDespesa({
    required this.veiculos,
    required this.onGuardar,
    this.indiceInicial,
    this.inicial,
    this.agora,
    this.permiteEnergia = false,
  });
  final List<Veiculo> veiculos;
  final int? indiceInicial;
  final Despesa? inicial;
  final DateTime Function()? agora;
  final Future<void> Function(int, Despesa) onGuardar;
  final bool permiteEnergia;
  @override
  State<_FormularioDespesa> createState() => _FormularioDespesaState();
}

class _FormularioDespesaState extends State<_FormularioDespesa> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _descricao, _data, _valor, _notas;
  int? _indice;
  late CategoriaDespesa _categoria;
  bool _ocupado = false;
  String? _erro;
  @override
  void initState() {
    super.initState();
    final d = widget.inicial;
    _indice = widget.indiceInicial ?? (widget.veiculos.length == 1 ? 0 : null);
    _categoria =
        d?.categoria ??
        (widget.permiteEnergia
            ? CategoriaDespesa.combustivel
            : CategoriaDespesa.outro);
    _descricao = TextEditingController(text: d?.descricao);
    _data = TextEditingController(
      text: formatarData(d?.data ?? widget.agora?.call() ?? DateTime.now()),
    );
    _valor = TextEditingController(
      text: d == null
          ? ''
          : formatarValorRevisao(d.valorCentimos).replaceAll(' €', ''),
    );
    _notas = TextEditingController(text: d?.observacoes);
  }

  @override
  void dispose() {
    for (final c in [_descricao, _data, _valor, _notas]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _escolherData() async {
    final d = await showDatePicker(
      context: context,
      initialDate: lerDataRevisao(_data.text) ?? DateTime.now(),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (mounted && d != null) {
      _data.text = formatarData(d);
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
      final d = Despesa.fromJson(
        Despesa(
          id:
              widget.inicial?.id ??
              'despesa_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(0x7fffffff)}',
          descricao:
              _descricao.text.trim().isEmpty &&
                  _categoria == CategoriaDespesa.combustivel
              ? t("Abastecimento / carregamento")
              : _descricao.text.trim(),
          categoria: _categoria,
          data: lerDataRevisao(_data.text)!,
          valorCentimos: lerValorCentimos(_valor.text)!,
          observacoes: _notas.text.trim(),
        ).toJson(),
      );
      if (_categoria == CategoriaDespesa.combustivel) {
        if (!widget.permiteEnergia) {
          throw FormatException(
            t("Abre os abastecimentos na ficha do veículo."),
          );
        }
        if (mounted) {
          Navigator.pop(context, _EntradaEnergia(_indice!, d, widget.inicial));
        }
        return;
      }
      await widget.onGuardar(_indice!, d);
      if (mounted) {
        Navigator.pop(context);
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
        widget.inicial == null ? t("Registar despesa") : t("Editar despesa"),
      ),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                key: const ValueKey('veiculoDespesa'),
                initialValue: _indice,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Veículo")),
                items: [
                  for (var i = 0; i < widget.veiculos.length; i++)
                    DropdownMenuItem(
                      value: i,
                      child: Text(
                        _nomeVeiculo(widget.veiculos[i]),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _ocupado || widget.inicial != null
                    ? null
                    : (i) => setState(() => _indice = i),
                validator: (i) => i == null
                    ? t("Seleciona o veículo.")
                    : _categoria == CategoriaDespesa.combustivel
                    ? widget.veiculos[i].abastecimentos.length >=
                              limiteAbastecimentosPorVeiculo
                          ? t("Este veículo atingiu o limite de abastecimentos.")
                          : null
                    : widget.inicial == null &&
                          widget.veiculos[i].despesas.length >=
                              limiteDespesasPorVeiculo
                    ? t("Este veículo atingiu o limite de despesas.")
                    : null,
              ),
              if (_categoria == CategoriaDespesa.combustivel)
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    t(
                      "Continua para indicar litros ou kWh e a leitura do veículo. O registo fica em Abastecimentos e carregamentos e o custo entra aqui uma única vez.",
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              DropdownButtonFormField<CategoriaDespesa>(
                key: const ValueKey('categoriaDespesa'),
                initialValue: _categoria,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Categoria")),
                items: [
                  for (final c in CategoriaDespesa.values)
                    DropdownMenuItem(
                      value: c,
                      child: Text(
                        c.rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _ocupado
                    ? null
                    : (c) {
                        if (c != null) {
                          setState(() => _categoria = c);
                        }
                      },
              ),
              if (_categoria == CategoriaDespesa.manutencao)
                Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    t(
                      "As intervenções com valor no histórico já entram no resumo. Regista aqui apenas despesas ainda não incluídas no histórico.",
                    ),
                  ),
                ),
              const SizedBox(height: 14),
              TextFormField(
                key: const ValueKey('descricaoDespesa'),
                controller: _descricao,
                enabled: !_ocupado,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: _categoria == CategoriaDespesa.combustivel
                      ? t("Descrição (opcional)")
                      : t("Descrição"),
                  hintText: t("Ex.: seguro anual"),
                ),
                validator: (s) =>
                    _categoria != CategoriaDespesa.combustivel &&
                        (s == null || s.trim().isEmpty)
                    ? t("Indica a descrição.")
                    : null,
              ),
              TextFormField(
                key: const ValueKey('dataDespesa'),
                controller: _data,
                enabled: !_ocupado,
                maxLength: 10,
                keyboardType: TextInputType.datetime,
                decoration: InputDecoration(
                  labelText: t("Data da despesa"),
                  helperText: 'dd/mm/aaaa',
                  suffixIcon: IconButton(
                    onPressed: _ocupado ? null : _escolherData,
                    tooltip: t("Escolher data da despesa"),
                    icon: const Icon(Icons.event_outlined),
                  ),
                ),
                validator: (s) => lerDataRevisao(s ?? '') == null
                    ? t("Introduz uma data válida.")
                    : null,
              ),
              TextFormField(
                key: const ValueKey('valorDespesa'),
                controller: _valor,
                enabled: !_ocupado,
                maxLength: 20,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: t("Valor em euros"),
                  hintText: 'Ex.: 59,90',
                ),
                validator: (s) {
                  final n = lerValorCentimos(s ?? '');
                  return n == null || n > limiteValorDespesaCentimos
                      ? t(
                          "Introduz um valor válido, com até duas casas decimais.",
                        )
                      : null;
                },
              ),
              TextFormField(
                controller: _notas,
                enabled: !_ocupado,
                maxLines: 3,
                maxLength: 2000,
                decoration: InputDecoration(labelText: t("Notas (opcional)")),
              ),
              if (_erro != null)
                Text(
                  _erro!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _ocupado ? null : () => Navigator.pop(context),
          child: Text(t("Cancelar")),
        ),
        FilledButton(
          key: const ValueKey('guardarDespesa'),
          onPressed:
              _ocupado ||
                  (_categoria == CategoriaDespesa.combustivel &&
                      !widget.permiteEnergia)
              ? null
              : _guardar,
          child: Text(
            _ocupado
                ? t("A guardar…")
                : _categoria == CategoriaDespesa.combustivel
                ? t("Continuar")
                : t("Guardar"),
          ),
        ),
      ],
    ),
  );
}
