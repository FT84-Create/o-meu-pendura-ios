import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const larguraMaximaApp = 1120.0;

/// Enquadra toda a navegação sem alterar a escala do texto ou os dados da app.
class EnquadramentoApp extends StatelessWidget {
  const EnquadramentoApp({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, limites) {
      final largura = math.min(larguraMaximaApp, limites.maxWidth);
      final margem = (limites.maxWidth - largura) / 2;
      final media = MediaQuery.of(context);
      final tema = Theme.of(context);

      // As margens exteriores já afastam o conteúdo de eventuais recortes
      // laterais. Os avisos do teclado e as áreas seguras verticais mantêm-se.
      EdgeInsets ajustarLaterais(EdgeInsets valor) => EdgeInsets.fromLTRB(
        math.max(0.0, valor.left - margem),
        valor.top,
        math.max(0.0, valor.right - margem),
        valor.bottom,
      );

      return ColoredBox(
        color: tema.colorScheme.surfaceContainerLowest,
        child: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: largura,
            height: limites.maxHeight,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tema.colorScheme.surface,
                boxShadow: margem > 0
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: tema.brightness == Brightness.dark
                                ? 0.24
                                : 0.10,
                          ),
                          blurRadius: 24,
                        ),
                      ]
                    : null,
              ),
              child: ClipRect(
                child: MediaQuery(
                  data: media.copyWith(
                    size: Size(largura, limites.maxHeight),
                    padding: ajustarLaterais(media.padding),
                    viewPadding: ajustarLaterais(media.viewPadding),
                    viewInsets: ajustarLaterais(media.viewInsets),
                    systemGestureInsets: ajustarLaterais(
                      media.systemGestureInsets,
                    ),
                  ),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
