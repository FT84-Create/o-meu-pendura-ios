import 'idiomas_app.dart';

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'documento_guardado_page.dart';
import 'documento_veiculo.dart';
import 'documentos_revisao.dart';
import 'garagem_storage.dart';
import 'revisao.dart';

class PastaDocumentosPage extends StatefulWidget {
  const PastaDocumentosPage({
    super.key,
    required this.veiculo,
    required this.onGuardar,
    this.documentos = const DocumentosRevisaoLocais(),
    this.escolherDocumento = escolherDocumentoRevisao,
    this.agora,
  });

  final Veiculo veiculo;
  final Future<void> Function(List<DocumentoVeiculo>) onGuardar;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final DateTime Function()? agora;

  @override
  State<PastaDocumentosPage> createState() => _PastaDocumentosPageState();
}

class _PastaDocumentosPageState extends State<PastaDocumentosPage> {
  late List<DocumentoVeiculo> _documentos;
  CategoriaDocumentoVeiculo? _categoria;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _documentos = [...widget.veiculo.documentos];
  }

  void _mensagem(String mensagem) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    }
  }

  Future<void> _editar([DocumentoVeiculo? original]) async {
    if (_ocupado) {
      return;
    }
    if (original == null && _documentos.length >= limiteDocumentosPorVeiculo) {
      _mensagem(t("Já tens 200 documentos neste veículo."));
      return;
    }
    setState(() => _ocupado = true);
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _DocumentoVeiculoDialog(
          original: original,
          documentos: widget.documentos,
          escolherDocumento: widget.escolherDocumento,
          hoje: widget.agora?.call() ?? DateTime.now(),
          onGuardar: (documento) async {
            final atualizados = [..._documentos];
            if (original == null) {
              atualizados.add(documento);
            } else {
              final indice = atualizados.indexWhere((d) => d.id == original.id);
              if (indice < 0) {
                throw StateError(t("Documento indisponível."));
              }
              atualizados[indice] = documento;
            }
            await widget.onGuardar(atualizados);
            if (mounted) {
              setState(() {
                _documentos = atualizados;
                // O documento guardado fica visível mesmo se mudar de categoria.
                _categoria = null;
              });
            }
          },
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _abrir(DocumentoVeiculo documento) async {
    if (_ocupado) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => DocumentoGuardadoPage(
            anexo: documento.ficheiro,
            documentos: widget.documentos,
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _eliminar(DocumentoVeiculo documento) async {
    if (_ocupado) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(t("Eliminar documento?")),
          content: Text(
            t("Queres eliminar \"{p0}\" da pasta deste veículo?", [
              documento.titulo,
            ]),
          ),
          scrollable: true,
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(t("Cancelar")),
            ),
            FilledButton(
              key: const ValueKey('confirmarEliminarDocumento'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(t("Eliminar documento")),
            ),
          ],
        ),
      );
      if (confirmado != true || !mounted) {
        return;
      }
      final atualizados = _documentos
          .where((d) => d.id != documento.id)
          .toList();
      await widget.onGuardar(atualizados);
      if (mounted) {
        setState(() => _documentos = atualizados);
      }
    } catch (_) {
      _mensagem(t("Não foi possível eliminar o documento. Tenta novamente."));
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final visiveis =
        _documentos
            .where((d) => _categoria == null || d.categoria == _categoria)
            .toList()
          ..sort((a, b) {
            final categoria = a.categoria.index.compareTo(b.categoria.index);
            return categoria != 0
                ? categoria
                : a.titulo.toLowerCase().compareTo(b.titulo.toLowerCase());
          });
    final hoje = widget.agora?.call() ?? DateTime.now();
    final tema = Theme.of(context);
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(t("Pasta de documentos"))),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.all(20),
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
                      "Apólices, comprovativos de inspeção e outros documentos, sempre à mão.",
                    ),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<CategoriaDocumentoVeiculo>(
                    key: ValueKey(
                      'filtroDocumentos-${_categoria?.name ?? 'todas'}',
                    ),
                    initialValue: _categoria,
                    isExpanded: true,
                    decoration: InputDecoration(labelText: t("Categoria")),
                    items: [
                      DropdownMenuItem<CategoriaDocumentoVeiculo>(
                        value: null,
                        child: Text(t("Todas as categorias")),
                      ),
                      for (final categoria in CategoriaDocumentoVeiculo.values)
                        DropdownMenuItem(
                          value: categoria,
                          child: Text(categoria.rotulo),
                        ),
                    ],
                    onChanged: _ocupado
                        ? null
                        : (valor) => setState(() => _categoria = valor),
                  ),
                  const SizedBox(height: 20),
                  if (visiveis.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Text(
                        _documentos.isEmpty
                            ? t("Ainda não há documentos nesta pasta.")
                            : t("Não há documentos nesta categoria."),
                      ),
                    ),
                  for (final documento in visiveis)
                    Card(
                      key: ValueKey('documento-${documento.id}'),
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  documento.ficheiro.tipo ==
                                          TipoDocumentoRevisao.pdf
                                      ? Icons.picture_as_pdf_outlined
                                      : Icons.image_outlined,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    documento.titulo,
                                    style: tema.textTheme.titleMedium,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              documento.categoria.rotulo,
                              style: tema.textTheme.labelLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(documento.ficheiro.nome),
                            Text(
                              '${(documento.ficheiro.tamanho / 1024).ceil()} KB',
                              style: tema.textTheme.bodySmall,
                            ),
                            if (documento.validade != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                documento.expiradoEm(hoje)
                                    ? t("Validade terminada em {p0}", [
                                        formatarData(documento.validade!),
                                      ])
                                    : t("Válido até {p0}", [
                                        formatarData(documento.validade!),
                                      ]),
                                style: documento.expiradoEm(hoje)
                                    ? TextStyle(color: tema.colorScheme.error)
                                    : null,
                              ),
                            ],
                            if (documento.observacoes.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(documento.observacoes),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: ValueKey(
                                    'abrirDocumento-${documento.id}',
                                  ),
                                  onPressed: _ocupado
                                      ? null
                                      : () => _abrir(documento),
                                  icon: const Icon(Icons.open_in_new),
                                  label: Text(t("Abrir")),
                                ),
                                TextButton(
                                  key: ValueKey(
                                    'editarDocumento-${documento.id}',
                                  ),
                                  onPressed: _ocupado
                                      ? null
                                      : () => _editar(documento),
                                  child: Text(t("Editar")),
                                ),
                                TextButton(
                                  key: ValueKey(
                                    'eliminarDocumento-${documento.id}',
                                  ),
                                  onPressed: _ocupado
                                      ? null
                                      : () => _eliminar(documento),
                                  child: Text(t("Eliminar")),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.all(16),
          child: Center(
            heightFactor: 1,
            child: FilledButton.icon(
              key: const ValueKey('adicionarDocumentoVeiculo'),
              onPressed: _ocupado ? null : () => _editar(),
              icon: const Icon(Icons.add),
              label: Text(t("Adicionar documento")),
            ),
          ),
        ),
      ),
    );
  }
}

