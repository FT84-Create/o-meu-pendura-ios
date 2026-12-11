import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'editar_utilizacao.dart';
import 'manutencao_planeada.dart';
import 'utilizacao_veiculo.dart';

class ManutencoesPage extends StatefulWidget {
  const ManutencoesPage({
    super.key,
    required this.nomeVeiculo,
    required this.manutencoes,
    required this.onGuardar,
    required this.utilizacao,
    required this.onAtualizarUtilizacao,
    this.unidadeInicial = UnidadeUtilizacao.quilometros,
    this.diasAntecedencia = 7,
    this.agora,
  });
  final String nomeVeiculo;
  final List<ManutencaoPlaneada> manutencoes;
  final Future<void> Function(List<ManutencaoPlaneada>, ManutencaoPlaneada?)
  onGuardar;
  final UtilizacaoVeiculo utilizacao;
  final Future<void> Function(UtilizacaoVeiculo) onAtualizarUtilizacao;
  final UnidadeUtilizacao unidadeInicial;
  final int diasAntecedencia;
  final DateTime Function()? agora;
  @override
  State<ManutencoesPage> createState() => _ManutencoesPageState();
}

class _ManutencoesPageState extends State<ManutencoesPage> {
  late List<ManutencaoPlaneada> _lista;
  late UtilizacaoVeiculo _utilizacao;
  bool _ocupado = false;
  DateTime get _hoje => widget.agora?.call() ?? DateTime.now();
  @override
  void initState() {
    super.initState();
    _lista = [...widget.manutencoes];
    _utilizacao = widget.utilizacao;
  }

