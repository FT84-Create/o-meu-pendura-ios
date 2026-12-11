import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'cenario_inicio.dart';

/// Decoração do céu. O relógio repinta apenas esta camada, sem reconstruir
/// a imagem, os textos ou o botão de entrada em cada fotograma.
class CeuEstrelado extends StatefulWidget {
  const CeuEstrelado({super.key, required this.cenario});

  final CenarioInicio cenario;

  @override
  State<CeuEstrelado> createState() => _CeuEstreladoState();
}

class _CeuEstreladoState extends State<CeuEstrelado>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _relogio;
  AppLifecycleState? _estadoApp;
  bool _permitirAnimacao = false;

  @override
  void initState() {
    super.initState();
    _relogio = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _estadoApp = WidgetsBinding.instance.lifecycleState;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _permitirAnimacao =
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
    _atualizarRelogio();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _estadoApp = state;
    _atualizarRelogio();
  }

  void _atualizarRelogio() {
    final visivel =
        _estadoApp == null || _estadoApp == AppLifecycleState.resumed;
    if (_permitirAnimacao && visivel) {
      if (!_relogio.isAnimating) {
        _relogio.repeat();
      }
    } else {
      _relogio.stop(canceled: false);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _relogio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: ExcludeSemantics(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _PintorEstrelas(
              relogio: _relogio,
              cenario: widget.cenario,
            ),
          ),
        ),
      ),
    );
  }
}

class _PintorEstrelas extends CustomPainter {
  _PintorEstrelas({required this.relogio, required this.cenario})
    : super(repaint: relogio);

  final Animation<double> relogio;
  final CenarioInicio cenario;

  // Coordenadas relativas à fotografia original. Assim, as estrelas acompanham
  // o mesmo corte da imagem em telemóveis, tablets e janelas do navegador.
  // A zona inferior e a pessoa à direita ficam livres de estrelas.
  static const _posicoes = <Offset>[
    Offset(0.11, 0.064),
    Offset(0.18, 0.067),
    Offset(0.24, 0.025),
    Offset(0.36, 0.047),
    Offset(0.46, 0.026),
    Offset(0.62, 0.010),
    Offset(0.78, 0.044),
    Offset(0.88, 0.024),
    Offset(0.71, 0.075),
    Offset(0.57, 0.062),
    Offset(0.39, 0.101),
    Offset(0.28, 0.108),
    Offset(0.15, 0.132),
    Offset(0.75, 0.117),
    Offset(0.92, 0.091),
    Offset(0.66, 0.143),
    Offset(0.43, 0.157),
    Offset(0.32, 0.174),
    Offset(0.54, 0.194),
    Offset(0.69, 0.217),
    Offset(0.86, 0.156),
    Offset(0.09, 0.199),
    Offset(0.21, 0.230),
    Offset(0.45, 0.255),
    Offset(0.60, 0.278),
    Offset(0.12, 0.287),
    Offset(0.35, 0.308),
    Offset(0.53, 0.326),
    Offset(0.24, 0.346),
    Offset(0.64, 0.359),
    Offset(0.42, 0.378),
    Offset(0.17, 0.392),
    Offset(0.57, 0.412),
    Offset(0.31, 0.426),
    Offset(0.66, 0.431),
    Offset(0.47, 0.437),
    Offset(0.22, 0.441),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) {
      return;
    }
    final imagem = cenario.tamanhoImagem;
    final escala = math.max(
      size.width / imagem.width,
      size.height / imagem.height,
    );
    final fotografia = ImagemCenario.alinhamento.inscribe(
      Size(imagem.width * escala, imagem.height * escala),
      Offset.zero & size,
    );
    final limites = Offset.zero & size;
    final tinta = Paint();
    canvas.save();
    canvas.clipRect(limites);
    for (var i = 0; i < _posicoes.length; i++) {
      final ponto = _posicoes[i];
      final centro =
          fotografia.topLeft +
          Offset(ponto.dx * fotografia.width, ponto.dy * fotografia.height);
      if (!limites.inflate(5).contains(centro)) {
        continue;
      }
      // Ciclos de 4, 6 ou 12 segundos e fases diferentes: nunca piscam juntas.
      final onda =
          0.5 +
          0.5 *
              math.sin(
                relogio.value * math.pi * 2 * (1 + i % 3) + i * 2.399963,
              );
      final brilho = 0.14 + 0.64 * onda;
      final raio = 0.55 + (i % 4) * 0.18;
      final cor = i.isEven ? const Color(0xFFEAF5FF) : const Color(0xFFFFF5DF);
      tinta.color = cor.withValues(alpha: brilho * 0.13);
      canvas.drawCircle(centro, raio * 3.2, tinta);
      tinta.color = cor.withValues(alpha: brilho);
      canvas.drawCircle(centro, raio, tinta);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PintorEstrelas oldDelegate) =>
      oldDelegate.cenario != cenario || oldDelegate.relogio != relogio;
}
