import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'guia_utilizacao.dart';
import 'icone_app.dart';

class GuiaUtilizacaoPage extends StatefulWidget {
  const GuiaUtilizacaoPage({super.key});

  @override
  State<GuiaUtilizacaoPage> createState() => _GuiaUtilizacaoPageState();
}

class _GuiaUtilizacaoPageState extends State<GuiaUtilizacaoPage> {
  final _scroll = ScrollController();
  int _indice = 0;

  void _mudarPasso(int indice) {
    if (indice < 0 || indice >= passosGuia.length) return;
    setState(() => _indice = indice);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _avancar() {
    if (_indice < passosGuia.length - 1) {
      _mudarPasso(_indice + 1);
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _escolherTema() async {
    final escolhido = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (contexto) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(contexto).height * 0.75,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t("Escolhe um tema"),
                        style: Theme.of(contexto).textTheme.titleLarge,
                      ),
                    ),
                    IconButton(
                      tooltip: t("Fechar temas"),
                      onPressed: () => Navigator.of(contexto).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < passosGuia.length; i++)
                      ListTile(
                        key: ValueKey('temaGuia-${passosGuia[i].id}'),
                        leading: Text('${i + 1}'),
                        title: Text(passosGuia[i].titulo),
                        subtitle: Text(passosGuia[i].grupo),
                        selected: i == _indice,
                        onTap: () => Navigator.of(contexto).pop(i),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted && escolhido != null) _mudarPasso(escolhido);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final passo = passosGuia[_indice];
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final ultimo = _indice == passosGuia.length - 1;
    return Scaffold(
      appBar: AppBar(title: Text(t("Guia prático"))),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: ListView(
              key: const ValueKey('conteudoGuia'),
              controller: _scroll,
              padding: const EdgeInsets.all(20),
              children: [
                Row(
                  children: [
                    IconeApp(size: 36, color: cores.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        t("Passo {p0} de {p1}", [
                          _indice + 1,
                          passosGuia.length,
                        ]),
                        key: const ValueKey('progressoGuia'),
                        style: tema.textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                LinearProgressIndicator(
                  value: (_indice + 1) / passosGuia.length,
                  // O Flutter fornece o valor numérico acessível da barra.
                  // O texto do passo pertence à descrição, não ao valor.
                  semanticsLabel: t("Progresso do guia: passo {p0} de {p1}", [
                    _indice + 1,
                    passosGuia.length,
                  ]),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('escolherTemaGuia'),
                    onPressed: _escolherTema,
                    icon: const Icon(Icons.format_list_bulleted),
                    label: Text(t("Escolher tema")),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  margin: EdgeInsets.zero,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          passo.grupo,
                          style: tema.textTheme.labelLarge?.copyWith(
                            color: cores.primary,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Semantics(
                          header: true,
                          child: Text(
                            passo.titulo,
                            key: const ValueKey('tituloPassoGuia'),
                            style: tema.textTheme.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(passo.utilidade, style: tema.textTheme.bodyLarge),
                        const SizedBox(height: 24),
                        for (var i = 0; i < passo.instrucoes.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 20),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 30,
                                    minHeight: 30,
                                  ),
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: cores.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    textAlign: TextAlign.center,
                                    style: tema.textTheme.labelLarge?.copyWith(
                                      color: cores.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(child: Text(passo.instrucoes[i])),
                              ],
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cores.secondaryContainer,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline,
                                color: cores.onSecondaryContainer,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  passo.nota,
                                  style: tema.textTheme.bodyMedium?.copyWith(
                                    color: cores.onSecondaryContainer,
                                  ),
                                ),
                              ),
                            ],
                          ),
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
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: cores.surface,
          border: Border(top: BorderSide(color: cores.outlineVariant)),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: LayoutBuilder(
                builder: (context, limites) {
                  final anterior = OutlinedButton.icon(
                    key: const ValueKey('anteriorGuia'),
                    onPressed: _indice == 0
                        ? null
                        : () => _mudarPasso(_indice - 1),
                    icon: const Icon(Icons.chevron_left),
                    label: Text(t("Anterior")),
                  );
                  final seguinte = FilledButton.icon(
                    key: const ValueKey('seguinteGuia'),
                    onPressed: _avancar,
                    icon: Icon(ultimo ? Icons.check : Icons.chevron_right),
                    label: Text(ultimo ? t("Concluir guia") : t("Seguinte")),
                  );
                  if (limites.maxWidth < 440 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20) {
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [anterior, const SizedBox(height: 8), seguinte],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: anterior),
                      const SizedBox(width: 12),
                      Expanded(child: seguinte),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
