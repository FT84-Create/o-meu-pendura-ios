import 'idiomas_app.dart';

import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cenario_inicio.dart';
import 'ceu_estrelado.dart';
import 'icone_app.dart';
import 'identidade_app.dart';
import 'legais_page.dart';

class BoasVindasPage extends StatelessWidget {
  const BoasVindasPage({
    super.key,
    required this.cenario,
    required this.onEntrar,
    this.onConta,
    this.nomeConta,
    this.botaoApoio,
    this.onGuia,
    this.avisoConta,
    this.onConcluirLimpeza,
    this.limpezaEmCurso = false,
    this.contaObrigatoria = false,
    this.onRecuperarDados,
    this.seletorIdioma,
  });

  final CenarioInicio cenario;
  final VoidCallback onEntrar;
  final VoidCallback? onConta;
  final String? nomeConta;
  final Widget? botaoApoio;
  final VoidCallback? onGuia;
  final String? avisoConta;
  final VoidCallback? onConcluirLimpeza;
  final bool limpezaEmCurso;
  final bool contaObrigatoria;
  final VoidCallback? onRecuperarDados;
  final Widget? seletorIdioma;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final texto = tema.textTheme;

    return Scaffold(
      backgroundColor: const Color(0xFF091721),
      body: Stack(
        fit: StackFit.expand,
        children: [
          ImagemCenario(cenario: cenario),
          CeuEstrelado(cenario: cenario),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0, 0.45, 1],
                colors: [
                  Color(0x99050D15),
                  Color(0x15050D15),
                  Color(0xF2050D15),
                ],
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, limites) {
                      return SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Center(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: 1080,
                              minHeight: math.max(0.0, limites.maxHeight - 48),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const ExcludeSemantics(
                                          child: IconeApp(
                                            size: 34,
                                            color: Color(0xFF80D5C2),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'O Meu Pendura',
                                            style: texto.titleLarge?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        ?seletorIdioma,
                                        if (botaoApoio case final botao?) ...[
                                          const SizedBox(width: 12),
                                          botao,
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 52),
                                    ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 480,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            t(
                                              "Os teus veículos, sempre contigo.",
                                            ),
                                            style: texto.displaySmall?.copyWith(
                                              color: Colors.white,
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.8,
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            t("Tudo num só lugar."),
                                            style: texto.bodyLarge?.copyWith(
                                              color: Colors.white,
                                              shadows: const [
                                                Shadow(
                                                  color: Colors.black,
                                                  blurRadius: 12,
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(top: 64),
                                  child: Align(
                                    alignment: limites.maxWidth >= 700
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 440,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (avisoConta case final aviso?) ...[
                                            Container(
                                              key: const ValueKey(
                                                'avisoContaInicio',
                                              ),
                                              padding: const EdgeInsets.all(16),
                                              margin: const EdgeInsets.only(
                                                bottom: 16,
                                              ),
                                              decoration: BoxDecoration(
                                                color: const Color(0xE6091721),
                                                border: Border.all(
                                                  color: const Color(
                                                    0xFF80D5C2,
                                                  ),
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                              ),
                                              child: Semantics(
                                                liveRegion: true,
                                                child: Text(
                                                  aviso,
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                          if (onConcluirLimpeza != null) ...[
                                            TextButton.icon(
                                              key: const ValueKey(
                                                'concluirLimpezaLocal',
                                              ),
                                              onPressed: limpezaEmCurso
                                                  ? null
                                                  : onConcluirLimpeza,
                                              style: TextButton.styleFrom(
                                                foregroundColor: Colors.white,
                                              ),
                                              icon: const Icon(
                                                Icons
                                                    .cleaning_services_outlined,
                                              ),
                                              label: Text(
                                                limpezaEmCurso
                                                    ? t("A limpar…")
                                                    : t(
                                                        "Concluir limpeza local",
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                          ],
                                          if (!contaObrigatoria ||
                                              nomeConta != null)
                                            FilledButton.icon(
                                              key: const ValueKey(
                                                'entrarNaGaragem',
                                              ),
                                              onPressed: onEntrar,
                                              icon: const Icon(
                                                Icons.arrow_forward,
                                              ),
                                              label: Text(
                                                onConta == null
                                                    ? t("Entrar")
                                                    : nomeConta == null
                                                    ? t(
                                                        "Continuar como convidado",
                                                      )
                                                    : t("Entrar na garagem"),
                                              ),
                                            ),
                                          if (onConta != null) ...[
                                            const SizedBox(height: 12),
                                            OutlinedButton.icon(
                                              key: const ValueKey(
                                                'abrirContaInicio',
                                              ),
                                              onPressed: onConta,
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.white,
                                                side: const BorderSide(
                                                  color: Colors.white70,
                                                ),
                                              ),
                                              icon: const Icon(
                                                Icons.person_outline,
                                              ),
                                              label: Text(
                                                nomeConta == null
                                                    ? t("Entrar ou criar conta")
                                                    : t("A minha conta"),
                                              ),
                                            ),
                                          ],
                                          if (onRecuperarDados != null)
                                            TextButton(
                                              key: const ValueKey(
                                                'consultarDadosConvidado',
                                              ),
                                              onPressed: onRecuperarDados,
                                              style: TextButton.styleFrom(
                                                foregroundColor: Colors.white,
                                              ),
                                              child: Text(
                                                t("Consultar dados anteriores"),
                                              ),
                                            ),
                                          if (onGuia != null) ...[
                                            const SizedBox(height: 8),
                                            TextButton.icon(
                                              key: const ValueKey(
                                                'abrirGuiaInicio',
                                              ),
                                              onPressed: onGuia,
                                              style: TextButton.styleFrom(
                                                foregroundColor: Colors.white,
                                              ),
                                              icon: const Icon(
                                                Icons.menu_book_outlined,
                                              ),
                                              label: Text(t("Como usar a app")),
                                            ),
                                          ],
                                          const SizedBox(height: 12),
                                          Text(
                                            t("O teu companheiro de viagem."),
                                            textAlign: TextAlign.center,
                                            style: texto.bodySmall?.copyWith(
                                              color: Colors.white70,
                                            ),
                                          ),
                                          const SizedBox(height: 24),
                                          const BotoesDocumentosLegais(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _RodapeInicio(contaObrigatoria: contaObrigatoria),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RodapeInicio extends StatelessWidget {
  const _RodapeInicio({required this.contaObrigatoria});
  final bool contaObrigatoria;

  @override
  Widget build(BuildContext context) => Row(
    key: const ValueKey('rodapeInicioBeta'),
    crossAxisAlignment: CrossAxisAlignment.end,
    children: [
      Expanded(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              versaoBetaApp,
              style: TextStyle(
                color: Color(0xFF80D5C2),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            const AvisoTestePublico(fundoEscuro: true, tamanhoTexto: 11),
            if (contaObrigatoria) ...[
              const SizedBox(height: 4),
              Text(
                t("Conta obrigatória · BETA prevista até 31/01/2027."),
                style: TextStyle(color: Colors.white70, fontSize: 11),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(width: 16),
      const IgnorePointer(
        child: Opacity(
          key: ValueKey('simboloMarcaInicio'),
          opacity: 0.8,
          child: SizedBox.square(
            dimension: 57.6,
            child: MarcaTrinisat(simbolo: true, tamanhoSimbolo: 57.6),
          ),
        ),
      ),
    ],
  );
}
