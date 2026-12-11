import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  final hoje = DateTime(2030, 3, 30);
  ManutencaoPlaneada plano({
    DateTime? data,
    int? km,
    double? horas,
    int avisoKm = 500,
    double avisoHoras = 10,
  }) => ManutencaoPlaneada(
    id: 'p1',
    titulo: 'Óleo e filtro',
    data: data,
    quilometros: km,
    horas: horas,
    avisarKm: avisoKm,
    avisarHoras: avisoHoras,
  );
  AvaliacaoManutencao avaliar(ManutencaoPlaneada p, {int? km, double? horas}) =>
      avaliarManutencao(
        p,
        UtilizacaoVeiculo(quilometros: km, horas: horas),
        hoje,
      );

  test('Um plano antigo por data mantém o mesmo formato', () {
    final antigo = <String, dynamic>{
      'id': 'p1',
      'titulo': 'Óleo',
      'data': '2030-04-01',
    };
    final p = ManutencaoPlaneada.fromJson(antigo);
    expect(p.toJson(), antigo);
    expect(p.quilometros, isNull);
    expect(p.horas, isNull);
  });

  test('Planos por km ou horas não precisam de uma data inventada', () {
    for (final p in [plano(km: 180000), plano(horas: 1500.5)]) {
      final lido = ManutencaoPlaneada.fromJson(p.toJson());
      expect(lido.data, isNull);
      expect(lido.toJson(), p.toJson());
    }
  });

  test('Rejeita limites inválidos, dois contadores no mesmo plano e ausência de critérios', () {
    final base = <String, dynamic>{'id': 'p', 'titulo': 'Pneus'};
    for (final extra in <Map<String, Object?>>[
      {},
      {'quilometros': -1},
      {'quilometros': 0},
      {'quilometros': 1.0000001},
      {'quilometros': '180000'},
      {'horas': -0.1},
      {'horas': 0},
      {'horas': 0.01},
      {'horas': double.nan},
      {'horas': double.infinity},
      {'quilometros': 180000, 'horas': 1500},
      {'data': '2030-02-30'},
      {'data': 2030},
      {'quilometros': 1000, 'avisarKm': -1},
      {'horas': 100, 'avisarHoras': 1.25},
      {'quilometros': 1000, 'desconhecido': true},
    ]) {
      expect(
        () => ManutencaoPlaneada.fromJson({...base, ...extra}),
        throwsFormatException,
        reason: '$extra',
      );
    }
  });

  test('Sem uma leitura manual não assume zero nem calcula datas', () {
    final a = avaliar(plano(km: 180000));
    expect(a.estado, EstadoManutencao.leituraEmFalta);
    expect(a.kmRestantes, isNull);
    expect(a.diasRestantes, isNull);
    expect(a.requerAtencao, isFalse);
  });

  test('Quilómetros passam de planeada a próxima e a prazo atingido', () {
    final p = plano(km: 180000);
    expect(avaliar(p, km: 179499).estado, EstadoManutencao.planeada);
    expect(avaliar(p, km: 179500).estado, EstadoManutencao.proxima);
    expect(avaliar(p, km: 180000).estado, EstadoManutencao.vencida);
    expect(avaliar(p, km: 180010).kmRestantes, -10);
    expect(avaliar(p, km: 0).kmRestantes, 180000);
  });

  test('Antecedência zero avisa apenas ao atingir o limite', () {
    final p = plano(km: 180000, avisoKm: 0);
    expect(avaliar(p, km: 179999).estado, EstadoManutencao.planeada);
    expect(avaliar(p, km: 180000).estado, EstadoManutencao.vencida);
  });

  test('Horas com uma casa decimal não sofrem erros de arredondamento', () {
    final p = plano(horas: 100, avisoHoras: 0.1);
    expect(avaliar(p, horas: 99.8).estado, EstadoManutencao.planeada);
    expect(avaliar(p, horas: 99.9).estado, EstadoManutencao.proxima);
    expect(avaliar(p, horas: 99.9).horasRestantes, 0.1);
    expect(avaliar(p, horas: 100).estado, EstadoManutencao.vencida);
    expect(avaliar(p, horas: 100.1).horasRestantes, -0.1);
  });

  test('Data ou utilização atingida basta para vencer um plano combinado', () {
    final futuro = plano(data: DateTime(2031), km: 180000);
    expect(avaliar(futuro, km: 180000).estado, EstadoManutencao.vencida);
    final passado = plano(data: DateTime(2030, 3, 29), km: 180000);
    expect(avaliar(passado, km: 100).estado, EstadoManutencao.vencida);
    expect(avaliar(passado).estado, EstadoManutencao.vencida);
    expect(avaliar(passado).leituraEmFalta, isTrue);
  });

  test('A antecedência de data conta dias de calendário', () {
    final p = plano(data: DateTime(2030, 4, 1));
    final a = avaliarManutencao(
      p,
      const UtilizacaoVeiculo(),
      DateTime(2030, 3, 30, 23, 59),
    );
    expect(a.diasRestantes, 2);
    expect(a.estado, EstadoManutencao.proxima);
    expect(avaliar(plano(data: hoje)).estado, EstadoManutencao.vencida);
  });

  test('Uma correção de leitura reavalia o estado sem alterar os limites', () {
    final p = plano(km: 180000);
    expect(avaliar(p, km: 180001).requerAtencao, isTrue);
    expect(avaliar(p, km: 170000).requerAtencao, isFalse);
    expect(p.quilometros, 180000);
  });

  test('Atualizar um contador preserva o outro e a respetiva data', () {
    final inicial = UtilizacaoVeiculo(quilometros: 170000, quilometrosEm: hoje);
    final nova = inicial.atualizar(
      unidade: UnidadeUtilizacao.horas,
      valor: 1250.5,
      agora: DateTime(2030, 4, 1),
    );
    expect(nova.quilometros, 170000);
    expect(nova.quilometrosEm, hoje);
    expect(nova.horas, 1250.5);
    expect(UtilizacaoVeiculo.fromJson(nova.toJson()).toJson(), nova.toJson());
  });

  test('Leituras inválidas ou datas sem valor são rejeitadas', () {
    for (final mapa in <Map<String, Object?>>[
      {'quilometros': -1},
      {'quilometros': 1.0000001},
      {'horas': double.nan},
      {'horas': 1.25},
      {'horas': '10'},
      {'extra': 1},
      {'quilometrosEm': hoje.toIso8601String()},
      {'quilometros': 100, 'quilometrosEm': '2030-02-30'},
    ]) {
      expect(() => UtilizacaoVeiculo.fromJson(mapa), throwsFormatException);
    }
  });

  test('Lê números portugueses sem aceitar negativos ou demasiadas casas', () {
    expect(lerKmUtilizacao('170 000'), 170000);
    expect(lerKmUtilizacao('170.000'), 170000);
    expect(lerKmUtilizacao('17.00'), isNull);
    expect(lerKmUtilizacao('-1'), isNull);
    expect(lerKmUtilizacao('999999999'), isNull);
    expect(lerHorasUtilizacao('1250,5'), 1250.5);
    expect(lerHorasUtilizacao('1250.5'), 1250.5);
    expect(lerHorasUtilizacao('1250,55'), isNull);
    expect(lerHorasUtilizacao('NaN'), isNull);
    expect(formatarKmUtilizacao(170000), '170 000');
    expect(formatarHorasUtilizacao(1250.5), '1250,5');
  });

  test('O histórico conserva horas e continua a ler intervenções antigas', () {
    final r = Revisao(
      id: 'r',
      titulo: 'Transmissão',
      data: hoje,
      horas: 1250.5,
    );
    expect(Revisao.fromJson(r.toJson()).horas, 1250.5);
    expect(Revisao.fromJson({...r.toJson()}..remove('horas')).horas, isNull);
    expect(
      () => Revisao.fromJson({...r.toJson(), 'horas': -1}),
      throwsFormatException,
    );
  });
}
