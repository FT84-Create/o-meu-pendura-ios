import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'copia_seguranca.dart';
import 'ficheiros_copia.dart';
import 'garagem_storage.dart';

class CopiasSegurancaPage extends StatefulWidget {
  const CopiasSegurancaPage({
    super.key,
    required this.veiculos,
    required this.servico,
    required this.onGuardar,
    this.garagemDisponivel = true,
    this.somenteExportar = false,
    this.escolherCopia = escolherFicheiroCopia,
    this.guardarFicheiro = guardarFicheiroCopia,
    this.lerCopia = verificarFicheiroCopia,
    this.agora,
  });

  final List<Veiculo> veiculos;
  final ServicoCopiasSeguranca servico;
  final Future<void> Function(List<Veiculo>) onGuardar;
  final bool garagemDisponivel;
  final bool somenteExportar;
  final EscolherCopiaSeguranca escolherCopia;
  final GuardarFicheiroCopia guardarFicheiro;
  final LerCopiaSeguranca lerCopia;
  final DateTime Function()? agora;

  @override
  State<CopiasSegurancaPage> createState() => _CopiasSegurancaPageState();
}

class _CopiasSegurancaPageState extends State<CopiasSegurancaPage> {
  late List<Veiculo> _veiculos;
  late bool _garagemDisponivel;
  CopiaSeguranca? _copia;
  String _nome = '';
  bool _ocupado = false;
  String? _erro;
  String? _mensagem;
  String _estado = '';

  @override
  void initState() {
    super.initState();
    _veiculos = List.of(widget.veiculos);
    _garagemDisponivel = widget.garagemDisponivel;
  }

  void _iniciar(String estado) {
    setState(() {
      _ocupado = true;
      _estado = estado;
      _erro = null;
      _mensagem = null;
    });
  }

  void _falha(Object erro, String alternativa) {
    if (mounted) {
      setState(() {
        _erro = erro is FalhaCopiaSeguranca ? erro.mensagem : alternativa;
      });
    }
  }

