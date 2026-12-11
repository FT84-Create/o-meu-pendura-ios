import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'aparencia.dart';
import 'cenario_inicio.dart';
import 'icone_app.dart';
import 'regiao_app.dart';

class PersonalizarAspetoDialog extends StatefulWidget {
  const PersonalizarAspetoDialog({
    super.key,
    required this.preferencias,
    required this.onGuardar,
    this.falhouCarregamento = false,
  });

  final PreferenciasVisuais preferencias;
  final Future<void> Function(PreferenciasVisuais) onGuardar;
  final bool falhouCarregamento;

  @override
  State<PersonalizarAspetoDialog> createState() =>
      _PersonalizarAspetoDialogState();
}

class _PersonalizarAspetoDialogState extends State<PersonalizarAspetoDialog> {
  late PreferenciasVisuais _rascunho;
  late final TextEditingController _nome;
  bool _aGuardar = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _rascunho = widget.preferencias;
    _nome = TextEditingController(text: _rascunho.nomeGaragem);
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_aGuardar) return;
    FocusScope.of(context).unfocus();
    final nome = _nome.text.trim();
    final preferencias = _rascunho.copyWith(
      nomeGaragem: nome.isEmpty ? PreferenciasVisuais.nomeInicial : nome,
    );
    setState(() {
      _aGuardar = true;
      _erro = null;
    });
    try {
      await widget.onGuardar(preferencias);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t("Não foi possível guardar o aspeto. Tenta novamente.");
        });
      }
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  void _repor() {
    setState(() {
      _rascunho = const PreferenciasVisuais().copyWith(
        idioma: _rascunho.idioma,
        unidades: _rascunho.unidades,
      );
      _nome.text = PreferenciasVisuais.nomeInicial;
      _erro = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final brilho = switch (_rascunho.modo) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => MediaQuery.platformBrightnessOf(context),
    };
    final temaExemplo = criarTema(_rascunho, brilho);
    final coresExemplo = temaExemplo.colorScheme;

    return PopScope(
      canPop: !_aGuardar,
      child: AlertDialog(
        title: Text(t("Personalizar aspeto")),
        scrollable: true,
        content: SizedBox(
          width: 440,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<IdiomaApp>(
                key: const ValueKey('idiomaApp'),
                isExpanded: true,
                initialValue: _rascunho.idioma,
                decoration: InputDecoration(labelText: t("Idioma da app")),
                items: [
                  for (final idioma in IdiomaApp.values)
                    DropdownMenuItem(
                      value: idioma,
                      child: Text(
                        idioma.nome,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: _aGuardar
                    ? null
                    : (valor) {
                        if (valor != null) {
                          setState(
                            () => _rascunho = _rascunho.copyWith(idioma: valor),
                          );
                        }
                      },
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<SistemaUnidadesApp>(
                key: const ValueKey('unidadesApp'),
                isExpanded: true,
                initialValue: _rascunho.unidades,
                decoration: InputDecoration(
                  labelText: t("Unidades de distância e consumo"),
                ),
                items: [
                  DropdownMenuItem(
                    value: SistemaUnidadesApp.metrico,
                    child: Text(
                      t("Métrico · km e L/100 km"),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  DropdownMenuItem(
                    value: SistemaUnidadesApp.britanico,
                    child: Text(
                      t("Reino Unido · milhas e MPG (UK)"),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: _aGuardar
                    ? null
                    : (valor) {
                        if (valor != null) {
                          setState(
                            () =>
                                _rascunho = _rascunho.copyWith(unidades: valor),
                          );
                        }
                      },
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  "A escolha das unidades é independente do idioma. No perfil britânico, os abastecimentos são registados em litros. Os valores monetários mantêm-se em euros.",
                ),
              ),
              const SizedBox(height: 24),
              Text(
                t(
                  "A tua garagem, à tua maneira. Experimenta e aplica quando estiver como gostas.",
                ),
              ),
              if (widget.falhouCarregamento) ...[
                const SizedBox(height: 12),
                Text(
                  t(
                    "Não foi possível ler o aspeto guardado. Estás a usar o aspeto inicial.",
                  ),
                ),
              ],
              const SizedBox(height: 24),
              Text(
                t("Imagem de entrada"),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Text(t("Escolhe o veículo que te dá as boas-vindas.")),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: ImagemCenario(
                    cenario: _rascunho.cenarioInicio,
                    miniatura: true,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cenario in CenarioInicio.values)
                    ChoiceChip(
                      key: ValueKey('cenario-${cenario.name}'),
                      avatar: Icon(cenario.icone, size: 18),
                      label: Text(cenario.rotulo),
                      selected: _rascunho.cenarioInicio == cenario,
                      onSelected: _aGuardar
                          ? null
                          : (_) => setState(() {
                              _rascunho = _rascunho.copyWith(
                                cenarioInicio: cenario,
                              );
                            }),
                    ),
                ],
              ),
              SwitchListTile.adaptive(
                key: const ValueKey('mostrarInicio'),
                contentPadding: EdgeInsets.zero,
                title: Text(t("Mostrar ao abrir")),
                subtitle: Text(
                  t("Desliga para entrar diretamente na garagem."),
                ),
                value: _rascunho.mostrarInicio,
                onChanged: _aGuardar
                    ? null
                    : (valor) => setState(() {
                        _rascunho = _rascunho.copyWith(mostrarInicio: valor);
                      }),
              ),
              const Divider(),
              TextField(
                key: const ValueKey('nomeGaragem'),
                controller: _nome,
                enabled: !_aGuardar,
                maxLength: PreferenciasVisuais.limiteNome,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(labelText: t("Nome da garagem")),
                onChanged: (nome) => setState(() {
                  _rascunho = _rascunho.copyWith(nomeGaragem: nome);
                }),
              ),
              const SizedBox(height: 12),
              Text(
                t("Iluminação"),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final modo in ThemeMode.values)
                    ChoiceChip(
                      key: ValueKey('modo-${modo.name}'),
                      avatar: Icon(switch (modo) {
                        ThemeMode.system => Icons.brightness_auto_outlined,
                        ThemeMode.light => Icons.light_mode_outlined,
                        ThemeMode.dark => Icons.dark_mode_outlined,
                      }, size: 18),
                      label: Text(switch (modo) {
                        ThemeMode.system => t("Sistema"),
                        ThemeMode.light => t("Claro"),
                        ThemeMode.dark => t("Escuro"),
                      }),
                      selected: _rascunho.modo == modo,
                      showCheckmark: false,
                      onSelected: _aGuardar
                          ? null
                          : (_) => setState(() {
                              _rascunho = _rascunho.copyWith(modo: modo);
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                t("Cor principal"),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final cor in CorApp.values)
                    ChoiceChip(
                      key: ValueKey('cor-${cor.name}'),
                      avatar: ExcludeSemantics(
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: cor.cor,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                      label: Text(cor.rotulo),
                      selected: _rascunho.cor == cor,
                      onSelected: _aGuardar
                          ? null
                          : (_) => setState(() {
                              _rascunho = _rascunho.copyWith(cor: cor);
                            }),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                key: const ValueKey('textoMaior'),
                contentPadding: EdgeInsets.zero,
                title: Text(t("Texto maior")),
                subtitle: Text(t("Um pouco mais de conforto na leitura.")),
                value: _rascunho.textoMaior,
                onChanged: _aGuardar
                    ? null
                    : (valor) => setState(() {
                        _rascunho = _rascunho.copyWith(textoMaior: valor);
                      }),
              ),
              const SizedBox(height: 16),
              Text(
                t("Pré-visualização"),
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Theme(
                data: temaExemplo,
                child: Container(
                  key: const ValueKey('exemploAspeto'),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: coresExemplo.surface,
                    border: Border.all(color: coresExemplo.outlineVariant),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: coresExemplo.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: IconeApp(color: coresExemplo.onPrimaryContainer),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _nome.text.trim().isEmpty
                                  ? PreferenciasVisuais.nomeInicial
                                  : _nome.text.trim(),
                              style: temaExemplo.textTheme.titleMedium
                                  ?.copyWith(
                                    color: coresExemplo.onSurface,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              t("Tudo o que te move."),
                              style: temaExemplo.textTheme.bodyMedium?.copyWith(
                                color: coresExemplo.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                key: const ValueKey('reporAspeto'),
                onPressed: _aGuardar ? null : _repor,
                icon: const Icon(Icons.restart_alt),
                label: Text(t("Repor aspeto inicial")),
              ),
              if (_aGuardar) const LinearProgressIndicator(),
              if (_erro != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _erro!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _aGuardar ? null : () => Navigator.of(context).pop(),
            child: Text(t("Cancelar")),
          ),
          FilledButton(
            key: const ValueKey('aplicarAspeto'),
            onPressed: _aGuardar ? null : _guardar,
            child: Text(_aGuardar ? t("A guardar…") : t("Aplicar")),
          ),
        ],
      ),
    );
  }
}
