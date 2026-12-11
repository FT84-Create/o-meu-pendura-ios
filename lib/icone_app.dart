import 'package:material_ui/material_ui.dart';

/// O mesmo telhado e carro de assets/icone/pendura.svg, em desenho vetorial.
class IconeApp extends StatelessWidget {
  const IconeApp({super.key, this.size, this.color, this.semanticLabel});

  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final tema = IconTheme.of(context);
    final lado = size ?? tema.size ?? 24;
    final cor = color ?? tema.color ?? Theme.of(context).colorScheme.primary;
    final opacidade = (tema.opacity ?? 1.0).clamp(0.0, 1.0);
    final desenho = SizedBox(
      width: lado,
      height: lado,
      child: Center(
        child: SizedBox.square(
          dimension: lado,
          child: CustomPaint(
            painter: _PintorIconeApp(cor.withValues(alpha: cor.a * opacidade)),
          ),
        ),
      ),
    );
    return semanticLabel == null
        ? desenho
        : Semantics(
            label: semanticLabel,
            image: true,
            child: ExcludeSemantics(child: desenho),
          );
  }
}

class _PintorIconeApp extends CustomPainter {
  const _PintorIconeApp(this.cor);
  final Color cor;

  static final _paredes = Path()
    ..moveTo(4.5, 9.08)
    ..lineTo(4.5, 22)
    ..lineTo(19.5, 22)
    ..lineTo(19.5, 9.08);
  static final _telhado = Path()
    ..moveTo(2.75, 10.5)
    ..lineTo(12, 3)
    ..lineTo(21.25, 10.5);
  static final _carro = Path()
    ..moveTo(171, 235)
    ..cubicTo(171, 246, 180, 256, 192, 256)
    ..cubicTo(204, 256, 213, 246, 213, 235)
    ..cubicTo(213, 223, 204, 213, 192, 213)
    ..cubicTo(180, 213, 171, 223, 171, 235)
    ..close()
    ..moveTo(299, 235)
    ..cubicTo(299, 246, 308, 256, 320, 256)
    ..cubicTo(332, 256, 341, 246, 341, 235)
    ..cubicTo(341, 223, 332, 213, 320, 213)
    ..cubicTo(308, 213, 299, 223, 299, 235)
    ..close()
    ..moveTo(123, 117)
    ..lineTo(133, 117)
    ..cubicTo(142, 117, 149, 125, 149, 135)
    ..lineTo(149, 160)
    ..lineTo(363, 160)
    ..lineTo(363, 135)
    ..cubicTo(363, 125, 370, 117, 379, 117)
    ..lineTo(389, 117)
    ..cubicTo(398, 117, 405, 125, 405, 135)
    ..lineTo(405, 273)
    ..cubicTo(388, 326, 377, 359, 372, 373)
    ..cubicTo(371, 377, 369, 380, 368, 382)
    ..lineTo(367, 383)
    ..cubicTo(359, 394, 347, 395, 347, 395)
    ..lineTo(165, 395)
    ..cubicTo(165, 395, 153, 394, 145, 383)
    ..lineTo(144, 382)
    ..cubicTo(143, 380, 141, 377, 140, 373)
    ..cubicTo(135, 359, 124, 326, 107, 273)
    ..lineTo(107, 135)
    ..cubicTo(107, 125, 114, 117, 123, 117)
    ..close()
    ..moveTo(178, 352)
    ..lineTo(334, 352)
    ..lineTo(339, 337)
    ..lineTo(348, 309)
    ..lineTo(164, 309)
    ..lineTo(178, 352)
    ..close()
    ..moveTo(149, 266)
    ..lineTo(149, 267)
    ..lineTo(363, 267)
    ..lineTo(363, 203)
    ..lineTo(149, 203)
    ..lineTo(149, 266)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 24, size.height / 24);
    canvas.translate(0, -0.5);
    final contorno = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(_paredes, contorno);
    canvas.drawPath(_telhado, contorno);
    canvas.translate(2.7913669065, 24.8086330935);
    canvas.scale(0.035971223, -0.035971223);
    canvas.drawPath(_carro, Paint()..color = cor);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PintorIconeApp oldDelegate) =>
      oldDelegate.cor != cor;
}
