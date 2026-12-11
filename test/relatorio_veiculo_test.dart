import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/relatorio_veiculo.dart';
import 'package:o_meu_pendura/revisao.dart';

void main() {
  final agora = DateTime(2030, 3, 30, 14, 5, 9);
  Veiculo exemplo() => Veiculo(
    nome: 'Carrinha',
    matricula: 'AA-00-BB',
    revisoes: [
      Revisao(
        id: 'r1',
        titulo: 'Óleo e filtros',
        data: DateTime(2030, 3, 1),
        valorCentimos: 10001,
      ),
      Revisao(
        id: 'r2',
        titulo: 'Afinação gratuita',
        data: DateTime(2030, 3, 30),
        valorCentimos: 0,
      ),
      Revisao(id: 'r3', titulo: 'Pneus', data: DateTime(2030, 3, 31)),
      Revisao(
        id: 'r4',
        titulo: 'Revisão anterior',
        data: DateTime(2029, 12, 31),
        valorCentimos: 25000,
      ),
    ],
    despesas: [
      Despesa(
        id: 'd1',
        descricao: 'Seguro',
        categoria: CategoriaDespesa.seguro,
        data: DateTime(2030, 3, 10),
        valorCentimos: 21500,
      ),
      Despesa(
        id: 'd2',
        descricao: 'Escovas',
        categoria: CategoriaDespesa.manutencao,
        data: DateTime(2030, 3, 30),
        valorCentimos: 2500,
      ),
      Despesa(
        id: 'd3',
        descricao: 'Inspeção antiga',
        categoria: CategoriaDespesa.inspecao,
        data: DateTime(2029, 1, 1),
        valorCentimos: 3500,
      ),
    ],
  );

  test('As datas limite são inclusivas e contam dias de calendário', () {
    final opcoes = OpcoesRelatorioVeiculo(
      desde: DateTime(2030, 3, 1, 23),
      ate: DateTime.utc(2030, 3, 30),
    );
    expect(opcoes.incluiData(DateTime(2030, 3, 1)), isTrue);
    expect(opcoes.incluiData(DateTime(2030, 3, 30, 23, 59)), isTrue);
    expect(opcoes.incluiData(DateTime(2030, 2, 28)), isFalse);
    expect(opcoes.incluiData(DateTime(2030, 3, 31)), isFalse);
  });

  test('O resumo soma intervenções e despesas adicionais uma única vez', () {
    final dados = DadosRelatorioVeiculo.preparar(
      exemplo(),
      OpcoesRelatorioVeiculo(
        desde: DateTime(2030),
        ate: DateTime(2030, 12, 31),
      ),
      agora,
    );
    expect(dados.intervencoes.map((r) => r.id), ['r3', 'r2', 'r1']);
    expect(dados.custoIntervencoes, 10001);
    expect(dados.custoAdicional, 24000);
    expect(dados.totalCentimos, 34001);
    expect(dados.intervencoesSemValor, 1);
    expect(dados.porCategoria[CategoriaDespesa.manutencao], 12501);
    expect(dados.porCategoria[CategoriaDespesa.seguro], 21500);
  });

  test('Todo o histórico inclui anos anteriores e um período vazio mantém listas vazias', () {
    final completo = DadosRelatorioVeiculo.preparar(
      exemplo(),
      const OpcoesRelatorioVeiculo(),
      agora,
    );
    expect(completo.intervencoes, hasLength(4));
    expect(completo.totalCentimos, 62501);
    final vazio = DadosRelatorioVeiculo.preparar(
      exemplo(),
      OpcoesRelatorioVeiculo(desde: DateTime(2040)),
      agora,
    );
    expect(vazio.intervencoes, isEmpty);
    expect(vazio.despesasAdicionais, isEmpty);
    expect(vazio.totalCentimos, 0);
  });

  test(
    'Excluir despesas conserva o histórico e retira os resumos monetários',
    () {
      final dados = DadosRelatorioVeiculo.preparar(
        exemplo(),
        const OpcoesRelatorioVeiculo(incluirDespesas: false),
        agora,
      );
      expect(dados.intervencoes, hasLength(4));
      expect(dados.despesasAdicionais, isEmpty);
      expect(dados.totalCentimos, 0);
      expect(dados.porCategoria.values.every((v) => v == 0), isTrue);
    },
  );

  test('VIN e observações são opcionais e ficam excluídos inicialmente', () {
    const opcoes = OpcoesRelatorioVeiculo();
    expect(opcoes.incluirIdentificacao, isFalse);
    expect(opcoes.incluirObservacoes, isFalse);
    expect(opcoes.incluirFotografia, isTrue);
    expect(opcoes.periodo, 'Todo o histórico');
    expect(
      OpcoesRelatorioVeiculo(ate: DateTime(2028, 2, 29)).periodo,
      'Até 29/02/2028',
    );
  });

  test('Rejeita um intervalo invertido antes de preparar o PDF', () {
    final opcoes = OpcoesRelatorioVeiculo(
      desde: DateTime(2031),
      ate: DateTime(2030),
    );
    expect(opcoes.validar, throwsFormatException);
    expect(
      () => DadosRelatorioVeiculo.preparar(exemplo(), opcoes, agora),
      throwsFormatException,
    );
  });

  test('Preparar um relatório não altera listas nem dados do veículo', () {
    final lista = [Revisao(id: 'r1', titulo: 'Óleo', data: agora)];
    final veiculo = Veiculo(nome: 'Moto', matricula: '', revisoes: lista);
    final antes = veiculo.toJson();
    final dados = DadosRelatorioVeiculo.preparar(
      veiculo,
      const OpcoesRelatorioVeiculo(),
      agora,
    );
    expect(veiculo.toJson(), antes);
    lista.clear();
    expect(dados.intervencoes, hasLength(1));
    expect(dados.veiculo.revisoes, hasLength(1));
    expect(() => dados.intervencoes.clear(), throwsUnsupportedError);
    expect(() => dados.porCategoria.clear(), throwsUnsupportedError);
  });

  test('O nome do PDF usa a matrícula e elimina separadores de caminhos', () {
    final dados = DadosRelatorioVeiculo.preparar(
      exemplo(),
      const OpcoesRelatorioVeiculo(),
      agora,
    );
    expect(dados.nomeFicheiro, 'relatorio_AA-00-BB_2030-03-30_140509.pdf');
    final especial = DadosRelatorioVeiculo.preparar(
      const Veiculo(nome: 'Barco / José: teste?', matricula: ''),
      const OpcoesRelatorioVeiculo(),
      agora,
    );
    expect(especial.nomeFicheiro.contains('/'), isFalse);
    expect(especial.nomeFicheiro.contains(':'), isFalse);
    expect(especial.nomeFicheiro.endsWith('.pdf'), isTrue);
  });
}
