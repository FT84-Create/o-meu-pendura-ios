import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/abastecimento.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

Abastecimento registoEnergia({
  String id = 'a',
  int dia = 1,
  int quantidade = 40000,
  int custo = 7000,
  int? km,
  double? horas,
  bool completo = true,
  bool reiniciar = false,
  EnergiaAbastecimento energia = EnergiaAbastecimento.gasoleo,
  int? nivel,
}) => Abastecimento(
  id: id,
  energia: energia,
  data: DateTime(2030, 1, dia, 12),
  quantidadeMilesimos: quantidade,
  valorCentimos: custo,
  quilometros: km,
  horas: horas,
  completo: completo,
  nivelBateria: nivel,
  reiniciarConsumo: reiniciar,
);

void main() {
  test('Quantidades são exatas em milésimos e aceitam vírgula ou ponto', () {
    expect(lerQuantidadeEnergia('35,250'), 35250);
    expect(lerQuantidadeEnergia('0.001'), 1);
    expect(lerQuantidadeEnergia('1 234,567'), 1234567);
    expect(formatarQuantidadeEnergia(35250), '35,250');
    for (final s in [
      '',
      '0',
      '-1',
      '1,0001',
      'NaN',
      'Infinity',
      '1e3',
      '1000000',
    ]) {
      expect(lerQuantidadeEnergia(s), isNull, reason: s);
    }
  });

  test(
    'Valida JSON, unidades, níveis, datas e valores sem perder precisão',
    () {
      final r = registoEnergia(
        energia: EnergiaAbastecimento.eletricidade,
        quantidade: 12345,
        custo: 0,
        km: 0,
        nivel: 80,
      );
      expect(Abastecimento.fromJson(r.toJson()).toJson(), r.toJson());
      for (final alteracao in <Map<String, Object?>>[
        {'id': ''},
        {'energia': 'desconhecida'},
        {'data': '2030-02-30'},
        {'quantidadeMilesimos': 0},
        {'quantidadeMilesimos': 1.5},
        {'quantidadeMilesimos': limiteQuantidadeEnergiaMilesimos + 1},
        {'valorCentimos': -1},
        {'horas': double.nan},
        {'horas': 0.25},
        {'horas': 1},
        {'quilometros': -1},
        {'nivelBateria': 101},
        {'nivelBateria': null},
        {'completo': 'sim'},
        {'reiniciarConsumo': 1},
        {'campoEstranho': true},
      ]) {
        expect(
          () => Abastecimento.fromJson({...r.toJson(), ...alteracao}),
          throwsFormatException,
        );
      }
      expect(
        () => Abastecimento.fromJson({
          ...registoEnergia().toJson(),
          'nivelBateria': 80,
        }),
        throwsFormatException,
      );
    },
  );

  test('Cheio a cheio exclui o primeiro enchimento e inclui os parciais', () {
    final ciclos = calcularCiclosConsumo([
      registoEnergia(id: 'primeiro', km: 1000, quantidade: 90000),
      registoEnergia(
        id: 'parcial',
        dia: 2,
        km: 1200,
        completo: false,
        quantidade: 10000,
      ),
      registoEnergia(
        id: 'final',
        dia: 3,
        km: 1500,
        quantidade: 20000,
        custo: 3000,
      ),
    ]);
    expect(ciclos, hasLength(1));
    expect(ciclos.single.quantidadeMilesimos, 30000);
    expect(ciclos.single.distancia, 500);
    expect(ciclos.single.consumo, 6);
    expect(ciclos.single.custoCentimos, 10000);
  });

  test('A média é ponderada pela distância e os ciclos não se sobrepõem', () {
    final ciclos = calcularCiclosConsumo([
      registoEnergia(id: 'a', km: 0),
      registoEnergia(id: 'b', dia: 2, km: 100, quantidade: 10000),
      registoEnergia(id: 'c', dia: 3, km: 1000, quantidade: 45000),
    ]);
    expect(ciclos, hasLength(2));
    expect(consumoMedio(ciclos), 5.5);
    expect(consumoMedio(const []), isNull);
  });

  test(
    'Um parcial sem leitura conta se estiver entre duas referências válidas',
    () {
      final ciclos = calcularCiclosConsumo([
        registoEnergia(id: 'a', km: 0),
        registoEnergia(id: 'b', dia: 2, completo: false, quantidade: 12000),
        registoEnergia(id: 'c', dia: 3, km: 600, quantidade: 18000),
      ]);
      expect(ciclos.single.consumo, 5);
    },
  );

  test('Faltas de registo e leituras inferiores interrompem a sequência', () {
    for (final reiniciar in [true, false]) {
      final ciclos = calcularCiclosConsumo([
        registoEnergia(id: 'a', km: reiniciar ? 100 : 1000),
        registoEnergia(id: 'b', dia: 2, km: 500, reiniciar: reiniciar),
        registoEnergia(id: 'c', dia: 3, km: 1000, quantidade: 30000),
      ]);
      expect(ciclos, hasLength(1));
      expect(ciclos.single.inicio.id, 'b');
      expect(ciclos.single.consumo, 6);
    }
  });

  test(
    'Distância zero, falta de referência ou hora igual não geram consumo',
    () {
      expect(calcularCiclosConsumo([registoEnergia(km: 10)]), isEmpty);
      expect(
        calcularCiclosConsumo([
          registoEnergia(id: 'a', km: 10),
          registoEnergia(id: 'b', dia: 2, km: 10),
        ]),
        isEmpty,
      );
      expect(
        calcularCiclosConsumo([
          registoEnergia(id: 'a', km: 10),
          registoEnergia(id: 'b', km: 1000),
        ]),
        isEmpty,
      );
      expect(
        calcularCiclosConsumo([
          registoEnergia(id: 'a', km: 10, completo: false),
          registoEnergia(id: 'b', dia: 2, km: 1000),
        ]),
        isEmpty,
      );
    },
  );

  test(
    'Carga até ao mesmo nível estima kWh carregados e inclui os parciais',
    () {
      final ciclos = calcularCiclosConsumo([
        registoEnergia(
          id: 'a',
          km: 100,
          energia: EnergiaAbastecimento.eletricidade,
          nivel: 80,
        ),
        registoEnergia(
          id: 'b',
          dia: 2,
          completo: false,
          energia: EnergiaAbastecimento.eletricidade,
          quantidade: 10000,
        ),
        registoEnergia(
          id: 'c',
          dia: 3,
          km: 300,
          energia: EnergiaAbastecimento.eletricidade,
          nivel: 80,
          quantidade: 20000,
        ),
      ]);
      expect(ciclos.single.consumo, 15);
      expect(ciclos.single.unidadeConsumo, 'kWh/100 km');
    },
  );

  test(
    'Uma alteração do nível de referência da bateria não inventa consumo',
    () {
      final ciclos = calcularCiclosConsumo([
        registoEnergia(
          id: 'a',
          km: 0,
          energia: EnergiaAbastecimento.eletricidade,
          nivel: 80,
        ),
        registoEnergia(
          id: 'b',
          dia: 2,
          km: 100,
          energia: EnergiaAbastecimento.eletricidade,
          nivel: 90,
        ),
        registoEnergia(
          id: 'c',
          dia: 3,
          km: 200,
          energia: EnergiaAbastecimento.eletricidade,
          nivel: 90,
          quantidade: 15000,
        ),
      ]);
      expect(ciclos, hasLength(1));
      expect(ciclos.single.inicio.id, 'b');
      expect(ciclos.single.consumo, 15);
    },
  );

  test('Consumo por horas usa décimos de hora sem arredondar a quantidade', () {
    final ciclos = calcularCiclosConsumo([
      registoEnergia(id: 'a', horas: 0.1),
      registoEnergia(id: 'b', dia: 2, horas: 0.4, quantidade: 1500),
    ]);
    expect(ciclos.single.consumo, closeTo(5, 1e-9));
    expect(ciclos.single.unidadeConsumo, 'L/h');
  });

  test('Mudar entre quilómetros e horas interrompe a sequência de consumo', () {
    final ciclos = calcularCiclosConsumo([
      registoEnergia(id: 'km1', km: 1000),
      registoEnergia(id: 'h1', dia: 2, horas: 10),
      registoEnergia(id: 'km2', dia: 3, km: 1500, quantidade: 30000),
      registoEnergia(id: 'h2', dia: 4, horas: 20),
      registoEnergia(id: 'h3', dia: 5, horas: 25, quantidade: 10000),
    ]);
    expect(ciclos, hasLength(1));
    expect(ciclos.single.unidade, UnidadeUtilizacao.horas);
    expect(ciclos.single.consumo, 2);
    expect(ciclos.single.inicio.id, 'h2');
    expect(ciclos.single.fim.id, 'h3');
  });

  test('Energias e unidades ficam separadas e a ordem de entrada não altera ciclos', () {
    final entradas = [
      registoEnergia(id: 'd1', km: 0),
      registoEnergia(id: 'd2', dia: 3, km: 500, quantidade: 30000),
      registoEnergia(
        id: 'e1',
        dia: 2,
        km: 0,
        energia: EnergiaAbastecimento.eletricidade,
        nivel: 80,
      ),
      registoEnergia(
        id: 'e2',
        dia: 4,
        km: 100,
        energia: EnergiaAbastecimento.eletricidade,
        nivel: 80,
        quantidade: 16000,
      ),
    ];
    final ciclos = calcularCiclosConsumo(entradas.reversed);
    expect(ciclos, hasLength(2));
    expect(ciclos.first.consumo, 6);
    expect(ciclos.last.consumo, 16);
    expect(() => consumoMedio(ciclos), throwsArgumentError);
  });

  test('A projeção mantém todos os custos, incluindo referências e cargas gratuitas', () {
    final despesas = despesasDosAbastecimentos([
      registoEnergia(custo: 0),
      registoEnergia(id: 'b', dia: 2, custo: 1234),
    ]);
    expect(despesas, hasLength(2));
    expect(despesas.fold(0, (s, d) => s + d.valorCentimos), 1234);
  });

  test(
    'Atualizar a ficha exige leitura e não recua valores nem datas confirmadas',
    () {
      final atual = UtilizacaoVeiculo(
        quilometros: 1000,
        quilometrosEm: DateTime(2030, 1, 2),
        horas: 20,
      );
      final novo = atualizarLeituraAbastecimento(
        atual,
        registoEnergia(dia: 3, km: 1200),
        DateTime(2030, 2),
      );
      expect(novo.quilometros, 1200);
      expect(novo.horas, 20);
      for (final r in [
        registoEnergia(dia: 3, km: 900),
        registoEnergia(dia: 1, km: 1500),
        registoEnergia(dia: 3),
      ]) {
        expect(
          () => atualizarLeituraAbastecimento(atual, r, DateTime(2030, 2)),
          throwsFormatException,
        );
      }
      expect(atual.quilometros, 1000);
    },
  );
}
