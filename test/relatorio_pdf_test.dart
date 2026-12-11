import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/relatorio_veiculo.dart';
import 'package:o_meu_pendura/relatorio_veiculo_pdf.dart';
import 'package:o_meu_pendura/revisao.dart';

void main() {
  late Uint8List normal, negrito;
  setUpAll(() async {
    normal = await File('assets/fonts/manrope/Manrope-Regular.ttf')
        .readAsBytes();
    negrito = await File('assets/fonts/manrope/Manrope-Bold.ttf').readAsBytes();
  });

  test('O relatório conserva os bytes originais sem depender do chamador', () {
    final origem = Uint8List.fromList([37, 80, 68, 70, 45]);
    final pdf = RelatorioPdf(nome: 'teste.pdf', bytes: origem);
    origem[0] = 0;
    expect(pdf.bytes, [37, 80, 68, 70, 45]);
    expect(() => pdf.bytes[0] = 0, throwsUnsupportedError);
  });

  test('Cada leitor recebe uma cópia própria sem alterar o relatório', () {
    final pdf = RelatorioPdf(
      nome: 'teste.pdf',
      bytes: Uint8List.fromList([37, 80, 68, 70, 45]),
    );
    final primeira = pdf.copiarBytes();
    final segunda = pdf.copiarBytes();
    expect(identical(primeira, segunda), isFalse);
    primeira[0] = 0;
    expect(pdf.bytes, [37, 80, 68, 70, 45]);
    expect(segunda, pdf.bytes);
    expect(primeira.offsetInBytes, 0);
    expect(primeira.buffer.lengthInBytes, primeira.length);
  });

  Future<RelatorioPdf> gerar(
    Veiculo veiculo, {
    OpcoesRelatorioVeiculo opcoes = const OpcoesRelatorioVeiculo(),
    Uint8List? foto,
  }) => gerarPdfRelatorioVeiculo(
    dados: DadosRelatorioVeiculo.preparar(
      veiculo,
      opcoes,
      DateTime(2030, 3, 30),
    ),
    fonteRegular: normal,
    fonteNegrito: negrito,
    fotografia: foto,
  );

  test(
    'Gera um PDF também para um veículo sem leituras ou histórico',
    () async {
      final pdf = await gerar(
        const Veiculo(nome: 'Moto de água', matricula: 'PT-123'),
      );
      expect(ascii.decode(pdf.bytes.take(5).toList()), '%PDF-');
      expect(pdf.bytes.length, greaterThan(1000));
      expect(pdf.nome.endsWith('.pdf'), isTrue);
      expect(() => pdf.bytes[0] = 0, throwsUnsupportedError);
    },
  );

  test(
    'Pagina intervenções com textos extensos sem cortar o histórico',
    () async {
      final veiculo = Veiculo(
        nome: 'BMW 318d',
        matricula: 'AA-00-BB',
        revisoes: [
          for (var i = 0; i < 35; i++)
            Revisao(
              id: 'r$i',
              titulo: 'Intervenção $i',
              data: DateTime(2030, 1, 1 + i),
              materiais: '${'Material aplicado; ' * 70}\n${'X' * 1800}',
              trabalhos: 'Verificação e afinação dos componentes. ' * 60,
              observacoes: 'Notas da oficina. ' * 40,
              quilometros: 170000 + i,
              valorCentimos: 10000 + i,
            ),
        ],
      );
      final pdf = await gerar(
        veiculo,
        opcoes: const OpcoesRelatorioVeiculo(incluirObservacoes: true),
      );
      expect(ascii.decode(pdf.bytes.take(5).toList()), '%PDF-');
      expect(pdf.bytes.length, greaterThan(5000));
    },
  );

  test('Uma fotografia inválida não impede gerar o PDF', () async {
    final pdf = await gerar(
      const Veiculo(nome: 'Carro', matricula: ''),
      foto: Uint8List.fromList([1, 2, 3]),
    );
    expect(ascii.decode(pdf.bytes.take(5).toList()), '%PDF-');
  });
}
