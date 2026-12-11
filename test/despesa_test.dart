import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/despesa.dart';
import 'package:o_meu_pendura/revisao.dart';

void main() {
  Despesa gasto(
    int centimos, {
    String id = 'd1',
    int ano = 2030,
    int mes = 1,
    CategoriaDespesa categoria = CategoriaDespesa.combustivel,
  }) => Despesa(
    id: id,
    descricao: 'Despesa de teste',
    categoria: categoria,
    data: DateTime(ano, mes, 15),
    valorCentimos: centimos,
  );

  test('Conserva descrição, categoria, data e cêntimos em JSON', () {
    final d = Despesa(
      id: 'd1',
      descricao: 'Seguro anual',
      categoria: CategoriaDespesa.seguro,
      data: DateTime(2030, 1, 1),
      valorCentimos: 21500,
      observacoes: 'Pagamento anual',
    );
    expect(Despesa.fromJson(d.toJson()).toJson(), d.toJson());
    expect(d.toJson()['valorCentimos'], isA<int>());
    expect(d.toJson()['data'], '2030-01-01');
  });

  test('Rejeita valores negativos, fracionários, dados incompletos e categorias desconhecidas', () {
    final base = gasto(100).toJson();
    for (final alterar in <Map<String, Object?>>[
      {'id': ''},
      {'descricao': ' '},
      {'categoria': 'imposto_desconhecido'},
      {'data': '2030-02-30'},
      {'data': '2030-01-01T12:00:00.000'},
      {'valorCentimos': -1},
      {'valorCentimos': 10.5},
      {'valorCentimos': '100'},
      {'valorCentimos': double.nan},
      {'valorCentimos': limiteValorDespesaCentimos + 1},
      {'extra': 'inválido'},
    ]) {
      expect(
        () => Despesa.fromJson({...base, ...alterar}),
        throwsFormatException,
        reason: '$alterar',
      );
    }
    expect(
      () => Despesa.fromJson({...base}..remove('valorCentimos')),
      throwsFormatException,
    );
    expect(Despesa.fromJson(gasto(0).toJson()).valorCentimos, 0);
  });

  test('Soma cêntimos exatamente e distribui por mês e categoria', () {
    final r = resumirDespesas([
      gasto(10),
      gasto(20, id: 'd2'),
      gasto(21500, id: 'seguro', mes: 2, categoria: CategoriaDespesa.seguro),
      gasto(3500, id: 'inspecao', mes: 2, categoria: CategoriaDespesa.inspecao),
    ], ano: 2030);
    expect(r.totalCentimos, 25030);
    expect(r.numeroRegistos, 4);
    expect(r.porMes, [30, 25000, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
    expect(r.porCategoria[CategoriaDespesa.combustivel], 30);
    expect(r.porCategoria[CategoriaDespesa.seguro], 21500);
    expect(r.porCategoria.values.fold(0, (int a, b) => a + b), r.totalCentimos);
    expect(formatarValorRevisao(30), '0,30 €');
  });

  test(
    'O período distingue anos, meses e a passagem de dezembro a janeiro',
    () {
      final lista = [
        gasto(100, mes: 12),
        gasto(200, id: 'd2', ano: 2031),
        gasto(300, id: 'd3'),
      ];
      expect(resumirDespesas(lista, ano: 2030).totalCentimos, 400);
      expect(resumirDespesas(lista, ano: 2030, mes: 12).totalCentimos, 100);
      expect(resumirDespesas(lista, ano: 2031, mes: 1).totalCentimos, 200);
      expect(resumirDespesas(lista, ano: 2029).totalCentimos, 0);
    },
  );

  test('Um período vazio tem doze meses a zero e totais imutáveis', () {
    final r = resumirDespesas([], ano: 2030);
    expect(r.totalCentimos, 0);
    expect(r.numeroRegistos, 0);
    expect(r.porMes, List.filled(12, 0));
    expect(() => r.porMes[0] = 10, throwsUnsupportedError);
    expect(() => r.porCategoria.clear(), throwsUnsupportedError);
    expect(() => resumirDespesas([], ano: 0), throwsArgumentError);
    expect(() => resumirDespesas([], ano: 2030, mes: 13), throwsArgumentError);
  });

  test('O histórico gera uma despesa por intervenção com valor, incluindo serviços gratuitos', () {
    final revisoes = [
      Revisao(
        id: 'r1',
        titulo: 'Óleo',
        data: DateTime(2030),
        valorCentimos: 10000,
      ),
      Revisao(id: 'r2', titulo: 'Pneus', data: DateTime(2030)),
      Revisao(
        id: 'r3',
        titulo: 'Garantia',
        data: DateTime(2030),
        valorCentimos: 0,
      ),
    ];
    final derivados = despesasDoHistorico(revisoes);
    expect(derivados, hasLength(2));
    expect(
      derivados.every((d) => d.categoria == CategoriaDespesa.manutencao),
      isTrue,
    );
    expect(resumirDespesas(derivados, ano: 2030).totalCentimos, 10000);
    expect(despesasDoHistorico(revisoes), hasLength(2));
    expect(revisoes, hasLength(3));
  });

  test(
    'Editar ou eliminar no histórico recalcula os custos sem copiar registos',
    () {
      final original = Revisao(
        id: 'r1',
        titulo: 'Óleo',
        data: DateTime(2030),
        valorCentimos: 10000,
      );
      expect(
        resumirDespesas(
          despesasDoHistorico([original]),
          ano: 2030,
        ).totalCentimos,
        10000,
      );
      final corrigida = Revisao(
        id: 'r1',
        titulo: 'Óleo',
        data: original.data,
        valorCentimos: 15000,
      );
      expect(
        resumirDespesas(
          despesasDoHistorico([corrigida]),
          ano: 2030,
        ).totalCentimos,
        15000,
      );
      expect(
        resumirDespesas(despesasDoHistorico([]), ano: 2030).totalCentimos,
        0,
      );
    },
  );
}
