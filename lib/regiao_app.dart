import 'dart:async';

enum IdiomaApp {
  portugues('pt', 'PT', 'Português (Portugal)'),
  ingles('en', 'GB', 'English (UK)'),
  espanhol('es', 'ES', 'Español (España)');

  const IdiomaApp(this.lingua, this.pais, this.nome);
  final String lingua, pais, nome;
}

enum SistemaUnidadesApp { metrico, britanico }

class RegiaoApp {
  const RegiaoApp({
    this.idioma = IdiomaApp.portugues,
    this.unidades = SistemaUnidadesApp.metrico,
  });
  final IdiomaApp idioma;
  final SistemaUnidadesApp unidades;
  bool get britanico => unidades == SistemaUnidadesApp.britanico;
  String get distancia => britanico ? 'mi' : 'km';
  String get decimal => idioma == IdiomaApp.ingles ? '.' : ',';
}

RegiaoApp _regiaoAtual = const RegiaoApp();
final Object _zonaRegiao = Object();
RegiaoApp get regiaoApp =>
    Zone.current[_zonaRegiao] as RegiaoApp? ?? _regiaoAtual;
void definirRegiaoApp(RegiaoApp regiao) => _regiaoAtual = regiao;

/// Relatórios e tarefas assíncronas conservam as opções do momento do pedido.
T comRegiaoApp<T>(RegiaoApp regiao, T Function() acao) =>
    runZoned(acao, zoneValues: {_zonaRegiao: regiao});

const quilometrosPorMilha = 1.609344;
const litrosPorGalaoImperial = 4.54609;
const fatorMpgImperial = 100 * litrosPorGalaoImperial / quilometrosPorMilha;

num normalizarQuilometros(num valor) {
  final n = double.parse(valor.toStringAsFixed(6));
  return n == n.roundToDouble() ? n.toInt() : n;
}

bool distanciaQuilometrosValida(Object? valor, {num? maximo}) =>
    valor is num &&
    valor.isFinite &&
    valor >= 0 &&
    (maximo == null || valor <= maximo) &&
    valor == normalizarQuilometros(valor);

num? _numeroDistancia(String texto) {
  var s = texto.trim().replaceAll(RegExp(r'[ \u00a0\u202f]'), '');
  if (s.length > 20) return null;
  final separador = regiaoApp.decimal;
  final grupo = separador == '.' ? ',' : '.';
  final partes = s.split(separador);
  if (partes.length > 2 ||
      (partes.length == 2 && !RegExp(r'^\d{1,6}$').hasMatch(partes.last))) {
    return null;
  }
  final inteiro = partes.first;
  if (inteiro.contains(grupo)) {
    if (!RegExp('^\\d{1,3}(?:${RegExp.escape(grupo)}\\d{3})+\$')
        .hasMatch(inteiro)) {
      return null;
    }
    s = s.replaceAll(grupo, '');
  }
  s = s.replaceAll(separador, '.');
  if (!RegExp(r'^\d+(?:\.\d{1,6})?$').hasMatch(s)) return null;
  return num.tryParse(s);
}

/// O armazenamento e as comparações usam sempre km; a opção só altera a
/// apresentação e a entrada. Nunca regrava a garagem ao mudar de unidades.
num? lerDistanciaApp(String texto, {num? anterior, num maximo = 99999999}) {
  if (anterior != null &&
      distanciaQuilometrosValida(anterior, maximo: maximo) &&
      texto == textoDistanciaApp(anterior)) {
    return anterior;
  }
  final n = _numeroDistancia(texto);
  if (n == null) return null;
  final km = normalizarQuilometros(
    regiaoApp.britanico ? n * quilometrosPorMilha : n,
  );
  return distanciaQuilometrosValida(km, maximo: maximo) ? km : null;
}

String numeroDecimalApp(num valor, int casas) =>
    valor.toStringAsFixed(casas).replaceAll('.', regiaoApp.decimal);

String textoDistanciaApp(num km) {
  final valor = regiaoApp.britanico ? km / quilometrosPorMilha : km;
  return valor
      .toStringAsFixed(6)
      .replaceFirst(RegExp(r'\.?0+$'), '')
      .replaceAll('.', regiaoApp.decimal);
}

String formatarDistanciaApp(num km) {
  final valor = regiaoApp.britanico ? km / quilometrosPorMilha : km;
  final texto = valor.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  final partes = texto.split('.');
  final inteiro = partes.first.replaceAllMapped(
    RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]} ',
  );
  return partes.length == 1
      ? inteiro
      : '$inteiro${regiaoApp.decimal}${partes.last}';
}

String get simboloDistanciaApp => regiaoApp.distancia;

double consumoParaApresentar(
  double consumoBase, {
  required bool horas,
  required bool eletrico,
}) {
  if (horas || !regiaoApp.britanico) return consumoBase;
  return eletrico
      ? consumoBase * quilometrosPorMilha
      : fatorMpgImperial / consumoBase;
}

String unidadeConsumoApp({required bool horas, required bool eletrico}) {
  if (horas) return '${eletrico ? 'kWh' : 'L'}/h';
  if (regiaoApp.britanico && !eletrico) return 'MPG (UK)';
  return '${eletrico ? 'kWh' : 'L'}/100 ${regiaoApp.distancia}';
}

String formatarConsumoApp(
  double base, {
  required bool horas,
  required bool eletrico,
}) =>
    '${numeroDecimalApp(consumoParaApresentar(base, horas: horas, eletrico: eletrico), 2)} '
    '${unidadeConsumoApp(horas: horas, eletrico: eletrico)}';
