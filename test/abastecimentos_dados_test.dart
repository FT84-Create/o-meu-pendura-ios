import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/abastecimento.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/relatorio_veiculo.dart';
import 'package:o_meu_pendura/resumo_ficha_veiculo.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

import 'apoio_copias.dart';

void main() {
  final registo = Abastecimento(
    id: 'energia-1',
    energia: EnergiaAbastecimento.gasoleo,
    data: DateTime(2030, 1, 3, 10),
    quantidadeMilesimos: 35250,
    valorCentimos: 6000,
    quilometros: 170000,
    completo: true,
  );
  final original = Veiculo(
    nome: 'Carro',
    matricula: 'AA-00-BB',
    abastecimentos: [registo],
  );

  Despesa antiga({String id = 'antiga', int custo = 6000, DateTime? data}) =>
      Despesa(
        id: id,
        descricao: 'Gasóleo da viagem',
        categoria: CategoriaDespesa.combustivel,
        data: data ?? DateTime(2030, 1, 3),
        valorCentimos: custo,
        observacoes: 'Notas da despesa original',
      );

  test('Completar uma despesa troca a origem pelo abastecimento sem duplicar o custo', () {
    final origem = antiga();
    final antes = const Veiculo(
      nome: 'Carro',
      matricula: '',
    ).comDespesas([origem]);
    final destino = Abastecimento.fromJson({
      ...registo.toJson(),
      'descricaoLivre': origem.descricao,
      'observacoes': origem.observacoes,
    });
    final depois = antes.converterDespesaEmAbastecimento(origem, destino);
    expect(antes.despesasEnergiaPendentes, hasLength(1));
    expect(antes.abastecimentos, isEmpty);
    expect(depois.despesasEnergiaPendentes, isEmpty);
    expect(depois.abastecimentos.single.descricaoLivre, origem.descricao);
    expect(depois.abastecimentos.single.observacoes, origem.observacoes);
    expect(
      despesasDosAbastecimentos(depois.abastecimentos).single.descricao,
      origem.descricao,
    );
    expect(
      ResumoFichaVeiculo.calcular(
        depois,
        DateTime(2030, 2),
      ).despesas.totalCentimos,
      6000,
    );
    expect(
      DadosRelatorioVeiculo.preparar(
        depois,
        const OpcoesRelatorioVeiculo(),
        DateTime(2030, 2),
      ).totalCentimos,
      6000,
    );
  });

  test('Valores iguais só são associados por escolha explícita ao registo existente', () {
    final origem = antiga();
    final antes = original.comDespesas([origem]);
    expect(correspondeADespesaEnergia(origem, registo), isTrue);
    expect(correspondeADespesaEnergia(antiga(custo: 5900), registo), isFalse);
    expect(
      correspondeADespesaEnergia(antiga(data: DateTime(2030, 1, 4)), registo),
      isFalse,
    );
    expect(
      ResumoFichaVeiculo.calcular(
        antes,
        DateTime(2030, 2),
      ).despesas.totalCentimos,
      12000,
    );
    final depois = antes.converterDespesaEmAbastecimento(origem, registo);
    expect(depois.abastecimentos, hasLength(1));
    expect(depois.abastecimentos.single.toJson(), registo.toJson());
    expect(depois.despesas, isEmpty);
    expect(
      ResumoFichaVeiculo.calcular(
        depois,
        DateTime(2030, 2),
      ).despesas.totalCentimos,
      6000,
    );
    expect(antes.despesas.single.toJson(), origem.toJson());
  });

  test('Associações inválidas ou repetidas conservam o estado anterior', () {
    final origem = antiga();
    final v = original.comDespesas([origem]);
    final desatualizada = antiga(custo: 5000);
    final alterado = Abastecimento.fromJson({
      ...registo.toJson(),
      'quantidadeMilesimos': 10000,
    });
    expect(
      () => v.converterDespesaEmAbastecimento(desatualizada, registo),
      throwsFormatException,
    );
    expect(
      () => v.converterDespesaEmAbastecimento(origem, alterado),
      throwsFormatException,
    );
    final outroDia = antiga(data: DateTime(2030, 1, 4));
    expect(
      () => original
          .comDespesas([outroDia])
          .converterDespesaEmAbastecimento(outroDia, registo),
      throwsFormatException,
    );
    final depois = v.converterDespesaEmAbastecimento(origem, registo);
    expect(
      () => depois.converterDespesaEmAbastecimento(origem, registo),
      throwsFormatException,
    );
    expect(v.despesas.single.toJson(), origem.toJson());
    expect(v.abastecimentos.single.toJson(), registo.toJson());
  });

  test('A conversão valida os limites antes de retirar a despesa antiga', () {
    final origem = antiga();
    final cheio = original
        .comAbastecimentos(
          List.generate(
            limiteAbastecimentosPorVeiculo,
            (i) => Abastecimento.fromJson({...registo.toJson(), 'id': 'a$i'}),
          ),
        )
        .comDespesas([origem]);
    expect(
      () => cheio.converterDespesaEmAbastecimento(origem, registo),
      throwsFormatException,
    );
    expect(cheio.despesas.single.toJson(), origem.toJson());
    final associado = cheio.converterDespesaEmAbastecimento(
      origem,
      cheio.abastecimentos.first,
    );
    expect(associado.abastecimentos, hasLength(limiteAbastecimentosPorVeiculo));
    expect(associado.despesas, isEmpty);
  });

  test('A descrição da despesa convertida sobrevive à cópia e restauro', () {
    final origem = antiga();
    final destino = Abastecimento.fromJson({
      ...registo.toJson(),
      'descricaoLivre': origem.descricao,
    });
    final v = const Veiculo(
      nome: 'Carro',
      matricula: '',
    ).comDespesas([origem]).converterDespesaEmAbastecimento(origem, destino);
    final dados = <String, Object>{
      'criadoEm': DateTime.utc(2030).toIso8601String(),
      'veiculos': [v.toJson()],
      'fotografias': <String, String>{},
      'documentos': <String, String>{},
    };
    final copia = lerCopiaSeguranca(codificarCopiaSeguranca(dados));
    expect(copia.numeroDespesas, 0);
    expect(copia.numeroAbastecimentos, 1);
    expect(
      copia.veiculos.single.abastecimentos.single.descricaoLivre,
      origem.descricao,
    );
    expect(copia.veiculos.single.toJson(), v.toJson());
    expect(
      () => Abastecimento.fromJson({...destino.toJson(), 'descricaoLivre': 12}),
      throwsFormatException,
    );
    expect(
      () => Abastecimento.fromJson({
        ...destino.toJson(),
        'descricaoLivre': 'a' * 121,
      }),
      throwsFormatException,
    );
  });

  test('Garagens antigas abrem e as novas preservam os registos em JSON', () {
    expect(Veiculo.fromJson({'nome': 'Antigo'}).abastecimentos, isEmpty);
    final copia = Veiculo.fromJson(jsonDecode(jsonEncode(original.toJson())));
    expect(copia.abastecimentos.single.toJson(), registo.toJson());
    expect(() => copia.abastecimentos.clear(), throwsUnsupportedError);
  });

  test('Todos os caminhos de edição conservam os abastecimentos', () {
    for (final v in [
      original.comDespesas(const []),
      original.comDocumentos(const []),
      original.comRevisoes(const []),
      original.comManutencoes(const []),
      original.comUtilizacao(const UtilizacaoVeiculo(quilometros: 180000)),
    ]) {
      expect(v.abastecimentos.single.toJson(), registo.toJson());
    }
  });

  test('Rejeita listas inválidas, ids repetidos e excesso de registos', () {
    expect(
      () => Veiculo.fromJson({...original.toJson(), 'abastecimentos': 'erro'}),
      throwsFormatException,
    );
    expect(
      () => Veiculo.fromJson({
        ...original.toJson(),
        'abastecimentos': [registo.toJson(), registo.toJson()],
      }),
      throwsFormatException,
    );
    expect(
      () => original.comAbastecimentos(
        List.generate(
          limiteAbastecimentosPorVeiculo + 1,
          (i) => Abastecimento.fromJson({...registo.toJson(), 'id': '$i'}),
        ),
      ),
      throwsFormatException,
    );
  });

  test(
    'Ficha e PDF somam energia, histórico e despesas manuais uma única vez',
    () {
      final v = original
          .comRevisoes([
            Revisao(
              id: 'r',
              titulo: 'Óleo',
              data: DateTime(2030, 1),
              valorCentimos: 10000,
            ),
          ])
          .comDespesas([
            Despesa(
              id: 'd',
              descricao: 'Seguro',
              categoria: CategoriaDespesa.seguro,
              data: DateTime(2030, 1),
              valorCentimos: 20000,
            ),
          ]);
      final ficha = ResumoFichaVeiculo.calcular(v, DateTime(2030, 2));
      final pdf = DadosRelatorioVeiculo.preparar(
        v,
        const OpcoesRelatorioVeiculo(),
        DateTime(2030, 2),
      );
      expect(ficha.despesas.totalCentimos, 36000);
      expect(ficha.despesas.numeroRegistos, 3);
      expect(pdf.totalCentimos, 36000);
      expect(pdf.custoAbastecimentos, 6000);
      expect(pdf.despesasAdicionais, hasLength(1));
      expect(pdf.porCategoria[CategoriaDespesa.combustivel], 6000);
      expect(v.despesas, hasLength(1));
    },
  );

  test(
    'O PDF respeita o período e a exclusão de valores também para energia',
    () {
      final semValores = DadosRelatorioVeiculo.preparar(
        original,
        const OpcoesRelatorioVeiculo(incluirDespesas: false),
        DateTime(2030, 2),
      );
      expect(semValores.totalCentimos, 0);
      expect(semValores.custoAbastecimentos, 0);
      expect(semValores.abastecimentos, hasLength(1));
      final fora = DadosRelatorioVeiculo.preparar(
        original,
        OpcoesRelatorioVeiculo(desde: DateTime(2030, 2, 1)),
        DateTime(2030, 2),
      );
      expect(fora.abastecimentos, isEmpty);
      expect(fora.totalCentimos, 0);
    },
  );

  test('Um ciclo do relatório pode começar antes do período escolhido', () {
    final v = original.comAbastecimentos([
      Abastecimento.fromJson({
        ...registo.toJson(),
        'id': 'antes',
        'data': DateTime(2029, 12, 31, 12).toIso8601String(),
        'quilometros': 169500,
      }),
      registo,
    ]);
    final dados = DadosRelatorioVeiculo.preparar(
      v,
      OpcoesRelatorioVeiculo(
        desde: DateTime(2030, 1),
        ate: DateTime(2030, 1, 31),
      ),
      DateTime(2030, 2),
    );
    expect(dados.abastecimentos, hasLength(1));
    expect(dados.ciclosConsumo, hasLength(1));
    expect(dados.ciclosConsumo.single.consumo, closeTo(7.05, 1e-9));
  });

  test(
    'Exportação e restauro preservam energia, ficheiros e dados anteriores',
    () async {
      final fotos = FotosMemoriaCopia();
      final documentos = DocumentosMemoriaCopia();
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      final servico = ServicoCopiasSeguranca(
        fotos: fotos,
        documentos: documentos,
      );
      final veiculo = veiculoCopia().comAbastecimentos([registo]);
      final copia = lerCopiaSeguranca(await servico.exportar([veiculo]));
      expect(copia.numeroAbastecimentos, 1);
      expect(copia.numeroDespesas, 0);
      final restaurados = await servico.restaurar(copia, guardar: (_) async {});
      expect(
        restaurados.single.abastecimentos.single.toJson(),
        registo.toJson(),
      );
      expect(
        restaurados.single.revisoes.single.titulo,
        veiculo.revisoes.single.titulo,
      );
      expect(restaurados.single.fotoId, isNot('foto-original'));
    },
  );

  test(
    'Uma falha de restauro mantém a garagem anterior com os seus registos',
    () async {
      final servico = ServicoCopiasSeguranca(
        fotos: FotosMemoriaCopia(),
        documentos: DocumentosMemoriaCopia(),
      );
      final copia = lerCopiaSeguranca(await servico.exportar([original]));
      await expectLater(
        servico.restaurar(
          copia,
          guardar: (_) async {
            throw StateError('Falha');
          },
        ),
        throwsStateError,
      );
      expect(original.abastecimentos.single.toJson(), registo.toJson());
    },
  );
}
