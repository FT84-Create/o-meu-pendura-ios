// Public named constructor parameters intentionally initialise private translation sources.
// ignore_for_file: prefer_initializing_formals
import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

const rotuloIdentificacaoPadrao = 'VIN / n.º de chassis';

enum TipoVeiculo {
  automovel('Automóvel', Icons.directions_car_outlined),
  moto('Moto', Icons.two_wheeler),
  trotineteEletrica(
    'Trotinete elétrica',
    Icons.electric_scooter,
    rotuloIdentificacao: 'N.º de série / quadro',
    rotuloRegisto: 'Matrícula / registo',
  ),
  atrelado('Atrelado', Icons.rv_hookup),
  barco(
    'Barco',
    Icons.directions_boat_outlined,
    rotuloIdentificacao: 'N.º do casco',
    rotuloRegisto: 'N.º de registo',
  ),
  motoAgua(
    'Moto de água',
    Icons.directions_boat,
    rotuloIdentificacao: 'N.º do casco',
    rotuloRegisto: 'N.º de registo',
  ),
  autocaravana('Autocaravana', Icons.airport_shuttle_outlined),
  comercial('Comercial', Icons.local_shipping_outlined),
  bicicleta(
    'Bicicleta',
    Icons.pedal_bike,
    rotuloIdentificacao: 'N.º do quadro',
  ),
  outro('Outro', Icons.category_outlined, rotuloIdentificacao: 'Identificação');

  const TipoVeiculo(
    this._rotulo,
    this.icone, {
    String rotuloIdentificacao = rotuloIdentificacaoPadrao,
    String rotuloRegisto = 'Matrícula',
  }) : _rotuloIdentificacao = rotuloIdentificacao,
       _rotuloRegisto = rotuloRegisto;

  final String _rotulo;
  String get rotulo => t(_rotulo);
  final IconData icone;
  final String _rotuloIdentificacao;
  String get rotuloIdentificacao => t(_rotuloIdentificacao);
  final String _rotuloRegisto;
  String get rotuloRegisto => t(_rotuloRegisto);
}
