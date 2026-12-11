import 'idiomas_app.dart';

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:pdfrx/pdfrx.dart';
import 'package:tesseract_ocr/ocr_engine_config.dart';
import 'package:tesseract_ocr/tesseract_ocr.dart';

import 'documentos_revisao.dart';
import 'ocr_ficheiro.dart';
import 'revisao.dart';

class ResultadoLeituraRevisao {
  const ResultadoLeituraRevisao(this.texto, {this.aviso = ''});
  final String texto;
  final String aviso;
}

typedef LerDocumentoRevisao = Future<ResultadoLeituraRevisao> Function(
  DocumentoEscolhido documento,
);

Uint8List prepararImagemDocumento(Uint8List bytes) {
  final decoder = img.findDecoderForData(bytes);
  final info = decoder?.startDecode(bytes);
  if (info == null ||
      info.width <= 0 ||
      info.height <= 0 ||
      info.width * info.height > 20000000) {
    throw FalhaDocumento(
      t(
        "Não foi possível ler esta imagem. Escolhe uma fotografia com até 20 megapíxeis.",
      ),
    );
  }
  final descodificada = decoder!.decodeFrame(0);
  if (descodificada == null) {
    throw FalhaDocumento(t("Esta imagem não está num formato suportado."));
  }
  var imagem = img.bakeOrientation(descodificada);
  if (math.max(imagem.width, imagem.height) > 2200) {
    imagem = img.copyResize(
      imagem,
      width: imagem.width >= imagem.height ? 2200 : null,
      height: imagem.height > imagem.width ? 2200 : null,
      interpolation: img.Interpolation.average,
    );
  }
  imagem.exif = img.ExifData();
  return img.encodePng(imagem);
}

Future<String> _lerImagem(Uint8List bytes) => comImagemOcr(bytes, (caminho) {
  return TesseractOcr.extractText(
    caminho,
    config: const OCRConfig(
      language: 'por+eng',
      engine: OCREngine.tesseract,
      options: {'tessedit_pageseg_mode': '3'},
    ),
  );
});

Future<ResultadoLeituraRevisao> extrairTextoRevisao(
  DocumentoEscolhido documento,
) async {
  if (identificarDocumento(documento.bytes) != documento.tipo) {
    throw FalhaDocumento(
      t("O formato do documento não corresponde ao ficheiro."),
    );
  }
  if (documento.tipo != TipoDocumentoRevisao.pdf) {
    final png = await compute(prepararImagemDocumento, documento.bytes);
    final texto = await _lerImagem(png);
    return ResultadoLeituraRevisao(_limitarTexto(texto));
  }
  await pdfrxFlutterInitialize();
  final pdf = await PdfDocument.openData(documento.bytes);
  try {
    final textos = <String>[];
    // Limite explícito para evitar operações muito longas em documentos extensos.
    const limitePaginas = 5;
    final quantidade = math.min(pdf.pages.length, limitePaginas);
    for (final pagina in pdf.pages.take(quantidade)) {
      var texto = (await pagina.loadText())?.fullText.trim() ?? '';
      if (texto.length < 40) {
        final proporcao = 1800 / math.max(pagina.width, pagina.height);
        final largura = (pagina.width * proporcao)
            .round()
            .clamp(1, 1800)
            .toInt();
        final altura = (pagina.height * proporcao)
            .round()
            .clamp(1, 1800)
            .toInt();
        final imagem = await pagina.render(
          width: largura,
          height: altura,
          fullWidth: largura.toDouble(),
          fullHeight: altura.toDouble(),
          backgroundColor: 0xffffffff,
        );
        if (imagem == null) {
          throw FalhaDocumento(
            t(
              "Não foi possível ler uma página do PDF. Podes guardar o documento e preencher a intervenção manualmente.",
            ),
          );
        }
        try {
          final pixels = imagem.pixels;
          final png = img.encodePng(
            img.Image.fromBytes(
              width: imagem.width,
              height: imagem.height,
              bytes: pixels.buffer,
              bytesOffset: pixels.offsetInBytes,
              numChannels: 4,
              order: img.ChannelOrder.bgra,
            ),
          );
          texto = await _lerImagem(png);
        } finally {
          imagem.dispose();
        }
      }
      textos.add(texto);
    }
    return ResultadoLeituraRevisao(
      _limitarTexto(textos.join('\n')),
      aviso: pdf.pages.length > limitePaginas
          ? t(
              "Foram lidas as primeiras {p0} páginas de {p1}. O documento completo fica guardado. Confirma as restantes páginas.",
              [limitePaginas, pdf.pages.length],
            )
          : '',
    );
  } finally {
    await pdf.dispose();
  }
}

String _limitarTexto(String texto) =>
    texto.length > 20000 ? texto.substring(0, 20000) : texto;
