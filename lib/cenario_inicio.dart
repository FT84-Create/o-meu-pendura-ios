import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

enum CenarioInicio {
  citadino('Citadino', 'citadino.png', Icons.directions_car_outlined),
  desportivo(
    'Desportivo',
    'desportivo.jpeg',
    Icons.sports_motorsports_outlined,
  ),
  jipe('Jipe', 'jipe.png', Icons.terrain_outlined),
  moto('Moto', 'moto.png', Icons.two_wheeler),
  trotinete('Trotinete elétrica', 'trotinete.png', Icons.electric_scooter);

  const CenarioInicio(this._rotulo, this.ficheiro, this.icone);
  final String _rotulo;
  String get rotulo => t(_rotulo);
  final String ficheiro;
  final IconData icone;
  String get imagem => 'assets/inicio/$ficheiro';

  Size get tamanhoImagem => switch (this) {
    CenarioInicio.desportivo => const Size(1143, 2048),
    CenarioInicio.moto => const Size(937, 1679),
    _ => const Size(937, 1678),
  };
}

class ImagemCenario extends StatelessWidget {
  const ImagemCenario({
    super.key,
    required this.cenario,
    this.miniatura = false,
  });

  final CenarioInicio cenario;
  final bool miniatura;
  static const alinhamento = Alignment(0, 0.2);

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      cenario.imagem,
      key: ValueKey('imagem-${cenario.name}'),
      fit: BoxFit.cover,
      alignment: alinhamento,
      gaplessPlayback: true,
      cacheWidth: miniatura ? 560 : null,
      excludeFromSemantics: true,
      errorBuilder: (context, erro, stackTrace) => ColoredBox(
        color: const Color(0xFF091721),
        child: Center(
          child: Icon(
            cenario.icone,
            size: miniatura ? 48 : 96,
            color: const Color(0xFF7CCDBD),
          ),
        ),
      ),
    );
  }
}