  Future<void> _exportar() async {
    if (_ocupado || !_garagemDisponivel) return;
    _iniciar(t("A preparar a cópia…"));
    try {
      final agora = widget.agora?.call() ?? DateTime.now();
      final bytes = await widget.servico.exportar(_veiculos, agora: agora);
      if (!mounted) return;
      setState(() => _estado = t("A guardar o ficheiro…"));
      String dois(int valor) => valor.toString().padLeft(2, '0');
      final data = '${agora.year}-${dois(agora.month)}-${dois(agora.day)}';
      final hora =
          '${dois(agora.hour)}${dois(agora.minute)}${dois(agora.second)}';
      final resultado = await widget.guardarFicheiro(
        'o_meu_pendura_${data}_$hora.pendura.json',
        bytes,
      );
      if (mounted) {
        setState(() {
          _mensagem = switch (resultado) {
            ResultadoGuardarCopia.guardado => t(
              "Cópia exportada. Confirma o ficheiro no local escolhido ou na pasta de transferências.",
            ),
            ResultadoGuardarCopia.cancelado => t("Exportação cancelada."),
            ResultadoGuardarCopia.transferenciaIniciada => t(
              "Transferência da cópia iniciada. Confirma o ficheiro na pasta de transferências do navegador.",
            ),
          };
        });
      }
    } catch (erro) {
      _falha(erro, t("Não foi possível exportar a cópia. Tenta novamente."));
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _escolher() async {
    if (widget.somenteExportar) return;
    if (_ocupado) return;
    _iniciar(t("A verificar a cópia…"));
    setState(() {
      _copia = null;
      _nome = '';
    });
    try {
      final ficheiro = await widget.escolherCopia();
      if (ficheiro == null || !mounted) return;
      final copia = await widget.lerCopia(ficheiro.bytes);
      if (mounted) {
        setState(() {
          _copia = copia;
          _nome = ficheiro.nome;
        });
      }
    } catch (erro) {
      _falha(
        erro,
        t("Não foi possível abrir a cópia. A garagem atual foi mantida."),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  Future<void> _restaurar() async {
    if (widget.somenteExportar) return;
    final copia = _copia;
    if (_ocupado || copia == null) return;
    _iniciar('');
    try {
      widget.servico.validarQuantidadeVeiculos(copia.veiculos.length);
      final confirmado = await showDialog<bool>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(t("Substituir a garagem atual?")),
          scrollable: true,
          content: Text(
            t(
              "A garagem atual{p0} será substituída pela cópia \"{p1}\" ({p2} veículos). Os registos e ficheiros atuais serão substituídos pelos da cópia.{p3}",
              [
                _garagemDisponivel ? ' (${_veiculos.length} veículos)' : '',
                _nome,
                copia.veiculos.length,
                copia.veiculos.isEmpty
                    ? t(
                        "\n\nEsta cópia está vazia. O restauro deixará a garagem sem veículos.",
                      )
                    : '',
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: Text(t("Cancelar")),
            ),
            FilledButton(
              key: const ValueKey('confirmarRestauro'),
              onPressed: () => Navigator.pop(dialogContext, true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              child: Text(t("Substituir e restaurar")),
            ),
          ],
        ),
      );
      if (confirmado != true || !mounted) return;
      setState(() => _estado = t("A restaurar veículos e ficheiros…"));
      final restaurados = await widget.servico.restaurar(
        copia,
        guardar: widget.onGuardar,
      );
      if (mounted) {
        setState(() {
          _veiculos = restaurados;
          _garagemDisponivel = true;
          _copia = null;
          _nome = '';
          _mensagem = t("Garagem restaurada com sucesso.");
        });
      }
    } catch (erro) {
      _falha(
        erro,
        t(
          "Não foi possível restaurar a cópia. A garagem anterior foi mantida. Tenta novamente.",
        ),
      );
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final copia = _copia;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(t("Cópia de segurança"))),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      t("Leva a tua garagem contigo"),
                      style: tema.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t(
                        "Guarda os veículos, prazos, fotografias, intervenções e faturas num único ficheiro. Podes usá-lo para recuperar a garagem ou transferi-la para outro dispositivo.",
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t(
                        "Guarda o ficheiro num local de confiança. As preferências de aspeto mantêm-se neste dispositivo.",
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              t("Criar uma cópia"),
                              style: tema.textTheme.titleLarge,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _garagemDisponivel
                                  ? t("Veículos na garagem atual: {p0}", [
                                      _veiculos.length,
                                    ])
                                  : t(
                                      "Não foi possível ler a garagem atual. Podes restaurar uma cópia válida.",
                                    ),
                            ),
                            const SizedBox(height: 16),
                            FilledButton.icon(
                              key: const ValueKey('exportarCopia'),
                              onPressed: _ocupado || !_garagemDisponivel
                                  ? null
                                  : _exportar,
                              icon: const Icon(Icons.download_outlined),
                              label: Text(t("Exportar cópia de segurança")),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (!widget.somenteExportar) const SizedBox(height: 20),
                    if (!widget.somenteExportar)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                t("Restaurar uma cópia"),
                                style: tema.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                t(
                                  "Escolhe um ficheiro .pendura.json para verificar o conteúdo antes de restaurar. A garagem atual só é substituída depois de confirmares.",
                                ),
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                key: const ValueKey('escolherCopia'),
                                onPressed: _ocupado ? null : _escolher,
                                icon: const Icon(Icons.upload_file_outlined),
                                label: Text(t("Escolher cópia")),
                              ),
                              if (copia != null) ...[
                                const SizedBox(height: 20),
                                Text(_nome, style: tema.textTheme.titleMedium),
                                const SizedBox(height: 8),
                                Text(
                                  t("Criada em {p0}", [
                                    formatarData(copia.criadoEm.toLocal()),
                                  ]),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    Chip(
                                      label: Text(
                                        t("Veículos: {p0}", [
                                          copia.veiculos.length,
                                        ]),
                                      ),
                                    ),
                                    Chip(
                                      label: Text(
                                        t("Intervenções: {p0}", [
                                          copia.numeroIntervencoes,
                                        ]),
                                      ),
                                    ),
                                    if (copia.numeroManutencoesPlaneadas > 0)
                                      Chip(
                                        label: Text(
                                          t("Manutenções planeadas: {p0}", [
                                            copia.numeroManutencoesPlaneadas,
                                          ]),
                                        ),
                                      ),
                                    if (copia.numeroDespesas > 0)
                                      Chip(
                                        label: Text(
                                          t("Despesas adicionais: {p0}", [
                                            copia.numeroDespesas,
                                          ]),
                                        ),
                                      ),
                                    if (copia.numeroAbastecimentos > 0)
                                      Chip(
                                        label: Text(
                                          t("Energia: {p0}", [
                                            copia.numeroAbastecimentos,
                                          ]),
                                        ),
                                      ),
                                    if (copia.numeroDocumentosNaPasta > 0)
                                      Chip(
                                        label: Text(
                                          t("Na pasta de documentos: {p0}", [
                                            copia.numeroDocumentosNaPasta,
                                          ]),
                                        ),
                                      ),
                                    Chip(
                                      label: Text(
                                        t("Fotografias: {p0}", [
                                          copia.fotografias.length,
                                        ]),
                                      ),
                                    ),
                                    Chip(
                                      label: Text(
                                        t("Documentos: {p0}", [
                                          copia.documentos.length,
                                        ]),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                for (final veiculo in copia.veiculos.take(10))
                                  Padding(
                                    padding: const EdgeInsets.only(top: 8),
                                    child: Text(
                                      veiculo.matricula.isEmpty
                                          ? veiculo.nome
                                          : '${veiculo.nome} · ${veiculo.matricula}',
                                    ),
                                  ),
                                if (copia.veiculos.length > 10)
                                  Text(
                                    t("E mais {p0} veículos.", [
                                      copia.veiculos.length - 10,
                                    ]),
                                  ),
                                const SizedBox(height: 16),
                                FilledButton.icon(
                                  key: const ValueKey('restaurarCopia'),
                                  onPressed: _ocupado ? null : _restaurar,
                                  icon: const Icon(Icons.restore_outlined),
                                  label: Text(t("Restaurar esta cópia")),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    if (_ocupado && _estado.isNotEmpty) ...[
                      const SizedBox(height: 20),
                      LinearProgressIndicator(semanticsLabel: _estado),
                      const SizedBox(height: 8),
                      Text(_estado),
                    ],
                    if (_erro != null || _mensagem != null) ...[
                      const SizedBox(height: 20),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          _erro ?? _mensagem!,
                          style: TextStyle(
                            color: _erro == null
                                ? tema.colorScheme.onSurface
                                : tema.colorScheme.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
