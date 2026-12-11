import 'package:material_ui/material_ui.dart';

/// Realça o cartão sem acrescentar uma ação ao cartão inteiro nem disputar
/// os gestos dos menus, botões, texto selecionável e lista de veículos.
class RealceCartao extends StatefulWidget {
  const RealceCartao({super.key, required this.child});

  final Widget child;

  @override
  State<RealceCartao> createState() => _RealceCartaoState();
}

class _RealceCartaoState extends State<RealceCartao> {
  bool _ratoDentro = false;
  bool _comFoco = false;
  final _toques = <int>{};

  void _alterarToque(PointerEvent evento, {required bool pressionado}) {
    final alterado = pressionado
        ? _toques.add(evento.pointer)
        : _toques.remove(evento.pointer);
    if (alterado) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduzir = MediaQuery.disableAnimationsOf(context);
    final pressionado = _toques.isNotEmpty;
    final realcado = _ratoDentro || _comFoco || pressionado;
    final cor = Theme.of(context).colorScheme.primary;
    final duracao = reduzir ? Duration.zero : const Duration(milliseconds: 180);
    final escala = reduzir
        ? 1.0
        : (pressionado ? 0.995 : (realcado ? 1.008 : 1.0));

    return MouseRegion(
      onEnter: (_) => setState(() => _ratoDentro = true),
      onExit: (_) => setState(() => _ratoDentro = false),
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        includeSemantics: false,
        onFocusChange: (foco) => setState(() => _comFoco = foco),
        child: Listener(
          behavior: HitTestBehavior.translucent,
          onPointerDown: (evento) => _alterarToque(evento, pressionado: true),
          onPointerUp: (evento) => _alterarToque(evento, pressionado: false),
          onPointerCancel: (evento) =>
              _alterarToque(evento, pressionado: false),
          child: AnimatedScale(
            scale: escala,
            duration: duracao,
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: duracao,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: cor.withValues(alpha: realcado ? 0.18 : 0),
                    blurRadius: realcado ? 22 : 0,
                    offset: Offset(0, realcado ? 6 : 0),
                  ),
                ],
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: cor.withValues(alpha: realcado ? 0.85 : 0),
                  width: 1.8,
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
