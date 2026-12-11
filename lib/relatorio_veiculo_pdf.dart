import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'despesa.dart';
import 'relatorio_veiculo.dart';
import 'revisao.dart';
import 'tipo_veiculo.dart';
import 'utilizacao_veiculo.dart';
import 'abastecimento.dart';

class RelatorioPdf {
  RelatorioPdf({required this.nome, required Uint8List bytes})
    : bytes = Uint8List.fromList(bytes).asUnmodifiableView();
  final String nome;
  final Uint8List bytes;

  // Os plugins web precisam de um Uint8Array próprio, em vez da vista
  // imutável que o compilador de desenvolvimento usa internamente.
  Uint8List copiarBytes() => Uint8List.fromList(bytes);
}

Future<RelatorioPdf> gerarPdfRelatorioVeiculo({
  required DadosRelatorioVeiculo dados,
  required Uint8List fonteRegular,
  required Uint8List fonteNegrito,
  Uint8List? fotografia,
}) async {
  final normal = pw.Font.ttf(ByteData.sublistView(fonteRegular));
  final negrito = pw.Font.ttf(ByteData.sublistView(fonteNegrito));
  final tema = pw.ThemeData.withFont(
    base: normal,
    bold: negrito,
    italic: normal,
    boldItalic: negrito,
  );
  final pdf = pw.Document(
    title: t("Relatório do veículo - {p0}", [dados.veiculo.nome]),
    author: 'O Meu Pendura',
    creator: 'O Meu Pendura',
    theme: tema,
  );
  const verde = PdfColor.fromInt(0xFF007F6D);
  const tinta = PdfColor.fromInt(0xFF182D38);
  const cinzento = PdfColor.fromInt(0xFF5A6C76);
  const linha = PdfColor.fromInt(0xFFDCE5E8);
  const fundo = PdfColor.fromInt(0xFFF1F6F5);
  pw.TextStyle estilo({
    double tamanho = 10,
    bool forte = false,
    PdfColor cor = tinta,
  }) => pw.TextStyle(
    fontSize: tamanho,
    fontWeight: forte ? pw.FontWeight.bold : pw.FontWeight.normal,
    color: cor,
    lineSpacing: 3,
  );
  pw.Widget texto(
    String valor, {
    double tamanho = 10,
    bool forte = false,
    PdfColor cor = tinta,
  }) => pw.Text(
    valor,
    style: estilo(tamanho: tamanho, forte: forte, cor: cor),
  );

  // Blocos curtos permitem continuar textos extensos na página seguinte.
  Iterable<pw.Widget> campo(String rotulo, String valor) sync* {
    final conteudo = valor.trim().replaceAll(
      RegExp(r'[\x00-\x08\x0B\x0C\x0E-\x1F]'),
      '',
    );
    if (conteudo.isEmpty) {
      return;
    }
    var primeiro = true;
    for (var inicio = 0; inicio < conteudo.length;) {
      var fim = (inicio + 700).clamp(0, conteudo.length).toInt();
      if (fim < conteudo.length) {
        final espaco = conteudo.lastIndexOf(RegExp(r'\s'), fim);
        if (espaco > inicio + 350) {
          fim = espaco + 1;
        }
        // Não separar as duas unidades de um carácter fora do plano básico.
        if (fim > inicio &&
            conteudo.codeUnitAt(fim - 1) >= 0xD800 &&
            conteudo.codeUnitAt(fim - 1) <= 0xDBFF) {
          fim--;
        }
      }
      final bloco = texto(conteudo.substring(inicio, fim));
      if (primeiro) {
        yield pw.Container(
          padding: const pw.EdgeInsets.only(top: 6),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              texto(rotulo, tamanho: 9, forte: true, cor: cinzento),
              bloco,
            ],
          ),
        );
        primeiro = false;
      } else {
        yield bloco;
      }
      inicio = fim;
    }
  }

  Iterable<pw.Widget> tituloSecao(
    String titulo, {
    String? apoio,
    double espacoMinimo = 90,
  }) sync* {
    yield pw.NewPage(freeSpace: espacoMinimo);
    yield pw.SizedBox(height: 20);
    yield pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: linha)),
      ),
      child: texto(titulo, tamanho: 15, forte: true),
    );
    if (apoio != null) {
      yield pw.Padding(
        padding: const pw.EdgeInsets.only(top: 6),
        child: texto(apoio, tamanho: 9, cor: cinzento),
      );
    }
    yield pw.SizedBox(height: 10);
  }

  pw.Widget indicador(String titulo, String valor) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: const pw.BoxDecoration(color: fundo),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          texto(titulo, tamanho: 8, cor: cinzento),
          pw.SizedBox(height: 6),
          texto(valor, tamanho: 17, forte: true, cor: verde),
        ],
      ),
    ),
  );

  pw.Widget pares(List<List<String>> valores) => pw.Table(
    columnWidths: {
      0: const pw.FixedColumnWidth(125),
      1: const pw.FlexColumnWidth(),
    },
    children: [
      for (final par in valores)
        pw.TableRow(
          children: [
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(0, 3, 10, 5),
              child: texto(par[0], tamanho: 9, cor: cinzento),
            ),
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 3, bottom: 5),
              child: texto(par[1], tamanho: 9),
            ),
          ],
        ),
    ],
  );

  pw.ImageProvider? imagem;
  if (dados.opcoes.incluirFotografia &&
      fotografia != null &&
      fotografia.isNotEmpty) {
    // Uma fotografia indisponível não deve impedir o relatório dos registos.
    try {
      imagem = pw.MemoryImage(fotografia);
    } catch (_) {
      imagem = null;
    }
  }
  final veiculo = dados.veiculo;
  final utilizacao = veiculo.utilizacao;
  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.fromLTRB(40, 36, 40, 36),
      maxPages: 500,
      header: (context) => pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 14),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            texto('O MEU PENDURA', tamanho: 10, forte: true, cor: verde),
            texto(t("RELATÓRIO DO VEÍCULO"), tamanho: 8, cor: cinzento),
          ],
        ),
      ),
      footer: (context) => pw.Container(
        padding: const pw.EdgeInsets.only(top: 10),
        decoration: const pw.BoxDecoration(
          border: pw.Border(top: pw.BorderSide(color: linha)),
        ),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            texto(
              t("Gerado em {p0} | O Meu Pendura", [
                dataRelatorio(dados.geradoEm),
              ]),
              tamanho: 8,
              cor: cinzento,
            ),
            texto(
              t("Página {p0} de {p1}", [
                context.pageNumber,
                context.pagesCount,
              ]),
              tamanho: 8,
              cor: cinzento,
            ),
          ],
        ),
      ),
      build: (context) => [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  texto(veiculo.nome, tamanho: 25, forte: true),
                  pw.SizedBox(height: 8),
                  texto(
                    veiculo.matricula.isEmpty
                        ? t("Matrícula / registo por definir")
                        : veiculo.matricula,
                    tamanho: 13,
                    forte: true,
                    cor: verde,
                  ),
                  pw.SizedBox(height: 6),
                  texto(
                    veiculo.tipo?.rotulo ?? t("Tipo por definir"),
                    cor: cinzento,
                  ),
                ],
              ),
            ),
            if (imagem != null) ...[
              pw.SizedBox(width: 16),
              pw.ClipRRect(
                horizontalRadius: 8,
                verticalRadius: 8,
                child: pw.Image(
                  imagem,
                  width: 140,
                  height: 88,
                  fit: pw.BoxFit.cover,
                ),
              ),
            ],
          ],
        ),
        pw.SizedBox(height: 18),
        texto(
          t("Período dos registos: {p0}", [dados.opcoes.periodo]),
          forte: true,
        ),
        pw.SizedBox(height: 4),
        texto(
          t("Relatório baseado nos registos introduzidos na app."),
          tamanho: 9,
          cor: cinzento,
        ),
        pw.SizedBox(height: 16),
        pw.Row(
          children: [
            indicador(
              t("INTERVENÇÕES NO PERÍODO"),
              '${dados.intervencoes.length}',
            ),
            if (dados.opcoes.incluirDespesas) ...[
              pw.SizedBox(width: 12),
              indicador(
                t("TOTAL REGISTADO"),
                formatarValorRevisao(dados.totalCentimos),
              ),
            ],
          ],
        ),
        ...tituloSecao(
          t("Dados atuais"),
          apoio: t("Informação guardada à data de geração do relatório."),
        ),
        pares([
          if (dados.opcoes.incluirIdentificacao &&
              veiculo.numeroIdentificacao.isNotEmpty)
            [
              veiculo.tipo?.rotuloIdentificacao ?? t(rotuloIdentificacaoPadrao),
              veiculo.numeroIdentificacao,
            ],
          [
            regiaoApp.britanico ? t('Milhas') : t('Quilómetros'),
            utilizacao.quilometros == null
                ? t("Por registar")
                : '${formatarKmUtilizacao(utilizacao.quilometros!)} $simboloDistanciaApp'
                      '${utilizacao.quilometrosEm == null ? '' : ' (${dataRelatorio(utilizacao.quilometrosEm!)})'}',
          ],
          [
            t("Horas"),
            utilizacao.horas == null
                ? t("Por registar")
                : '${formatarHorasUtilizacao(utilizacao.horas!)} h'
                      '${utilizacao.horasEm == null ? '' : ' (${dataRelatorio(utilizacao.horasEm!)})'}',
          ],
          [
            t("Seguro até"),
            veiculo.seguroAte == null
                ? t("Por definir")
                : dataRelatorio(veiculo.seguroAte!),
          ],
          [
            t("Próxima inspeção"),
            veiculo.proximaInspecao == null
                ? t("Por definir")
                : dataRelatorio(veiculo.proximaInspecao!),
          ],
        ]),
        if (dados.opcoes.incluirDespesas) ...[
          ...tituloSecao(t("Resumo de despesas")),
          pares([
            [
              t("Intervenções com valor"),
              formatarValorRevisao(dados.custoIntervencoes),
            ],
            [
              t("Despesas adicionais"),
              formatarValorRevisao(dados.custoAdicional),
            ],
            if (dados.abastecimentos.isNotEmpty)
              [
                t("Abastecimentos e cargas"),
                formatarValorRevisao(dados.custoAbastecimentos),
              ],
            [t("Total registado"), formatarValorRevisao(dados.totalCentimos)],
          ]),
          if (dados.intervencoesSemValor > 0)
            pw.Padding(
              padding: const pw.EdgeInsets.only(top: 6),
              child: texto(
                t("{p0} {p1}; o total pode não refletir todos os custos.", [
                  dados.intervencoesSemValor,
                  dados.intervencoesSemValor == 1
                      ? t("intervenção sem valor registado")
                      : t("intervenções sem valor registado"),
                ]),
                tamanho: 9,
                cor: cinzento,
              ),
            ),
          pw.SizedBox(height: 8),
          pares([
            for (final categoria in CategoriaDespesa.values)
              if (dados.porCategoria[categoria]! > 0)
                [
                  categoria.rotulo,
                  formatarValorRevisao(dados.porCategoria[categoria]!),
                ],
          ]),
        ],
        ...tituloSecao(
          t("Histórico de intervenções"),
          apoio: t("Da mais recente para a mais antiga."),
          espacoMinimo: dados.intervencoes.isEmpty ? 90 : 300,
        ),
        if (dados.intervencoes.isEmpty)
          texto(t("Não há intervenções neste período."), cor: cinzento),
        for (var i = 0; i < dados.intervencoes.length; i++) ...[
          pw.NewPage(freeSpace: 200),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(vertical: 8),
            child: texto(
              '${i + 1}. ${dados.intervencoes[i].titulo}',
              tamanho: 12,
              forte: true,
              cor: verde,
            ),
          ),
          texto(
            [
              dataRelatorio(dados.intervencoes[i].data),
              if (dados.intervencoes[i].quilometros case final km?)
                '${formatarKmUtilizacao(km)} $simboloDistanciaApp',
              if (dados.intervencoes[i].horas case final horas?)
                '${formatarHorasUtilizacao(horas)} h',
              if (dados.opcoes.incluirDespesas)
                dados.intervencoes[i].valorCentimos == null
                    ? 'Valor por registar'
                    : formatarValorRevisao(
                        dados.intervencoes[i].valorCentimos!,
                      ),
            ].join(' | '),
            tamanho: 9,
            forte: true,
          ),
          ...campo(t("Oficina"), dados.intervencoes[i].oficina),
          ...campo(t("Trabalhos realizados"), dados.intervencoes[i].trabalhos),
          ...campo(t("Material aplicado"), dados.intervencoes[i].materiais),
          ...campo(
            t("Referência da fatura"),
            dados.intervencoes[i].numeroFatura,
          ),
          if (dados.opcoes.incluirObservacoes)
            ...campo(t("Observações"), dados.intervencoes[i].observacoes),
          pw.SizedBox(height: 8),
          pw.Divider(color: linha, thickness: 0.5, height: 8),
        ],
        if (dados.abastecimentos.isNotEmpty) ...[
          ...tituloSecao(
            t("Abastecimentos e carregamentos"),
            apoio: t("{p0} registos no período escolhido.", [
              dados.abastecimentos.length,
            ]),
            espacoMinimo: 200,
          ),
          if (dados.ciclosConsumo.isNotEmpty) ...[
            texto(t("Consumos estimados"), forte: true),
            texto(
              t(
                "Médias dos ciclos terminados no período. Os kWh do carregador ou da fatura podem incluir perdas.",
              ),
              tamanho: 9,
              cor: cinzento,
            ),
            for (final e in EnergiaAbastecimento.values)
              for (final u in UnidadeUtilizacao.values)
                if (consumoMedio(
                      dados.ciclosConsumo.where(
                        (c) => c.fim.energia == e && c.unidade == u,
                      ),
                    )
                    case final media?)
                  texto(
                    '${e.rotulo}: ${formatarConsumoApp(media, horas: u == UnidadeUtilizacao.horas, eletrico: e == EnergiaAbastecimento.eletricidade)}',
                    tamanho: 9,
                  ),
            pw.SizedBox(height: 10),
          ],
          for (final r in dados.abastecimentos) ...[
            pw.NewPage(freeSpace: 120),
            texto(r.descricao, forte: true, cor: verde),
            if (r.descricaoLivre.isNotEmpty) texto(r.descricaoLivre),
            texto(
              [
                dataRelatorio(r.data),
                if (r.quilometros case final km?)
                  '${formatarKmUtilizacao(km)} $simboloDistanciaApp',
                if (r.horas case final h?) '${formatarHorasUtilizacao(h)} h',
                if (dados.opcoes.incluirDespesas)
                  formatarValorRevisao(r.valorCentimos),
              ].join(' | '),
              tamanho: 9,
            ),
            texto(r.referencia, tamanho: 9, cor: cinzento),
            if (r.reiniciarConsumo)
              texto(t("Início de nova sequência de consumo."), tamanho: 9),
            if (r.local.isNotEmpty) ...campo(t("Local"), r.local),
            if (dados.opcoes.incluirObservacoes)
              ...campo(t("Observações"), r.observacoes),
            pw.SizedBox(height: 8),
          ],
        ],
        if (dados.opcoes.incluirDespesas) ...[
          ...tituloSecao(
            t("Despesas adicionais"),
            apoio: t(
              "As intervenções e os registos de energia já estão discriminados e são somados uma única vez no resumo.",
            ),
            espacoMinimo: dados.despesasAdicionais.isEmpty ? 90 : 180,
          ),
          if (dados.despesasAdicionais.isEmpty)
            texto(
              t("Não há despesas adicionais neste período."),
              cor: cinzento,
            ),
          for (final despesa in dados.despesasAdicionais) ...[
            pw.NewPage(
              freeSpace:
                  dados.opcoes.incluirObservacoes &&
                      despesa.observacoes.isNotEmpty
                  ? 70
                  : 40,
            ),
            texto(despesa.descricao, forte: true),
            texto(
              '${dataRelatorio(despesa.data)} | ${despesa.categoria.rotulo} | ${formatarValorRevisao(despesa.valorCentimos)}',
              tamanho: 9,
              cor: cinzento,
            ),
            if (dados.opcoes.incluirObservacoes)
              ...campo(t("Observações"), despesa.observacoes),
            pw.SizedBox(height: 10),
          ],
        ],
      ],
    ),
  );
  return RelatorioPdf(nome: dados.nomeFicheiro, bytes: await pdf.save());
}