class _DocumentoVeiculoDialog extends StatefulWidget {
  const _DocumentoVeiculoDialog({
    required this.original,
    required this.documentos,
    required this.escolherDocumento,
    required this.onGuardar,
    required this.hoje,
  });
  final DocumentoVeiculo? original;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final Future<void> Function(DocumentoVeiculo) onGuardar;
  final DateTime hoje;

  @override
  State<_DocumentoVeiculoDialog> createState() =>
      _DocumentoVeiculoDialogState();
}

class _DocumentoVeiculoDialogState extends State<_DocumentoVeiculoDialog> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _titulo;
  late final TextEditingController _validade;
  late final TextEditingController _observacoes;
  late CategoriaDocumentoVeiculo _categoria;
  DocumentoEscolhido? _novo;
  bool _ocupado = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    final original = widget.original;
    _titulo = TextEditingController(text: original?.titulo ?? '');
    _validade = TextEditingController(
      text: original?.validade == null ? '' : formatarData(original!.validade!),
    );
    _observacoes = TextEditingController(text: original?.observacoes ?? '');
    _categoria = original?.categoria ?? CategoriaDocumentoVeiculo.outros;
  }

  @override
  void dispose() {
    _titulo.dispose();
    _validade.dispose();
    _observacoes.dispose();
    super.dispose();
  }

  Future<void> _escolher() async {
    if (_ocupado) {
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      final escolhido = await widget.escolherDocumento();
      if (escolhido == null || !mounted) {
        return;
      }
      if (identificarDocumento(escolhido.bytes) != escolhido.tipo ||
          escolhido.nome.trim().isEmpty ||
          escolhido.nome.length > 255) {
        throw FalhaDocumento(t("O ficheiro escolhido é inválido."));
      }
      setState(() {
        _novo = escolhido;
        if (_titulo.text.trim().isEmpty) {
          final nome = escolhido.nome.replaceFirst(RegExp(r'\.[^.]+$'), '');
          _titulo.text = nome.length > 160 ? nome.substring(0, 160) : nome;
        }
      });
    } catch (erro) {
      if (mounted) {
        setState(
          () => _erro = erro is FalhaDocumento
              ? erro.mensagem
              : t("Não foi possível escolher o documento. Tenta novamente."),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Future<void> _escolherValidade() async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: lerDataRevisao(_validade.text) ?? widget.hoje,
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: t("Validade do documento"),
      cancelText: t("Cancelar"),
      confirmText: t("Confirmar"),
    );
    if (mounted && escolhida != null) {
      _validade.text = formatarData(escolhida);
    }
  }

  Future<void> _guardar() async {
    if (_ocupado) {
      return;
    }
    final formularioValido = _form.currentState!.validate();
    if (_novo == null && widget.original == null) {
      setState(
        () => _erro = t("Escolhe um documento PDF ou uma fotografia JPG/PNG."),
      );
      return;
    }
    if (!formularioValido) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    String? criado;
    var confirmado = false;
    try {
      var ficheiro = widget.original?.ficheiro;
      final novo = _novo;
      if (novo != null) {
        criado = await widget.documentos.guardar(novo.bytes);
        ficheiro = AnexoRevisao(
          id: criado,
          nome: novo.nome,
          tipo: novo.tipo,
          tamanho: novo.bytes.length,
        );
      }
      final documento = DocumentoVeiculo.fromJson(
        DocumentoVeiculo(
          id:
              widget.original?.id ??
              'pasta_${DateTime.now().microsecondsSinceEpoch}_${Random.secure().nextInt(0x7fffffff)}',
          titulo: _titulo.text.trim(),
          categoria: _categoria,
          ficheiro: ficheiro!,
          validade: _validade.text.trim().isEmpty
              ? null
              : lerDataRevisao(_validade.text),
          observacoes: _observacoes.text.trim(),
        ).toJson(),
      );
      await widget.onGuardar(documento);
      confirmado = true;
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (!confirmado && criado != null) {
        await eliminarDocumentoSemInterromper(widget.documentos, criado);
      }
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível guardar o documento. Os dados anteriores foram mantidos. Tenta novamente.",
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
  Widget build(BuildContext context) {
    final nomeFicheiro = _novo?.nome ?? widget.original?.ficheiro.nome;
    return PopScope(
      canPop: !_ocupado,
      child: AlertDialog(
        title: Text(
          widget.original == null
              ? t("Adicionar documento")
              : t("Editar documento"),
        ),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(t("PDF, JPG ou PNG · Até 10 MB por ficheiro")),
                const SizedBox(height: 8),
                if (nomeFicheiro != null) Text(nomeFicheiro),
                OutlinedButton.icon(
                  key: const ValueKey('escolherDocumentoVeiculo'),
                  onPressed: _ocupado ? null : _escolher,
                  icon: const Icon(Icons.attach_file),
                  label: Text(
                    nomeFicheiro == null
                        ? t("Escolher ficheiro")
                        : t("Substituir ficheiro"),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('tituloDocumentoVeiculo'),
                  controller: _titulo,
                  enabled: !_ocupado,
                  maxLength: 160,
                  decoration: InputDecoration(
                    labelText: t("Nome do documento"),
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? t("Indica o nome do documento.")
                      : null,
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<CategoriaDocumentoVeiculo>(
                  key: const ValueKey('categoriaDocumentoVeiculo'),
                  initialValue: _categoria,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: t("Categoria")),
                  items: [
                    for (final c in CategoriaDocumentoVeiculo.values)
                      DropdownMenuItem(value: c, child: Text(c.rotulo)),
                  ],
                  onChanged: _ocupado
                      ? null
                      : (c) {
                          if (c != null) {
                            setState(() => _categoria = c);
                          }
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('validadeDocumentoVeiculo'),
                  controller: _validade,
                  enabled: !_ocupado,
                  keyboardType: TextInputType.datetime,
                  decoration: InputDecoration(
                    labelText: t("Validade (opcional)"),
                    hintText: 'dd/mm/aaaa',
                    suffixIcon: IconButton(
                      tooltip: t("Escolher validade"),
                      onPressed: _ocupado ? null : _escolherValidade,
                      icon: const Icon(Icons.calendar_month_outlined),
                    ),
                  ),
                  validator: (v) =>
                      v != null &&
                          v.trim().isNotEmpty &&
                          lerDataRevisao(v) == null
                      ? t("Indica uma data válida: dd/mm/aaaa.")
                      : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('observacoesDocumentoVeiculo'),
                  controller: _observacoes,
                  enabled: !_ocupado,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 4000,
                  decoration: InputDecoration(
                    labelText: t("Observações (opcional)"),
                  ),
                ),
                if (_erro != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _erro!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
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
            key: const ValueKey('guardarDocumentoVeiculo'),
            onPressed: _ocupado ? null : _guardar,
            child: Text(_ocupado ? t("A guardar…") : t("Guardar")),
          ),
        ],
      ),
    );
  }
}
