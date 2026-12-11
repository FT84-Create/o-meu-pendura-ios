import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'fotografias.dart';
import 'garagem_storage.dart';
import 'relatorio_veiculo.dart';
import 'relatorio_veiculo_pdf.dart';
import 'regiao_app.dart';

typedef GerarRelatorioVeiculo = Future<RelatorioPdf> Function(
  Veiculo veiculo,
  OpcoesRelatorioVeiculo opcoes,
  DateTime agora,
);

class ServicoRelatorioVeiculo {
  const ServicoRelatorioVeiculo({this.fotos = const FotosLocais()});
  final ArmazenamentoFotos fotos;

  Future<RelatorioPdf> gerar(
    Veiculo veiculo,
    OpcoesRelatorioVeiculo opcoes,
    DateTime agora,
  ) async {
    final regiao = regiaoApp;
    final dados = DadosRelatorioVeiculo.preparar(veiculo, opcoes, agora);
    final normal = await rootBundle.load(
      'assets/fonts/manrope/Manrope-Regular.ttf',
    );
    final negrito = await rootBundle.load(
      'assets/fonts/manrope/Manrope-Bold.ttf',
    );
    Uint8List? fotografia;
    if (opcoes.incluirFotografia && veiculo.fotoId.isNotEmpty) {
      try {
        fotografia = await fotos.ler(veiculo.fotoId);
      } catch (_) {
        fotografia = null;
      }
    }
    return compute(
      _gerar,
      _PedidoRelatorio(
        dados,
        normal.buffer.asUint8List(normal.offsetInBytes, normal.lengthInBytes),
        negrito.buffer.asUint8List(
          negrito.offsetInBytes,
          negrito.lengthInBytes,
        ),
        fotografia,
        regiao,
      ),
    );
  }
}

class _PedidoRelatorio {
  const _PedidoRelatorio(
    this.dados,
    this.normal,
    this.negrito,
    this.fotografia,
    this.regiao,
  );
  final DadosRelatorioVeiculo dados;
  final Uint8List normal, negrito;
  final Uint8List? fotografia;
  final RegiaoApp regiao;
}

Future<RelatorioPdf> _gerar(_PedidoRelatorio pedido) => comRegiaoApp(
  pedido.regiao,
  () => gerarPdfRelatorioVeiculo(
    dados: pedido.dados,
    fonteRegular: pedido.normal,
    fonteNegrito: pedido.negrito,
    fotografia: pedido.fotografia,
  ),
);
