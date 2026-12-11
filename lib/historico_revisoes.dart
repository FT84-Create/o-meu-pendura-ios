import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'utilizacao_veiculo.dart';

import 'campo_data.dart';
import 'documentos_revisao.dart';
import 'documento_guardado_page.dart';
import 'garagem_storage.dart';
import 'leitura_revisao.dart';
import 'revisao.dart';

class HistoricoRevisoesPage extends StatefulWidget {
  const HistoricoRevisoesPage({
    super.key,
    required this.veiculo,
    required this.onGuardar,
    this.documentos = const DocumentosRevisaoLocais(),
    this.escolherDocumento = escolherDocumentoRevisao,
    this.lerDocumento = extrairTextoRevisao,
  });
  final Veiculo veiculo;
  final Future<void> Function(List<Revisao>) onGuardar;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final LerDocumentoRevisao lerDocumento;

  @override
  State<HistoricoRevisoesPage> createState() => _HistoricoRevisoesPageState();
}

class _HistoricoRevisoesPageState extends State<HistoricoRevisoesPage> {
  late List<Revisao> _revisoes;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _revisoes = [...widget.veiculo.revisoes];
  }

  Future<void> _editar([Revisao? original]) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _RevisaoDialog(
          original: original,
          documentos: widget.documentos,
          escolherDocumento: widget.escolherDocumento,
          lerDocumento: widget.lerDocumento,
          onGuardar: (revisao) async {
            final novas = [..._revisoes];
            if (original == null) {
              novas.add(revisao);
            } else {
              final indice = novas.indexWhere((r) => r.id == original.id);
              if (indice < 0) throw StateError(t("Intervenção indisponível."));
              novas[indice] = revisao;
            }
            await widget.onGuardar(novas);
            if (mounted) setState(() => _revisoes = novas);
          },
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _eliminar(Revisao revisao) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      final confirmar = await showDialog<bool>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: Text(t("Eliminar intervenção?")),
            content: Text(
              t("Queres eliminar \"{p0}\" e o documento associado?", [
                revisao.titulo,
              ]),
            ),
            scrollable: true,
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(t("Cancelar")),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(t("Eliminar intervenção")),
              ),
            ],
          );
        },
      );
      if (confirmar != true || !mounted) return;
      final novas = _revisoes.where((r) => r.id != revisao.id).toList();
      await widget.onGuardar(novas);
      if (mounted) setState(() => _revisoes = novas);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível eliminar a intervenção. Tenta novamente."),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _verDocumento(AnexoRevisao anexo) => Navigator.of(context)
      .push<void>(
        MaterialPageRoute(
          builder: (_) => DocumentoGuardadoPage(
            anexo: anexo,
            documentos: widget.documentos,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final ordenadas = [..._revisoes]
      ..sort((a, b) {
        final datas = b.data.compareTo(a.data);
        return datas != 0 ? datas : b.id.compareTo(a.id);
      });
    final total = _revisoes.fold<int>(
      0,
      (soma, r) => soma + (r.valorCentimos ?? 0),
    );
    final comValor = _revisoes.any((r) => r.valorCentimos != null);
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(t("Histórico de intervenções"))),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 850),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.veiculo.nome,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${_revisoes.length} ${_revisoes.length == 1 ? 'registo' : 'registos'}'
                            '${comValor ? t(" · Total registado: {p0}", [formatarValorRevisao(total)]) : ''}',
                          ),
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: ordenadas.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: EdgeInsets.all(24),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.build_circle_outlined, size: 64),
                                  SizedBox(height: 16),
                                  Text(
                                    t("Ainda não há intervenções guardadas."),
                                  ),
                                  SizedBox(height: 8),
                                  Text(
                                    t(
                                      "Regista uma intervenção ou importa uma fatura em foto ou PDF.",
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            itemCount: ordenadas.length,
                            separatorBuilder: (_, index) =>
                                const SizedBox(height: 16),
                            itemBuilder: (context, index) {
                              final revisao = ordenadas[index];
                              return Card(
                                key: ValueKey('revisao-${revisao.id}'),
                                child: Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        formatarData(revisao.data),
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge,
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        revisao.titulo,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge,
                                      ),
                                      if (revisao.quilometros != null)
                                        Text(
                                          '${formatarDistanciaApp(revisao.quilometros!)} $simboloDistanciaApp',
                                        ),
                                      if (revisao.horas != null)
                                        Text(
                                          '${formatarHorasUtilizacao(revisao.horas!)} h',
                                        ),
                                      if (revisao.oficina.isNotEmpty)
                                        Text(revisao.oficina),
                                      if (revisao.valorCentimos != null)
                                        Text(
                                          formatarValorRevisao(
                                            revisao.valorCentimos!,
                                          ),
                                        ),
                                      if (revisao.numeroFatura.isNotEmpty)
                                        Text(
                                          t("Fatura · {p0}", [
                                            revisao.numeroFatura,
                                          ]),
                                        ),
                                      if (revisao.trabalhos.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          t("Trabalhos realizados"),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(revisao.trabalhos),
                                      ],
                                      if (revisao.materiais.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(
                                          t("Material aplicado"),
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(revisao.materiais),
                                      ],
                                      if (revisao.observacoes.isNotEmpty) ...[
                                        const SizedBox(height: 12),
                                        Text(revisao.observacoes),
                                      ],
                                      const SizedBox(height: 12),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 8,
                                        children: [
                                          if (revisao.anexo != null)
                                            OutlinedButton.icon(
                                              onPressed: _ocupado
                                                  ? null
                                                  : () => _verDocumento(
                                                      revisao.anexo!,
                                                    ),
                                              icon: const Icon(
                                                Icons.description_outlined,
                                              ),
                                              label: Text(t("Ver documento")),
                                            ),
                                          TextButton.icon(
                                            key: ValueKey(
                                              'editar-revisao-${revisao.id}',
                                            ),
                                            onPressed: _ocupado
                                                ? null
                                                : () => _editar(revisao),
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                            ),
                                            label: Text(
                                              t("Editar intervenção"),
                                            ),
                                          ),
                                          TextButton.icon(
                                            key: ValueKey(
                                              'eliminar-revisao-${revisao.id}',
                                            ),
                                            onPressed: _ocupado
                                                ? null
                                                : () => _eliminar(revisao),
                                            icon: const Icon(
                                              Icons.delete_outline,
                                            ),
                                            label: Text(t("Eliminar")),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: FilledButton.icon(
                      key: const ValueKey('novaRevisao'),
                      onPressed: _ocupado ? null : () => _editar(),
                      icon: const Icon(Icons.add),
                      label: Text(t("Nova intervenção")),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RevisaoDialog extends StatefulWidget {
  const _RevisaoDialog({
    required this.original,
    required this.documentos,
    required this.escolherDocumento,
    required this.lerDocumento,
    required this.onGuardar,
  });
  final Revisao? original;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final LerDocumentoRevisao lerDocumento;
  final Future<void> Function(Revisao) onGuardar;
  @override
  State<_RevisaoDialog> createState() => _RevisaoDialogState();
}

class _RevisaoDialogState extends State<_RevisaoDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _data;
  late final TextEditingController _km;
  late final TextEditingController _horas;
  late final TextEditingController _oficina;
  late final TextEditingController _trabalhos;
  late final TextEditingController _materiais;
  late final TextEditingController _valor;
  late final TextEditingController _fatura;
  late final TextEditingController _observacoes;
  late String _textoDocumento;
  AnexoRevisao? _anexo;
  DocumentoEscolhido? _novoDocumento;
  bool _aLer = false;
  bool _aGuardar = false;
  String? _erro;
  String? _mensagem;
  bool get _ocupado => _aLer || _aGuardar;

  @override
  void initState() {
    super.initState();
    final r = widget.original;
    _titulo = TextEditingController(text: r?.titulo ?? t("Intervenção"));
    _data = TextEditingController(text: r == null ? '' : formatarData(r.data));
    _km = TextEditingController(
      text: r?.quilometros == null ? '' : textoDistanciaApp(r!.quilometros!),
    );
    _horas = TextEditingController(
      text: r?.horas == null ? '' : formatarHorasUtilizacao(r!.horas!),
    );
    _oficina = TextEditingController(text: r?.oficina ?? '');
    _trabalhos = TextEditingController(text: r?.trabalhos ?? '');
    _materiais = TextEditingController(text: r?.materiais ?? '');
    _valor = TextEditingController(
      text: r?.valorCentimos == null
          ? ''
          : formatarValorRevisao(r!.valorCentimos!).replaceAll(' €', ''),
    );
    _fatura = TextEditingController(text: r?.numeroFatura ?? '');
    _observacoes = TextEditingController(text: r?.observacoes ?? '');
    _textoDocumento = r?.textoDocumento ?? '';
    _anexo = r?.anexo;
  }

  @override
  void dispose() {
    for (final controller in [
      _titulo,
      _data,
      _km,
      _horas,
      _oficina,
      _trabalhos,
      _materiais,
      _valor,
      _fatura,
      _observacoes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _importar() async {
    if (_ocupado) return;
    setState(() {
      _aLer = true;
      _erro = null;
      _mensagem = null;
    });
    try {
      final documento = await widget.escolherDocumento();
      if (!mounted || documento == null) return;
      if (identificarDocumento(documento.bytes) != documento.tipo) {
        throw FalhaDocumento(t("O formato do documento é inválido."));
      }
      setState(() {
        _novoDocumento = documento;
        _anexo = null;
        _textoDocumento = '';
      });
      await _ler(documento);
    } catch (erro) {
      if (mounted) {
        setState(() {
          _erro = erro is FalhaDocumento
              ? erro.mensagem
              : t(
                  "Não foi possível importar ou ler automaticamente o documento. Podes tentar novamente ou preencher os campos manualmente.",
                );
        });
      }
    } finally {
      if (mounted) setState(() => _aLer = false);
    }
  }

  Future<void> _reler() async {
    if (_ocupado) return;
    setState(() {
      _aLer = true;
      _erro = null;
      _mensagem = null;
    });
    try {
      var documento = _novoDocumento;
      if (documento == null && _anexo != null) {
        final bytes = await widget.documentos.ler(_anexo!.id);
        if (bytes == null) {
          throw FalhaDocumento(t("O documento não está disponível."));
        }
        documento = DocumentoEscolhido(
          nome: _anexo!.nome,
          bytes: bytes,
          tipo: _anexo!.tipo,
        );
      }
      if (documento != null) await _ler(documento);
    } catch (erro) {
      if (mounted) {
        setState(() {
          _erro = erro is FalhaDocumento
              ? erro.mensagem
              : t(
                  "Não foi possível ler automaticamente. Podes preencher os campos manualmente.",
                );
        });
      }
    } finally {
      if (mounted) setState(() => _aLer = false);
    }
  }

  Future<void> _ler(DocumentoEscolhido documento) async {
    final resultado = await widget.lerDocumento(documento);
    if (!mounted) return;
    final sugestoes = sugerirDadosRevisao(resultado.texto);
    void preencher(TextEditingController campo, String texto, int limite) {
      if (campo.text.trim().isEmpty && texto.isNotEmpty) {
        campo.text = texto.length > limite ? texto.substring(0, limite) : texto;
      }
    }

    preencher(
      _data,
      sugestoes.data == null ? '' : formatarData(sugestoes.data!),
      10,
    );
    preencher(
      _km,
      sugestoes.quilometros == null
          ? ''
          : textoDistanciaApp(sugestoes.quilometros!),
      12,
    );
    preencher(
      _valor,
      sugestoes.valorCentimos == null
          ? ''
          : formatarValorRevisao(sugestoes.valorCentimos!).replaceAll(' €', ''),
      20,
    );
    preencher(_oficina, sugestoes.oficina, 160);
    preencher(_fatura, sugestoes.numeroFatura, 80);
    preencher(_trabalhos, sugestoes.trabalhos, 6000);
    preencher(_materiais, sugestoes.materiais, 6000);
    setState(() {
      _textoDocumento = resultado.texto.length > 20000
          ? resultado.texto.substring(0, 20000)
          : resultado.texto;
      _mensagem =
          '${resultado.texto.trim().isEmpty ? t("Não foi detetado texto. Preenche a intervenção manualmente.") : t("Confirma os dados sugeridos antes de guardar. Os campos que já estavam preenchidos foram mantidos.")}'
          '${resultado.aviso.isEmpty ? '' : '\n${resultado.aviso}'}';
    });
  }

  Future<void> _calendario() async {
    if (_ocupado) return;
    final data = await showDatePicker(
      context: context,
      initialDate: lerDataRevisao(_data.text) ?? DateTime.now(),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: t("Data da intervenção"),
      confirmText: t("Confirmar"),
      cancelText: t("Cancelar"),
    );
    if (mounted && data != null) _data.text = formatarData(data);
  }

  Future<void> _guardar() async {
    if (_ocupado || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _aGuardar = true;
      _erro = null;
    });
    String? criado;
    var confirmado = false;
    try {
      var anexo = _anexo;
      final documento = _novoDocumento;
      if (documento != null) {
        criado = await widget.documentos.guardar(documento.bytes);
        anexo = AnexoRevisao(
          id: criado,
          nome: documento.nome,
          tipo: documento.tipo,
          tamanho: documento.bytes.length,
        );
      }
      final revisao = Revisao(
        id:
            widget.original?.id ??
            'revisao_${DateTime.now().microsecondsSinceEpoch}_'
                '${Random.secure().nextInt(0x7fffffff)}',
        titulo: _titulo.text.trim(),
        data: lerDataRevisao(_data.text)!,
        quilometros: _km.text.trim().isEmpty
            ? null
            : lerDistanciaApp(
                _km.text,
                anterior: widget.original?.quilometros,
                maximo: 999999999,
              ),
        horas: _horas.text.trim().isEmpty
            ? null
            : lerHorasUtilizacao(_horas.text),
        oficina: _oficina.text.trim(),
        trabalhos: _trabalhos.text.trim(),
        materiais: _materiais.text.trim(),
        valorCentimos: _valor.text.trim().isEmpty
            ? null
            : lerValorCentimos(_valor.text),
        numeroFatura: _fatura.text.trim(),
        observacoes: _observacoes.text.trim(),
        textoDocumento: _textoDocumento,
        anexo: anexo,
      );
      await widget.onGuardar(revisao);
      confirmado = true;
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!confirmado && criado != null) {
        await eliminarDocumentoSemInterromper(widget.documentos, criado);
      }
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível guardar a intervenção. Os dados anteriores foram mantidos. Tenta novamente.",
          );
        });
      }
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  Widget _campo(
    String chave,
    String rotulo,
    TextEditingController controller, {
    int maxLength = 160,
    int linhas = 1,
    TextInputType? teclado,
    String? Function(String?)? validar,
    Widget? sufixo,
    String? ajuda,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: ValueKey(chave),
        controller: controller,
        enabled: !_ocupado,
        minLines: linhas,
        maxLines: linhas == 1 ? 1 : linhas + 2,
        maxLength: maxLength,
        keyboardType: teclado,
        decoration: InputDecoration(
          labelText: rotulo,
          counterText: '',
          suffixIcon: sufixo,
          helperText: ajuda,
          helperMaxLines: 3,
        ),
        validator: validar,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final nomeDocumento = _novoDocumento?.nome ?? _anexo?.nome;
    return PopScope(
      canPop: !_ocupado,
      child: AlertDialog(
        title: Text(
          widget.original == null
              ? t("Nova intervenção")
              : t("Editar intervenção"),
        ),
        scrollable: true,
        content: SizedBox(
          width: 540,
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  key: const ValueKey('importarDocumentoRevisao'),
                  onPressed: _ocupado ? null : _importar,
                  icon: const Icon(Icons.upload_file_outlined),
                  label: Text(
                    nomeDocumento == null
                        ? t("Importar foto ou PDF")
                        : t("Substituir documento"),
                  ),
                ),
                if (nomeDocumento != null) ...[
                  const SizedBox(height: 8),
                  Text(nomeDocumento),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      TextButton(
                        onPressed: _ocupado ? null : _reler,
                        child: Text(t("Ler documento")),
                      ),
                      TextButton(
                        key: const ValueKey('removerDocumentoRevisao'),
                        onPressed: _ocupado
                            ? null
                            : () => setState(() {
                                _novoDocumento = null;
                                _anexo = null;
                                _textoDocumento = '';
                                _mensagem = null;
                              }),
                        child: Text(t("Remover documento")),
                      ),
                    ],
                  ),
                ],
                if (_aLer)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Column(
                      children: [
                        LinearProgressIndicator(),
                        SizedBox(height: 8),
                        Text(
                          t(
                            "A ler o documento… A primeira leitura pode demorar mais tempo.",
                          ),
                        ),
                      ],
                    ),
                  ),
                if (_mensagem != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(_mensagem!),
                  ),
                if (_erro != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      _erro!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                _campo(
                  'revisaoTitulo',
                  t("Descrição da intervenção"),
                  _titulo,
                  maxLength: 80,
                  ajuda: t("Ex.: revisão, troca de pneus ou de escovas."),
                  validar: (v) => v == null || v.trim().isEmpty
                      ? t("Preenche a descrição.")
                      : null,
                ),
                _campo(
                  'revisaoData',
                  t("Data da intervenção"),
                  _data,
                  maxLength: 10,
                  ajuda: t("dd/mm/aaaa · Confirma que é a data do serviço."),
                  validar: (v) => lerDataRevisao(v ?? '') == null
                      ? t("Introduz uma data válida.")
                      : null,
                  sufixo: IconButton(
                    onPressed: _ocupado ? null : _calendario,
                    tooltip: t("Escolher data da intervenção"),
                    icon: const Icon(Icons.calendar_month_outlined),
                  ),
                ),
                _campo(
                  'revisaoKm',
                  t("Distância ({p0}) (opcional)", [simboloDistanciaApp]),
                  _km,
                  maxLength: 24,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validar: (v) =>
                      (v ?? '').trim().isNotEmpty &&
                          lerDistanciaApp(v!, maximo: 999999999) == null
                      ? t("Introduz a distância na unidade selecionada.")
                      : null,
                ),
                _campo(
                  'revisaoOficina',
                  t("Oficina / prestador (opcional)"),
                  _oficina,
                ),
                _campo(
                  'revisaoHoras',
                  t("Horas de utilização (opcional)"),
                  _horas,
                  maxLength: 16,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validar: (v) =>
                      (v ?? '').trim().isNotEmpty &&
                          lerHorasUtilizacao(v!) == null
                      ? t("Introduz as horas com até uma casa decimal.")
                      : null,
                ),
                _campo(
                  'revisaoTrabalhos',
                  t("Trabalhos realizados (opcional)"),
                  _trabalhos,
                  maxLength: 6000,
                  linhas: 2,
                ),
                _campo(
                  'revisaoMateriais',
                  t("Material aplicado (opcional)"),
                  _materiais,
                  maxLength: 6000,
                  linhas: 2,
                ),
                _campo(
                  'revisaoValor',
                  t("Valor total em euros (opcional)"),
                  _valor,
                  maxLength: 20,
                  teclado: const TextInputType.numberWithOptions(decimal: true),
                  validar: (v) =>
                      (v ?? '').trim().isNotEmpty &&
                          lerValorCentimos(v!) == null
                      ? t("Introduz um valor válido, por exemplo 245,90.")
                      : null,
                ),
                _campo(
                  'revisaoFatura',
                  t("N.º de fatura (opcional)"),
                  _fatura,
                  maxLength: 80,
                ),
                _campo(
                  'revisaoObservacoes',
                  t("Observações (opcional)"),
                  _observacoes,
                  maxLength: 2000,
                  linhas: 2,
                ),
                if (_textoDocumento.isNotEmpty)
                  ExpansionTile(
                    title: Text(t("Texto reconhecido no documento")),
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(12),
                        child: SelectableText(_textoDocumento),
                      ),
                    ],
                  ),
                Text(
                  t(
                    "Confirma os dados com a fatura. A leitura automática pode conter erros.",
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
            key: const ValueKey('guardarRevisao'),
            onPressed: _ocupado ? null : _guardar,
            child: Text(_aGuardar ? t("A guardar…") : t("Guardar intervenção")),
          ),
        ],
      ),
    );
  }
}
