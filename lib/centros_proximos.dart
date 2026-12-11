import 'regiao_app.dart';
import 'idiomas_app.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:http/http.dart' as http;

import 'dados_centros_inspecao.dart';

const raioPesquisaCentrosKm = 50.0;

String? normalizarCodigoPostal(String valor) {
  var codigo = valor.trim().replaceAll(RegExp(r'\s+'), '');
  if (RegExp(r'^\d{7}$').hasMatch(codigo)) {
    codigo = '${codigo.substring(0, 4)}-${codigo.substring(4)}';
  }
  return RegExp(r'^\d{4}-\d{3}$').hasMatch(codigo) ? codigo : null;
}

bool pareceCodigoPostal(String valor) =>
    valor.trim().isNotEmpty && RegExp(r'^[\d\s-]+$').hasMatch(valor.trim());

double distanciaEmKm(double lat1, double lon1, double lat2, double lon2) {
  const radianos = math.pi / 180;
  final diferencaLat = (lat2 - lat1) * radianos;
  final diferencaLon = (lon2 - lon1) * radianos;
  final a =
      math.pow(math.sin(diferencaLat / 2), 2) +
      math.cos(lat1 * radianos) *
          math.cos(lat2 * radianos) *
          math.pow(math.sin(diferencaLon / 2), 2);
  final limitado = a.toDouble().clamp(0.0, 1.0);
  return 6371.0088 *
      2 *
      math.atan2(math.sqrt(limitado), math.sqrt(1 - limitado));
}

class FalhaPesquisaCentros implements Exception {
  const FalhaPesquisaCentros(this.mensagem);

  final String mensagem;
}

class CentroProximo {
  const CentroProximo({
    required this.id,
    required this.nome,
    required this.latitude,
    required this.longitude,
    required this.distanciaKm,
    this.morada = '',
    this.telefone = '',
  });

  final String id;
  final String nome;
  final double latitude;
  final double longitude;
  final double distanciaKm;
  final String morada;
  final String telefone;

  String get distanciaFormatada =>
      '${numeroDecimalApp(regiaoApp.britanico ? distanciaKm / quilometrosPorMilha : distanciaKm, 1)} $simboloDistanciaApp';

  Uri get fichaNoMapa => Uri.https('www.openstreetmap.org', '/$id');
}

class ResultadoCentrosProximos {
  const ResultadoCentrosProximos({
    required this.codigoPostal,
    required this.localidade,
    required this.latitude,
    required this.longitude,
    required this.centros,
  });

  final String codigoPostal;
  final String localidade;
  final double latitude;
  final double longitude;
  final List<CentroProximo> centros;

  Uri percursoPara(CentroProximo centro) {
    return Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': '$latitude,$longitude',
      'destination': '${centro.latitude},${centro.longitude}',
      'travelmode': 'driving',
    });
  }
}

class CentrosProximosService {
  CentrosProximosService({this.cliente, this.centros = dadosCentrosInspecao});

  final http.Client? cliente;
  final List<Map<String, Object>> centros;
  final _cache =
      <String, ({DateTime data, ResultadoCentrosProximos resultado})>{};

  Future<ResultadoCentrosProximos> pesquisar(String valor) async {
    final codigo = normalizarCodigoPostal(valor);
    if (codigo == null) {
      throw FalhaPesquisaCentros(
        t("Introduz o código postal completo, por exemplo 1000-001."),
      );
    }

    final guardado = _cache[codigo];
    if (guardado != null &&
        DateTime.now().difference(guardado.data) <
            const Duration(minutes: 20)) {
      return guardado.resultado;
    }

    try {
      final endereco = Uri.https('json.geoapi.pt', '/cp/$codigo');
      final resposta =
          await (cliente == null ? http.get(endereco) : cliente!.get(endereco))
              .timeout(const Duration(seconds: 20));

      if (resposta.statusCode == 404) {
        throw FalhaPesquisaCentros(
          t(
            "Código postal não encontrado. Confirma os sete dígitos ou pesquisa a localidade no Google Maps.",
          ),
        );
      }
      if (resposta.statusCode != 200) {
        throw FalhaPesquisaCentros(
          t(
            "O serviço de códigos postais está indisponível. Tenta mais tarde ou pesquisa a localidade no Google Maps.",
          ),
        );
      }

      final dados = jsonDecode(utf8.decode(resposta.bodyBytes));
      if (dados is! Map<String, dynamic> || dados['CP'] != codigo) {
        throw FormatException(t("Código postal incoerente."));
      }
      final ponto = dados['centro'];
      if (ponto is! List ||
          ponto.length != 2 ||
          ponto[0] is! num ||
          ponto[1] is! num) {
        throw FormatException(t("Coordenadas em falta."));
      }
      final latitude = (ponto[0] as num).toDouble();
      final longitude = (ponto[1] as num).toDouble();
      if (!latitude.isFinite ||
          !longitude.isFinite ||
          latitude < 29 ||
          latitude > 43 ||
          longitude < -32 ||
          longitude > -6) {
        throw FormatException(t("Coordenadas inválidas."));
      }

      final encontrados = <CentroProximo>[];
      for (final centro in centros) {
        final lat = (centro['lat'] as num).toDouble();
        final lon = (centro['lon'] as num).toDouble();
        final distancia = distanciaEmKm(latitude, longitude, lat, lon);
        if (distancia <= raioPesquisaCentrosKm) {
          encontrados.add(
            CentroProximo(
              id: centro['id'] as String,
              nome: centro['nome'] as String,
              latitude: lat,
              longitude: lon,
              distanciaKm: distancia,
              morada: centro['morada'] as String? ?? '',
              telefone: centro['telefone'] as String? ?? '',
            ),
          );
        }
      }
      encontrados.sort((a, b) {
        final ordem = a.distanciaKm.compareTo(b.distanciaKm);
        return ordem == 0 ? a.id.compareTo(b.id) : ordem;
      });

      final localidade = dados[t("Localidade")];
      final resultado = ResultadoCentrosProximos(
        codigoPostal: codigo,
        localidade: localidade is String ? localidade.trim() : '',
        latitude: latitude,
        longitude: longitude,
        centros: List.unmodifiable(encontrados.take(10)),
      );
      if (_cache.length >= 20) {
        _cache.remove(_cache.keys.first);
      }
      _cache[codigo] = (data: DateTime.now(), resultado: resultado);
      return resultado;
    } on FalhaPesquisaCentros {
      rethrow;
    } on TimeoutException {
      throw FalhaPesquisaCentros(
        t(
          "A localização do código postal demorou demasiado. Tenta novamente ou pesquisa a localidade no Google Maps.",
        ),
      );
    } catch (_) {
      throw FalhaPesquisaCentros(
        t(
          "Não foi possível localizar esse código postal. Podes pesquisar a localidade no Google Maps.",
        ),
      );
    }
  }
}

final _servicoCentros = CentrosProximosService();

Future<ResultadoCentrosProximos> pesquisarCentrosPorCodigoPostal(
  String codigo,
) {
  return _servicoCentros.pesquisar(codigo);
}
