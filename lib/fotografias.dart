import 'idiomas_app.dart';

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

typedef EscolherFotografia = Future<Uint8List?> Function();

class FalhaFotografia implements Exception {
  const FalhaFotografia(this.mensagem);
  final String mensagem;
}

abstract interface class ArmazenamentoFotos {
  Future<Uint8List?> ler(String id);
  Future<String> guardar(Uint8List bytes);
  Future<void> eliminar(String id);
  Future<Uint8List?> lerRecuperada();
  Future<void> eliminarRecuperada();
}

class FotosLocais implements ArmazenamentoFotos {
  const FotosLocais();
  static Future<LazyBox<Uint8List>>? _abertura;
  static const _nome = 'o_meu_pendura_fotografias_v1';
  static const _recuperada = 'selecao_recuperada';

  static Future<LazyBox<Uint8List>> _abrir() async {
    try {
      await Hive.initFlutter('o_meu_pendura');
      return await Hive.openLazyBox<Uint8List>(_nome);
    } catch (_) {
      _abertura = null;
      rethrow;
    }
  }

  Future<LazyBox<Uint8List>> _caixa() => _abertura ??= _abrir();

  @override
  Future<Uint8List?> ler(String id) async {
    if (id.isEmpty) return null;
    return (await _caixa()).get(id);
  }

  @override
  Future<String> guardar(Uint8List bytes) async {
    if (bytes.isEmpty || bytes.length > 512 * 1024) {
      throw FalhaFotografia(t("Não foi possível preparar a fotografia."));
    }
    final caixa = await _caixa();
    final aleatorio = Random.secure();
    String id;
    do {
      id =
          'foto_${DateTime.now().microsecondsSinceEpoch}_'
          '${aleatorio.nextInt(0x7fffffff)}';
    } while (caixa.containsKey(id));
    await caixa.put(id, Uint8List.fromList(bytes));
    return id;
  }

  @override
  Future<void> eliminar(String id) async {
    if (id.isNotEmpty) await (await _caixa()).delete(id);
  }

  @override
  Future<Uint8List?> lerRecuperada() async {
    final recuperacao = _recuperacaoAndroid;
    if (recuperacao != null) await recuperacao;
    return (await _caixa()).get(_recuperada);
  }

  Future<void> guardarRecuperada(Uint8List bytes) async {
    await (await _caixa()).put(_recuperada, bytes);
  }

  @override
  Future<void> eliminarRecuperada() async {
    await (await _caixa()).delete(_recuperada);
  }
}

Future<void>? _recuperacaoAndroid;

void iniciarRecuperacaoFotografias() {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  _recuperacaoAndroid ??= _recuperarAndroid();
}

Future<void> _recuperarAndroid() async {
  try {
    final resposta = await ImagePicker().retrieveLostData();
    final ficheiros = resposta.files;
    if (ficheiros == null || ficheiros.isEmpty) return;
    final foto = await _lerFicheiro(ficheiros.first);
    await const FotosLocais().guardarRecuperada(foto);
  } catch (_) {
    // Uma seleção interrompida nunca impede a abertura da garagem.
  }
}

Future<Uint8List?> escolherFotografiaDaGaleria() async {
  final ficheiro = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1280,
    maxHeight: 1280,
    imageQuality: 80,
    requestFullMetadata: false,
  );
  if (ficheiro == null) return null;
  return _lerFicheiro(ficheiro);
}

Future<Uint8List> _lerFicheiro(XFile ficheiro) async {
  if (await ficheiro.length() > 12 * 1024 * 1024) {
    throw FalhaFotografia(
      t("Esta imagem é demasiado grande. Escolhe uma fotografia mais pequena."),
    );
  }
  return compute(normalizarFotografia, await ficheiro.readAsBytes());
}

Uint8List normalizarFotografia(Uint8List bytes) {
  if (bytes.isEmpty || bytes.length > 12 * 1024 * 1024) {
    throw FalhaFotografia(t("Escolhe uma fotografia até 12 MB."));
  }
  try {
    final decoder = img.findDecoderForData(bytes);
    final info = decoder?.startDecode(bytes);
    if (decoder == null ||
        info == null ||
        info.width <= 0 ||
        info.height <= 0 ||
        info.width * info.height > 20000000) {
      throw FalhaFotografia(
        t(
          "Não foi possível ler esta fotografia. Experimenta uma imagem JPG, PNG ou WebP mais pequena.",
        ),
      );
    }
    var foto = decoder.decodeFrame(0);
    if (foto == null) throw FormatException(t("Imagem inválida."));
    final orientacao = foto.exif.imageIfd.orientation;
    if (orientacao != null && orientacao != 1) foto = img.bakeOrientation(foto);
    if (foto.width > 1280 || foto.height > 1280) {
      foto = foto.width >= foto.height
          ? img.copyResize(
              foto,
              width: 1280,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              foto,
              height: 1280,
              interpolation: img.Interpolation.average,
            );
    }
    // A orientação já foi aplicada; não guardamos os dados EXIF da fotografia.
    foto.exif = img.ExifData();
    var resultado = img.encodeJpg(foto, quality: 76);
    if (resultado.length > 512 * 1024) {
      foto = foto.width >= foto.height
          ? img.copyResize(foto, width: min(foto.width, 640))
          : img.copyResize(foto, height: min(foto.height, 640));
      resultado = img.encodeJpg(foto, quality: 60);
    }
    if (resultado.length > 512 * 1024) {
      throw FalhaFotografia(
        t(
          "Não foi possível reduzir esta fotografia. Experimenta outra imagem.",
        ),
      );
    }
    return resultado;
  } on FalhaFotografia {
    rethrow;
  } catch (_) {
    throw FalhaFotografia(
      t(
        "Não foi possível ler esta fotografia. Experimenta uma imagem JPG, PNG ou WebP.",
      ),
    );
  }
}

Future<void> eliminarFotoSemInterromper(
  ArmazenamentoFotos fotos,
  String id,
) async {
  if (id.isEmpty) return;
  try {
    await fotos.eliminar(id);
  } catch (_) {
    // A eliminação do veículo já foi confirmada; a limpeza pode ser repetida.
  }
}
