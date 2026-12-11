import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'campo_data.dart';
import 'ficheiro_relatorio.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'relatorio_veiculo.dart';
import 'relatorio_veiculo_pdf.dart';
import 'revisao.dart';
import 'servico_relatorio.dart';

enum PeriodoRelatorioVeiculo { completo, anoAtual, personalizado }

Widget preVisualizarRelatorio(RelatorioPdf relatorio) => PdfViewer.data(
  relatorio.copiarBytes(),
  sourceName: '${relatorio.nome}-${identityHashCode(relatorio)}',
  params: const PdfViewerParams(
    errorBannerBuilder: _erroPreVisualizacaoRelatorio,
  ),
);

Widget _erroPreVisualizacaoRelatorio(
  BuildContext context,
  Object erro,
  StackTrace? stackTrace,
  PdfDocumentRef documento,
) => ColoredBox(
  color: Theme.of(context).colorScheme.surface,
  child: SafeArea(
    child: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.picture_as_pdf_outlined, size: 40),
              const SizedBox(height: 16),
              Text(
                t("Não foi possível apresentar a pré-visualização."),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  "Volta ao relatório para guardar o PDF ou tentar abri-lo novamente.",
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).maybePop(),
                child: Text(
                  t("Voltar ao relatório"),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

class RelatorioVeiculoPage extends StatefulWidget {
  const RelatorioVeiculoPage({
    super.key,
    required this.veiculo,
    this.fotos = const FotosLocais(),
    this.agora,
    this.gerar,
    this.guardar = guardarRelatorioPdf,
    this.partilhar = partilharRelatorioPdf,
    this.permitirPartilha,
    this.preVisualizar = preVisualizarRelatorio,
  });
  final Veiculo veiculo;
  final ArmazenamentoFotos fotos;
  final DateTime Function()? agora;
  final GerarRelatorioVeiculo? gerar;
  final GuardarRelatorioPdf guardar;
  final PartilharRelatorioPdf partilhar;
  final bool? permitirPartilha;
  final Widget Function(RelatorioPdf) preVisualizar;

  @override
  State<RelatorioVeiculoPage> createState() => _RelatorioVeiculoPageState();
}

class _RelatorioVeiculoPageState extends State<RelatorioVeiculoPage> {
  final _form = GlobalKey<FormState>();
  final _partilhaKey = GlobalKey();
  late final TextEditingController _desde, _ate;
  PeriodoRelatorioVeiculo _periodo = PeriodoRelatorioVeiculo.completo;
  bool _despesas = true,
      _identificacao = false,
      _observacoes = false,
      _fotografia = true;
  bool _ocupado = false;
  RelatorioPdf? _pdf;
  String? _erro, _mensagem;
  DateTime get _hoje => widget.agora?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _desde = TextEditingController(
      text: formatarData(DateTime(_hoje.year, 1, 1)),
    );
    _ate = TextEditingController(text: formatarData(_hoje));
  }

  @override
  void dispose() {
    _desde.dispose();
    _ate.dispose();
    super.dispose();
  }

  void _alterar(VoidCallback atualizar) {
    setState(() {
      atualizar();
      _pdf = null;
      _erro = null;
      _mensagem = null;
    });
  }

  OpcoesRelatorioVeiculo _opcoes() => OpcoesRelatorioVeiculo(
    desde: switch (_periodo) {
      PeriodoRelatorioVeiculo.completo => null,
      PeriodoRelatorioVeiculo.anoAtual => DateTime(_hoje.year, 1, 1),
      PeriodoRelatorioVeiculo.personalizado => lerDataRevisao(_desde.text),
    },
    ate: switch (_periodo) {
      PeriodoRelatorioVeiculo.completo => null,
      PeriodoRelatorioVeiculo.anoAtual => DateTime(_hoje.year, 12, 31),
      PeriodoRelatorioVeiculo.personalizado => lerDataRevisao(_ate.text),
    },
    incluirDespesas: _despesas,
    incluirIdentificacao: _identificacao,
    incluirObservacoes: _observacoes,
    incluirFotografia: _fotografia,
  );

  Future<void> _gerar() async {
    if (_ocupado || !_form.currentState!.validate()) {
      return;
    }
    final opcoes = _opcoes();
    try {
      opcoes.validar();
    } on FormatException catch (erro) {
      setState(() => _erro = erro.message);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _pdf = null;
      _erro = null;
      _mensagem = null;
    });
    try {
      final gerar =
          widget.gerar ?? ServicoRelatorioVeiculo(fotos: widget.fotos).gerar;
      final pdf = await gerar(widget.veiculo, opcoes, _hoje);
      if (mounted) {
        setState(() {
          _pdf = pdf;
          _mensagem = t(
            "Relatório pronto. Podes pré-visualizar o PDF antes de o guardar.",
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível gerar o relatório. Tenta novamente ou escolhe um período mais curto.",
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _ver() async {
    final pdf = _pdf;
    if (_ocupado || pdf == null) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(
              title: Text(
                t("Pré-visualização do relatório"),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            body: widget.preVisualizar(pdf),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _guardar() async {
    final pdf = _pdf;
    if (_ocupado || pdf == null) {
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
      _mensagem = null;
    });
    try {
      final resultado = await widget.guardar(pdf.nome, pdf.bytes);
      if (mounted) {
        setState(
          () => _mensagem = switch (resultado) {
            ResultadoGuardarRelatorio.guardado => t(
              "Relatório guardado no local escolhido.",
            ),
            ResultadoGuardarRelatorio.cancelado => t("Gravação cancelada."),
            ResultadoGuardarRelatorio.transferenciaIniciada => t(
              "Transferência do PDF iniciada. Confirma o ficheiro na pasta de transferências do navegador.",
            ),
          },
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível guardar o PDF. Podes tentar novamente.",
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _partilhar() async {
    final pdf = _pdf;
    if (_ocupado || pdf == null) {
      return;
    }
    final caixa = _partilhaKey.currentContext?.findRenderObject();
    final origem = caixa is RenderBox
        ? caixa.localToGlobal(Offset.zero) & caixa.size
        : const Rect.fromLTWH(0, 0, 1, 1);
    setState(() {
      _ocupado = true;
      _erro = null;
      _mensagem = null;
    });
    try {
      final concluido = await widget.partilhar(pdf.nome, pdf.bytes, origem);
      if (mounted) {
        setState(
          () => _mensagem = concluido
              ? t("Opções de partilha abertas.")
              : t("Partilha cancelada ou não concluída."),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível abrir a partilha. Podes guardar o PDF e enviá-lo depois.",
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _escolherData(TextEditingController controller) async {
    final data = await showDatePicker(
      context: context,
      initialDate: lerDataRevisao(controller.text) ?? _hoje,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      cancelText: t("Cancelar"),
      confirmText: t("Confirmar"),
    );
    if (data != null && mounted) {
      _alterar(() => controller.text = formatarData(data));
    }
  }

  Widget _campoData(
    String chave,
    String titulo,
    TextEditingController controller,
  ) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: TextFormField(
      key: ValueKey(chave),
      controller: controller,
      enabled: !_ocupado,
      keyboardType: TextInputType.datetime,
      decoration: InputDecoration(
        labelText: titulo,
        hintText: 'dd/mm/aaaa',
        suffixIcon: IconButton(
          tooltip: t("Escolher {p0}", [titulo]),
          onPressed: _ocupado ? null : () => _escolherData(controller),
          icon: const Icon(Icons.calendar_month_outlined),
        ),
      ),
      onChanged: (_) => _alterar(() {}),
      validator: (valor) => valor == null || lerDataRevisao(valor) == null
          ? t("Indica uma data válida: dd/mm/aaaa.")
          : null,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final partilha = widget.permitirPartilha ?? podePartilharRelatorio;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            t("Relatório do veículo"),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      widget.veiculo.nome,
                      style: tema.textTheme.headlineSmall,
                    ),
                    if (widget.veiculo.matricula.isNotEmpty)
                      Text(widget.veiculo.matricula),
                    const SizedBox(height: 8),
                    Text(
                      t(
                        "Prepara um PDF com as intervenções, os materiais e as leituras registadas no veículo.",
                      ),
                    ),
                    const SizedBox(height: 20),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _form,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DropdownButtonFormField<PeriodoRelatorioVeiculo>(
                                key: const ValueKey('periodoRelatorio'),
                                initialValue: _periodo,
                                isExpanded: true,
                                itemHeight: null,
                                decoration: InputDecoration(
                                  labelText: t("Período dos registos"),
                                ),
                                items: [
                                  DropdownMenuItem(
                                    value: PeriodoRelatorioVeiculo.completo,
                                    child: Text(t("Todo o histórico")),
                                  ),
                                  DropdownMenuItem(
                                    value: PeriodoRelatorioVeiculo.anoAtual,
                                    child: Text(t("Este ano")),
                                  ),
                                  DropdownMenuItem(
                                    value:
                                        PeriodoRelatorioVeiculo.personalizado,
                                    child: Text(t("Escolher datas")),
                                  ),
                                ],
                                onChanged: _ocupado
                                    ? null
                                    : (valor) {
                                        if (valor != null) {
                                          _alterar(() => _periodo = valor);
                                        }
                                      },
                              ),
                              if (_periodo ==
                                  PeriodoRelatorioVeiculo.personalizado) ...[
                                _campoData(
                                  'desdeRelatorio',
                                  t("Data inicial"),
                                  _desde,
                                ),
                                _campoData(
                                  'ateRelatorio',
                                  t("Data final"),
                                  _ate,
                                ),
                              ],
                              const SizedBox(height: 12),
                              SwitchListTile(
                                key: const ValueKey('despesasRelatorio'),
                                contentPadding: EdgeInsets.zero,
                                value: _despesas,
                                title: Text(t("Incluir despesas")),
                                subtitle: Text(
                                  t(
                                    "Valores das intervenções e despesas adicionais.",
                                  ),
                                ),
                                onChanged: _ocupado
                                    ? null
                                    : (v) => _alterar(() => _despesas = v),
                              ),
                              SwitchListTile(
                                key: const ValueKey('identificacaoRelatorio'),
                                contentPadding: EdgeInsets.zero,
                                value: _identificacao,
                                title: Text(t("Incluir VIN / identificação")),
                                onChanged: _ocupado
                                    ? null
                                    : (v) => _alterar(() => _identificacao = v),
                              ),
                              SwitchListTile(
                                key: const ValueKey('observacoesRelatorio'),
                                contentPadding: EdgeInsets.zero,
                                value: _observacoes,
                                title: Text(t("Incluir observações")),
                                onChanged: _ocupado
                                    ? null
                                    : (v) => _alterar(() => _observacoes = v),
                              ),
                              if (widget.veiculo.fotoId.isNotEmpty)
                                SwitchListTile(
                                  key: const ValueKey('fotografiaRelatorio'),
                                  contentPadding: EdgeInsets.zero,
                                  value: _fotografia,
                                  title: Text(t("Incluir fotografia")),
                                  onChanged: _ocupado
                                      ? null
                                      : (v) => _alterar(() => _fotografia = v),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_ocupado)
                      LinearProgressIndicator(
                        semanticsLabel: t("A preparar o relatório"),
                      ),
                    if (_erro != null)
                      Text(
                        _erro!,
                        key: const ValueKey('erroRelatorio'),
                        style: TextStyle(color: tema.colorScheme.error),
                      ),
                    if (_mensagem != null)
                      Text(
                        _mensagem!,
                        key: const ValueKey('mensagemRelatorio'),
                      ),
                    if (_pdf != null) ...[
                      const SizedBox(height: 16),
                      Text(_pdf!.nome),
                      const SizedBox(height: 8),
                      Text(
                        t(
                          "Ao alterar as opções, gera um novo PDF antes de o guardar.",
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Center(
            heightFactor: 1,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  key: const ValueKey('gerarRelatorio'),
                  onPressed: _ocupado ? null : _gerar,
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(
                    _pdf == null ? t("Gerar PDF") : t("Gerar novamente"),
                  ),
                ),
                if (_pdf != null) ...[
                  OutlinedButton(
                    key: const ValueKey('verRelatorio'),
                    onPressed: _ocupado ? null : _ver,
                    child: Text(t("Ver PDF")),
                  ),
                  OutlinedButton(
                    key: const ValueKey('guardarRelatorio'),
                    onPressed: _ocupado ? null : _guardar,
                    child: Text(t("Guardar")),
                  ),
                  if (partilha)
                    OutlinedButton(
                      key: _partilhaKey,
                      onPressed: _ocupado ? null : _partilhar,
                      child: Text(t("Partilhar")),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
