import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/resumo_ficha_veiculo.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  final hoje = DateTime(2030, 3, 30, 23, 59);

  test('Veículo antigo mostra dados em falta e despesas registadas a zero', () {
    final veiculo = Veiculo.fromJson({'nome': 'Moto'});
    final resumo = ResumoFichaVeiculo.calcular(veiculo, hoje);
    expect(resumo.ano, 2030);
    expect(resumo.despesas.totalCentimos, 0);
    expect(resumo.intervencoesSemValor, 0);
    expect(resumo.manutencoes, isEmpty);
    expect(resumo.prazos.map((p) => p.dias), [null, null]);
    expect(veiculo.utilizacao.temLeituras, isFalse);
  });

  test(
    'Prazos contam dias de calendário e colocam os ultrapassados primeiro',
    () {
      final veiculo = Veiculo(
        nome: 'Carro',
        matricula: '',
        seguroAte: DateTime(2030, 4, 1),
        proximaInspecao: DateTime(2030, 3, 29),
      );
      final resumo = ResumoFichaVeiculo.calcular(veiculo, hoje);
      expect(resumo.prazos.map((p) => p.tipo), [
        TipoPrazoFicha.inspecao,
        TipoPrazoFicha.seguro,
      ]);
      expect(resumo.prazos.map((p) => p.dias), [-1, 2]);
      expect(
        ResumoFichaVeiculo.calcular(
          veiculo,
          DateTime.utc(2030, 3, 30),
        ).prazos.map((p) => p.dias),
        [-1, 2],
      );
    },
  );

  test('Uma data definida vem antes de uma data em falta, incluindo no ano seguinte', () {
    final veiculo = Veiculo(
      nome: 'Carro',
      matricula: '',
      proximaInspecao: DateTime(2031, 1, 1),
    );
    final resumo = ResumoFichaVeiculo.calcular(
      veiculo,
      DateTime(2030, 12, 31, 23),
    );
    expect(resumo.prazos.first.tipo, TipoPrazoFicha.inspecao);
    expect(resumo.prazos.first.dias, 1);
    expect(resumo.prazos.last.data, isNull);
  });

  test(
    'Soma apenas o ano atual e não duplica os valores derivados do histórico',
    () {
      final veiculo = Veiculo(
        nome: 'Carro',
        matricula: '',
        despesas: [
          Despesa(
            id: 'd1',
            descricao: 'Seguro',
            categoria: CategoriaDespesa.seguro,
            data: hoje,
            valorCentimos: 21500,
          ),
          Despesa(
            id: 'd2',
            descricao: 'Seguro antigo',
            categoria: CategoriaDespesa.seguro,
            data: DateTime(2029),
            valorCentimos: 20000,
          ),
        ],
        revisoes: [
          Revisao(id: 'r1', titulo: 'Óleo', data: hoje, valorCentimos: 10001),
          Revisao(
            id: 'r2',
            titulo: 'Ajuste gratuito',
            data: hoje,
            valorCentimos: 0,
          ),
          Revisao(id: 'r3', titulo: 'Pneus', data: hoje),
          Revisao(id: 'r4', titulo: 'Intervenção antiga', data: DateTime(2029)),
        ],
      );
      final resumo = ResumoFichaVeiculo.calcular(veiculo, hoje);
      expect(resumo.despesas.totalCentimos, 31501);
      expect(resumo.despesas.numeroRegistos, 3);
      expect(resumo.intervencoesSemValor, 1);
      expect(veiculo.despesas, hasLength(2));
      expect(
        ResumoFichaVeiculo.calcular(veiculo, hoje).despesas.totalCentimos,
        31501,
      );
    },
  );

  test(
    'Prioriza manutenção atingida por km mesmo quando a data é distante',
    () {
      final veiculo = Veiculo(
        nome: 'Carro',
        matricula: '',
        utilizacao: const UtilizacaoVeiculo(quilometros: 170000),
        manutencoes: [
          ManutencaoPlaneada(
            id: 'p1',
            titulo: 'Por data',
            data: DateTime(2030, 4, 2),
          ),
          ManutencaoPlaneada(
            id: 'p2',
            titulo: 'Por km',
            data: DateTime(2031),
            quilometros: 169000,
          ),
          const ManutencaoPlaneada(id: 'p3', titulo: 'Por horas', horas: 500),
        ],
      );
      final resumo = ResumoFichaVeiculo.calcular(veiculo, hoje);
      expect(resumo.manutencoes.map((m) => m.plano.id), ['p2', 'p1', 'p3']);
      expect(
        resumo.manutencoes.first.avaliacao.estado,
        EstadoManutencao.vencida,
      );
      expect(resumo.manutencoes.last.avaliacao.leituraEmFalta, isTrue);
      expect(resumo.manutencoes.last.avaliacao.horasRestantes, isNull);
      expect(veiculo.manutencoes.first.id, 'p1');
    },
  );

  test('O resumo usa a antecedência escolhida para manutenção', () {
    final veiculo = Veiculo(
      nome: 'Carro',
      matricula: '',
      manutencoes: [
        ManutencaoPlaneada(
          id: 'p1',
          titulo: 'Filtro',
          data: DateTime(2030, 4, 10),
        ),
      ],
    );
    expect(
      ResumoFichaVeiculo.calcular(
        veiculo,
        hoje,
        diasAvisoManutencao: 7,
      ).manutencoes.single.avaliacao.estado,
      EstadoManutencao.planeada,
    );
    expect(
      ResumoFichaVeiculo.calcular(
        veiculo,
        hoje,
        diasAvisoManutencao: 15,
      ).manutencoes.single.avaliacao.estado,
      EstadoManutencao.proxima,
    );
  });

  test('Atualizar horas reavalia a manutenção sem mudar os quilómetros', () {
    final original = Veiculo(
      nome: 'Barco',
      matricula: '',
      utilizacao: const UtilizacaoVeiculo(quilometros: 200, horas: 490),
      manutencoes: const [
        ManutencaoPlaneada(id: 'p1', titulo: 'Óleo', horas: 500),
      ],
    );
    final atualizado = original.comUtilizacao(
      original.utilizacao.atualizar(
        unidade: UnidadeUtilizacao.horas,
        valor: 500,
        agora: hoje,
      ),
    );
    expect(
      ResumoFichaVeiculo.calcular(
        atualizado,
        hoje,
      ).manutencoes.single.avaliacao.estado,
      EstadoManutencao.vencida,
    );
    expect(atualizado.utilizacao.quilometros, 200);
    expect(original.utilizacao.horas, 490);
  });

  test('As listas do resumo são imutáveis', () {
    final resumo = ResumoFichaVeiculo.calcular(
      const Veiculo(nome: 'Moto', matricula: ''),
      hoje,
    );
    expect(() => resumo.prazos.clear(), throwsUnsupportedError);
    expect(() => resumo.manutencoes.clear(), throwsUnsupportedError);
  });
}
