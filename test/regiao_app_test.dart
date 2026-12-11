import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/abastecimento.dart';
import 'package:o_meu_pendura/idiomas_app.dart';
import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/regiao_app.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/utilizacao_veiculo.dart';

void main() {
  const uk = RegiaoApp(
    idioma: IdiomaApp.ingles,
    unidades: SistemaUnidadesApp.britanico,
  );
  tearDown(() => definirRegiaoApp(const RegiaoApp()));

  test('Uma milha conserva 1,609344 km no armazenamento', () {
    comRegiaoApp(uk, () {
      expect(lerDistanciaApp('1'), 1.609344);
      expect(lerDistanciaApp('100'), 160.9344);
      expect(textoDistanciaApp(160.9344), '100');
      expect(formatarDistanciaApp(1609.344), '1 000');
    });
  });

  test('Idioma e unidades são independentes', () {
    comRegiaoApp(const RegiaoApp(idioma: IdiomaApp.espanhol), () {
      expect(lerDistanciaApp('1.234,5'), 1234.5);
      expect(simboloDistanciaApp, 'km');
      expect(t('Guardar'), 'Guardar');
    });
    comRegiaoApp(
      const RegiaoApp(
        idioma: IdiomaApp.portugues,
        unidades: SistemaUnidadesApp.britanico,
      ),
      () {
        expect(lerDistanciaApp('100,5'), 161.739072);
        expect(t('Guardar'), 'Guardar');
        expect(simboloDistanciaApp, 'mi');
      },
    );
    comRegiaoApp(const RegiaoApp(idioma: IdiomaApp.ingles), () {
      expect(lerDistanciaApp('1,234.5'), 1234.5);
      expect(t('Guardar'), 'Save');
      expect(simboloDistanciaApp, 'km');
    });
  });

  test('Reabrir e guardar sem editar não acumula arredondamentos', () {
    for (final regiao in [uk, const RegiaoApp()]) {
      comRegiaoApp(regiao, () {
        const anterior = 170000.123456;
        num atual = anterior;
        for (var i = 0; i < 50; i++) {
          atual = lerDistanciaApp(textoDistanciaApp(atual), anterior: atual)!;
        }
        expect(atual, anterior);
      });
    }
  });

  test('Recusa entradas inválidas e respeita os limites canónicos', () {
    comRegiaoApp(uk, () {
      for (final s in [
        '-1',
        'NaN',
        'Infinity',
        '1e6',
        '1.2345678',
        '1,23.4',
        '',
      ]) {
        expect(lerDistanciaApp(s), isNull, reason: s);
      }
      expect(lerDistanciaApp('100', maximo: 100), isNull);
      expect(lerDistanciaApp('100', anterior: 160.9344, maximo: 100), isNull);
    });
    expect(distanciaQuilometrosValida(double.nan), isFalse);
    expect(distanciaQuilometrosValida(double.infinity), isFalse);
    expect(distanciaQuilometrosValida(-1), isFalse);
    expect(distanciaQuilometrosValida(1.0000001), isFalse);
  });

  test('Milhas sobrevivem ao ciclo JSON sem perder a leitura original', () {
    comRegiaoApp(uk, () {
      final leitura = UtilizacaoVeiculo(
        quilometros: lerDistanciaApp('12345.6'),
      );
      final texto = jsonEncode(leitura.toJson());
      final deVolta = UtilizacaoVeiculo.fromJson(jsonDecode(texto));
      expect(deVolta.quilometros, leitura.quilometros);
      expect(textoDistanciaApp(deVolta.quilometros!), '12345.6');
      comRegiaoApp(const RegiaoApp(), () {
        expect(jsonEncode(deVolta.toJson()), texto);
        expect(deVolta.quilometros, 19868.317286);
      });
    });
  });

  test('Manutenção compara os mesmos limites ao mudar de unidades', () {
    final plano = ManutencaoPlaneada(
      id: 'm',
      titulo: 'Oil',
      quilometros: 160.9344,
      avisarKm: 16.09344,
    );
    final json = jsonEncode(plano.toJson());
    final agora = DateTime(2026, 12, 1);
    final leitura = const UtilizacaoVeiculo(quilometros: 152.88768);
    final pt = avaliarManutencao(plano, leitura, agora);
    comRegiaoApp(uk, () {
      final b = avaliarManutencao(plano, leitura, agora);
      expect(b.kmRestantes, pt.kmRestantes);
      expect(formatarDistanciaApp(b.kmRestantes!), '5');
      expect(jsonEncode(plano.toJson()), json);
    });
  });

  test('MPG usa o galão imperial e conserva litros de abastecimento', () {
    comRegiaoApp(uk, () {
      expect(
        consumoParaApresentar(6, horas: false, eletrico: false),
        closeTo(47.080156, 0.00001),
      );
      expect(unidadeConsumoApp(horas: false, eletrico: false), 'MPG (UK)');
      expect(lerQuantidadeEnergia('40.5'), 40500);
      expect(EnergiaAbastecimento.gasoleo.unidade, 'L');
      expect(
        formatarConsumoApp(6, horas: false, eletrico: false),
        '47.08 MPG (UK)',
      );
    });
  });

  test('Eletricidade passa a kWh/100 mi e horas mantêm L/h', () {
    comRegiaoApp(uk, () {
      expect(
        consumoParaApresentar(15, horas: false, eletrico: true),
        closeTo(24.14016, 0.000001),
      );
      expect(unidadeConsumoApp(horas: false, eletrico: true), 'kWh/100 mi');
      expect(consumoParaApresentar(3, horas: true, eletrico: false), 3);
      expect(unidadeConsumoApp(horas: true, eletrico: false), 'L/h');
    });
  });

  test('A média imperial parte dos litros e da distância total dos ciclos', () {
    Abastecimento r(String id, int dia, int km, int litros) => Abastecimento(
      id: id,
      energia: EnergiaAbastecimento.gasoleo,
      data: DateTime(2026, 12, dia),
      quilometros: km,
      quantidadeMilesimos: litros * 1000,
      valorCentimos: 0,
      completo: true,
    );
    final registos = [r('a', 1, 0, 40), r('b', 2, 500, 30), r('c', 3, 600, 20)];
    final antes = jsonEncode(registos.map((r) => r.toJson()).toList());
    final ciclos = calcularCiclosConsumo(registos);
    final base = consumoMedio(ciclos)!;
    expect(base, closeTo(8.3333333333, 0.000001));
    comRegiaoApp(uk, () {
      final mpg = consumoParaApresentar(base, horas: false, eletrico: false);
      expect(mpg, closeTo(33.8977124, 0.000001));
      final mediaIncorreta =
          ciclos
              .map(
                (c) => consumoParaApresentar(
                  c.consumo,
                  horas: false,
                  eletrico: false,
                ),
              )
              .reduce((a, b) => a + b) /
          ciclos.length;
      expect((mpg - mediaIncorreta).abs(), greaterThan(1));
      expect(jsonEncode(registos.map((r) => r.toJson()).toList()), antes);
    });
  });

  test('Texto do utilizador é substituído uma vez sem ser traduzido', () {
    comRegiaoApp(uk, () {
      expect(t('Copiar {p0}', ['Guardar {p0}']), 'Copy Guardar {p0}');
      expect(
        t('O Meu Pendura · TriniSat Solutions'),
        'O Meu Pendura · TriniSat Solutions',
      );
    });
  });

  test('Tarefas assíncronas conservam as opções do pedido', () async {
    final futuro = comRegiaoApp(uk, () async {
      await Future<void>.delayed(Duration.zero);
      return '${t('Guardar')} · ${formatarDistanciaApp(160.9344)} $simboloDistanciaApp';
    });
    definirRegiaoApp(const RegiaoApp(idioma: IdiomaApp.espanhol));
    expect(await futuro, 'Save · 100 mi');
    expect(t('Guardar'), 'Guardar');
  });

  test(
    'OCR converte milhas explícitas e não reinterpreta números sem unidade',
    () {
      expect(sugerirDadosRevisao('Mileage: 100 miles').quilometros, 160.9344);
      expect(sugerirDadosRevisao('100 millas').quilometros, 160.9344);
      expect(sugerirDadosRevisao('100 km').quilometros, 100);
      expect(sugerirDadosRevisao('Odometer: 100').quilometros, isNull);
      expect(sugerirDadosRevisao('Next service 100 miles').quilometros, isNull);
    },
  );
}