  Future<void> _guardar(
    List<ManutencaoPlaneada> lista, {
    ManutencaoPlaneada? concluida,
  }) async {
    setState(() => _ocupado = true);
    try {
      await widget.onGuardar(lista, concluida);
      if (mounted) {
        setState(() => _lista = lista);
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _editar([ManutencaoPlaneada? inicial]) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _FormularioManutencao(
        inicial: inicial,
        utilizacao: _utilizacao,
        unidadeInicial: widget.unidadeInicial,
        onGuardar: (nova) =>
            _guardar([..._lista.where((m) => m.id != nova.id), nova]),
      ),
    );
  }

  Future<void> _atualizarLeitura() async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => EditarUtilizacaoDialog(
        utilizacao: _utilizacao,
        unidadeInicial: widget.unidadeInicial,
        agora: widget.agora,
        onGuardar: (nova) async {
          setState(() => _ocupado = true);
          try {
            await widget.onAtualizarUtilizacao(nova);
            if (mounted) {
              setState(() => _utilizacao = nova);
            }
          } finally {
            if (mounted) {
              setState(() => _ocupado = false);
            }
          }
        },
      ),
    );
  }

  Future<void> _retirar(ManutencaoPlaneada m, {required bool concluir}) async {
    final sim = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          concluir ? t("Concluir manutenção?") : t("Eliminar manutenção?"),
        ),
        content: Text(
          concluir
              ? t(
                  "“{p0}” será registada no histórico com a data de hoje e as últimas leituras guardadas. Atualiza a leitura antes de concluir, se necessário. Os avisos deste plano serão retirados.",
                  [m.titulo],
                )
              : t("Queres retirar “{p0}” e os respetivos avisos?", [m.titulo]),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(t("Cancelar")),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(concluir ? t("Concluir") : t("Eliminar")),
          ),
        ],
      ),
    );
    if (sim != true || !mounted) {
      return;
    }
    try {
      await _guardar(
        _lista.where((a) => a.id != m.id).toList(),
        concluida: concluir ? m : null,
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível guardar. A manutenção foi mantida."),
            ),
          ),
        );
      }
    }
  }

  Widget _leitura(String unidade, String valor, DateTime? data) => Padding(
    padding: const EdgeInsets.only(top: 6),
    child: Text(
      '$unidade · $valor${data == null ? '' : t(" · registado em {p0}", [formatarData(data)])}',
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final hoje = _hoje;
    AvaliacaoManutencao avaliar(ManutencaoPlaneada m) => avaliarManutencao(
      m,
      _utilizacao,
      hoje,
      diasAntecedencia: widget.diasAntecedencia,
    );
    final lista = [..._lista]
      ..sort((a, b) {
        final prioridade = avaliar(b).estado.index
            .compareTo(avaliar(a).estado.index);
        if (prioridade != 0) {
          return prioridade;
        }
        if (a.data != null && b.data != null) {
          return a.data!.compareTo(b.data!);
        }
        if (a.data != null) {
          return -1;
        }
        if (b.data != null) {
          return 1;
        }
        return a.titulo.compareTo(b.titulo);
      });
    return Scaffold(
      appBar: AppBar(title: Text(t("Plano de manutenção"))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(widget.nomeVeiculo, style: tema.textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(
              t(
                "Planeia por data, quilómetros ou horas de utilização. Ao combinar uma data com um limite de utilização, vale o que chegar primeiro.",
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t("Últimas leituras"),
                      style: tema.textTheme.titleMedium,
                    ),
                    if (_utilizacao.quilometros case final km?)
                      _leitura(
                        t("Odómetro"),
                        '${formatarKmUtilizacao(km)} $simboloDistanciaApp',
                        _utilizacao.quilometrosEm,
                      ),
                    if (_utilizacao.horas case final horas?)
                      _leitura(
                        t("Contador"),
                        '${formatarHorasUtilizacao(horas)} h',
                        _utilizacao.horasEm,
                      ),
                    if (!_utilizacao.temLeituras)
                      Text(t("Ainda não há leituras registadas.")),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const ValueKey('atualizarUtilizacao'),
                      onPressed: _ocupado ? null : _atualizarLeitura,
                      icon: const Icon(Icons.speed_outlined),
                      label: Text(t("Atualizar leitura")),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(
                "Atualiza as leituras para rever os avisos por distância/horas na app. As notificações no telemóvel e os eventos do calendário usam apenas as datas que definires. A antecedência por data é escolhida no sino da garagem.",
              ),
            ),
            const SizedBox(height: 16),
            if (lista.isEmpty)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Text(t("Ainda não há manutenções planeadas.")),
              ),
            for (final m in lista)
              _CartaoPlano(
                plano: m,
                avaliacao: avaliar(m),
                ocupado: _ocupado,
                onEditar: () => _editar(m),
                onConcluir: () => _retirar(m, concluir: true),
                onEliminar: () => _retirar(m, concluir: false),
              ),
            FilledButton.icon(
              key: const ValueKey('adicionarManutencao'),
              onPressed: _ocupado || _lista.length >= 200 ? null : _editar,
              icon: const Icon(Icons.add),
              label: Text(t("Planear manutenção")),
            ),
            if (_lista.length >= 200)
              Text(
                t(
                  "Atingiste o limite de 200 planos por veículo. Conclui ou elimina um plano para acrescentar outro.",
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _CartaoPlano extends StatelessWidget {
  const _CartaoPlano({
    required this.plano,
    required this.avaliacao,
    required this.ocupado,
    required this.onEditar,
    required this.onConcluir,
    required this.onEliminar,
  });
  final ManutencaoPlaneada plano;
  final AvaliacaoManutencao avaliacao;
  final bool ocupado;
  final VoidCallback onEditar, onConcluir, onEliminar;

  String restante(num valor, String unidade) {
    final n = unidade == simboloDistanciaApp
        ? formatarKmUtilizacao(valor.abs())
        : formatarHorasUtilizacao(valor.abs().toDouble());
    return valor == 0
        ? t("Limite atingido")
        : valor < 0
        ? t("Ultrapassado em {p0} {p1}", [n, unidade])
        : t("Faltam {p0} {p1}", [n, unidade]);
  }

  @override
  Widget build(BuildContext context) {
    final a = avaliacao;
    final tema = Theme.of(context);
    final cor = a.estado == EstadoManutencao.vencida
        ? tema.colorScheme.error
        : a.estado == EstadoManutencao.proxima
        ? tema.colorScheme.tertiary
        : tema.colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(plano.titulo, style: tema.textTheme.titleMedium),
              const SizedBox(height: 6),
              Text(
                a.rotulo,
                key: ValueKey('estadoPlano-${plano.id}'),
                style: TextStyle(color: cor, fontWeight: FontWeight.w600),
              ),
              if (plano.data case final data?) ...[
                Text(t("Até {p0}", [formatarData(data)])),
                Text(
                  a.diasRestantes! < 0
                      ? t("Em atraso há {p0} dias", [-a.diasRestantes!])
                      : a.diasRestantes == 0
                      ? t("É hoje")
                      : t("Faltam {p0} dias", [a.diasRestantes]),
                ),
              ],
              if (plano.quilometros case final km?) ...[
                Text(
                  t("Aos {p0} {p1}", [
                    formatarKmUtilizacao(km),
                    simboloDistanciaApp,
                  ]),
                ),
                Text(
                  a.kmRestantes == null
                      ? t(
                          "Regista os quilómetros atuais para avaliar este limite.",
                        )
                      : restante(a.kmRestantes!, simboloDistanciaApp),
                ),
                Text(
                  t("Avisar na app a {p0} {p1} do limite.", [
                    formatarKmUtilizacao(plano.avisarKm),
                    simboloDistanciaApp,
                  ]),
                ),
              ],
              if (plano.horas case final horas?) ...[
                Text('Às ${formatarHorasUtilizacao(horas)} h'),
                Text(
                  a.horasRestantes == null
                      ? t("Regista as horas atuais para avaliar este limite.")
                      : restante(a.horasRestantes!, 'h'),
                ),
                Text(
                  t("Avisar na app a {p0} h do limite.", [
                    formatarHorasUtilizacao(plano.avisarHoras),
                  ]),
                ),
              ],
              if (plano.observacoes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(plano.observacoes),
              ],
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  TextButton.icon(
                    onPressed: ocupado ? null : onEditar,
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(t("Editar")),
                  ),
                  TextButton.icon(
                    onPressed: ocupado ? null : onConcluir,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(t("Concluir")),
                  ),
                  IconButton(
                    onPressed: ocupado ? null : onEliminar,
                    tooltip: t("Eliminar {p0}", [plano.titulo]),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FormularioManutencao extends StatefulWidget {
  const _FormularioManutencao({
    this.inicial,
    required this.onGuardar,
    required this.utilizacao,
    required this.unidadeInicial,
  });
  final ManutencaoPlaneada? inicial;
  final Future<void> Function(ManutencaoPlaneada) onGuardar;
  final UtilizacaoVeiculo utilizacao;
  final UnidadeUtilizacao unidadeInicial;
  @override
  State<_FormularioManutencao> createState() => _FormularioManutencaoState();
}

class _FormularioManutencaoState extends State<_FormularioManutencao> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo, _notas, _limite, _antecedencia;
  DateTime? _data;
  late String _medida;
  String? _erro;
  bool _ocupado = false;
  bool get _km => _medida == UnidadeUtilizacao.quilometros.name;
  @override
  void initState() {
    super.initState();
    final m = widget.inicial;
    _titulo = TextEditingController(text: m?.titulo);
    _notas = TextEditingController(text: m?.observacoes);
    _data = m?.data;
    _medida = m?.unidade?.name ?? 'nenhuma';
    _limite = TextEditingController(
      text:
          (m?.quilometros == null
              ? null
              : textoDistanciaApp(m!.quilometros!)) ??
          (m?.horas == null ? '' : formatarHorasUtilizacao(m!.horas!)),
    );
    _antecedencia = TextEditingController(
      text: _km
          ? textoDistanciaApp(m?.avisarKm ?? 500)
          : formatarHorasUtilizacao(m?.avisarHoras ?? 10),
    );
  }

  @override
  void dispose() {
    for (final c in [_titulo, _notas, _limite, _antecedencia]) {
      c.dispose();
    }
    super.dispose();
  }

  num? _numero(String texto) =>
      _km ? lerDistanciaApp(texto) : lerHorasUtilizacao(texto);

  Future<void> _guardar() async {
    if (_ocupado || !_form.currentState!.validate()) {
      return;
    }
    if (_data == null && _medida == 'nenhuma') {
      setState(() => _erro = t("Define uma data ou um limite de utilização."));
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final nova = ManutencaoPlaneada.fromJson(
        ManutencaoPlaneada(
          id:
              widget.inicial?.id ??
              DateTime.now().microsecondsSinceEpoch.toString(),
          titulo: _titulo.text.trim(),
          data: _data,
          quilometros: _medida == 'quilometros'
              ? lerDistanciaApp(
                  _limite.text,
                  anterior: widget.inicial?.quilometros,
                )
              : null,
          horas: _medida == 'horas' ? lerHorasUtilizacao(_limite.text) : null,
          avisarKm: _medida == 'quilometros'
              ? lerDistanciaApp(
                  _antecedencia.text,
                  anterior: widget.inicial?.avisarKm ?? 500,
                )!
              : 500,
          avisarHoras: _medida == 'horas'
              ? lerHorasUtilizacao(_antecedencia.text)!
              : 10,
          observacoes: _notas.text.trim(),
        ).toJson(),
      );
      await widget.onGuardar(nova);
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(() => _erro = t("Não foi possível guardar. Tenta novamente."));
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final leitura = _km
        ? widget.utilizacao.quilometros
        : widget.utilizacao.horas;
    return PopScope(
      canPop: !_ocupado,
      child: AlertDialog(
        scrollable: true,
        title: Text(
          widget.inicial == null
              ? t("Planear manutenção")
              : t("Editar manutenção"),
        ),
        content: SizedBox(
          width: 420,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  key: const ValueKey('tituloManutencao'),
                  controller: _titulo,
                  enabled: !_ocupado,
                  maxLength: 120,
                  decoration: InputDecoration(
                    labelText: t("Trabalho a realizar"),
                    hintText: t("Ex.: óleo, filtros, pneus ou transmissão"),
                  ),
                  validator: (s) => s == null || s.trim().isEmpty
                      ? t("Indica o trabalho.")
                      : null,
                ),
                const SizedBox(height: 12),
                CampoData(
                  titulo: t("Data da manutenção"),
                  valor: _data,
                  enabled: !_ocupado,
                  onChanged: (d) => setState(() => _data = d),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  key: const ValueKey('criterioUtilizacao'),
                  initialValue: _medida,
                  isExpanded: true,
                  decoration: InputDecoration(
                    labelText: t("Limite de utilização"),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'nenhuma',
                      child: Text(t("Sem limite de utilização")),
                    ),
                    for (final u in [
                      widget.unidadeInicial,
                      ...UnidadeUtilizacao.values.where(
                        (u) => u != widget.unidadeInicial,
                      ),
                    ])
                      DropdownMenuItem(
                        value: u.name,
                        child: Text(
                          u == UnidadeUtilizacao.quilometros
                              ? regiaoApp.britanico
                                    ? t('Por milhas')
                                    : t("Por quilómetros")
                              : t("Por horas de utilização"),
                        ),
                      ),
                  ],
                  onChanged: _ocupado
                      ? null
                      : (s) {
                          if (s == null) {
                            return;
                          }
                          setState(() {
                            _medida = s;
                            _limite.clear();
                            _antecedencia.text = _km
                                ? textoDistanciaApp(500)
                                : '10,0';
                            _erro = null;
                          });
                        },
                ),
                if (_medida != 'nenhuma') ...[
                  const SizedBox(height: 16),
                  if (leitura != null)
                    Text(
                      t("Última leitura: {p0} {p1}", [
                        _km
                            ? formatarKmUtilizacao(leitura)
                            : formatarHorasUtilizacao(leitura.toDouble()),
                        _km ? simboloDistanciaApp : 'h',
                      ]),
                    ),
                  TextFormField(
                    key: const ValueKey('limiteManutencao'),
                    controller: _limite,
                    enabled: !_ocupado,
                    maxLength: 16,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: _km
                          ? t("Distância total para a intervenção ({p0})", [
                              simboloDistanciaApp,
                            ])
                          : t("Horas totais para a intervenção"),
                      helperText: _km
                          ? t("Ex.: aos {p0} {p1}", [
                              textoDistanciaApp(180000),
                              simboloDistanciaApp,
                            ])
                          : t("Ex.: às 1500,0 h"),
                    ),
                    validator: (s) {
                      final n = _numero(s ?? '');
                      return n == null || n <= 0
                          ? t("Introduz um limite válido, superior a zero.")
                          : null;
                    },
                  ),
                  TextFormField(
                    key: const ValueKey('antecedenciaUtilizacao'),
                    controller: _antecedencia,
                    enabled: !_ocupado,
                    maxLength: 16,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: t("Avisar na app quantos {p0} antes?", [
                        _km ? simboloDistanciaApp : 'h',
                      ]),
                    ),
                    validator: (s) => _numero(s ?? '') == null
                        ? t("Introduz a antecedência; zero avisa no limite.")
                        : null,
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  t(
                    "A data e a utilização podem ser combinadas. Os valores são definidos por ti, de acordo com o plano de manutenção do fabricante.",
                  ),
                ),
                const SizedBox(height: 12),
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
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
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
            key: const ValueKey('guardarPlanoManutencao'),
            onPressed: _ocupado ? null : _guardar,
            child: Text(_ocupado ? t("A guardar…") : t("Guardar")),
          ),
        ],
      ),
    );
  }
}
