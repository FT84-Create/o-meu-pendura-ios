import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as dados_tz;
import 'package:timezone/timezone.dart' as tz;

import 'package:o_meu_pendura/manutencao_planeada.dart';
import 'package:o_meu_pendura/planeador_avisos.dart';
import 'package:o_meu_pendura/servico_avisos.dart';

class _Backend implements BackendAvisos {
  @override
  bool suportado = true;
  @override
  bool abriuPorAviso = false;
  bool permitido = true;
  bool falhar = false;
  int pedidos = 0, limpezas = 0;
  Completer<void>? bloqueio;
  final pendentes = <AvisoPlaneado>[];
  @override
  Future<void> iniciar(void Function() onAbrir) async {}
  @override
  Future<String> fusoHorario() async => 'Europe/Lisbon';
  @override
  Future<bool> autorizado() async => permitido;
  @override
  Future<bool> pedirPermissao() async {
    pedidos++;
    return permitido;
  }

  @override
  Future<void> cancelarPendentes() async {
    limpezas++;
    pendentes.clear();
  }

  @override
  Future<void> agendar(AvisoPlaneado aviso) async {
    await bloqueio?.future;
    if (falhar && pendentes.isNotEmpty) {
      throw StateError('Falha de agendamento');
    }
    pendentes.add(aviso);
  }
}

void main() {
  late tz.Location lisboa;
  setUpAll(() {
    dados_tz.initializeTimeZones();
  });
  setUp(() {
    lisboa = tz.getLocation('Europe/Lisbon');
  });
  final prazos = [
    PrazoAviso(
      veiculo: 'BMW',
      categoria: CategoriaAviso.seguro,
      data: DateTime(2030, 7, 16),
    ),
  ];
  DateTime agora() => DateTime.utc(2030, 6, 1);

  test('Mantém o dia e a hora locais na mudança de horário de verão', () {
    final a = planearAvisos(
      [
        PrazoAviso(
          veiculo: 'Moto',
          categoria: CategoriaAviso.inspecao,
          data: DateTime(2030, 4, 2),
        ),
      ],
      const PreferenciasAvisos(ativas: true, diasInspecao: 7),
      tz.TZDateTime(lisboa, 2030, 3, 1),
    );
    expect(a.avisos.map((e) => e.instante.day).toList(), [26, 2]);
    expect(a.avisos.map((e) => e.instante.hour).toSet(), {9});
    expect(a.avisos.first.instante.timeZoneOffset, Duration.zero);
    expect(a.avisos.last.instante.timeZoneOffset, const Duration(hours: 1));
  });

  test(
    'Antecedências zero não duplicam o dia e categorias desligadas não avisam',
    () {
      final a = planearAvisos(
        [
          ...prazos,
          PrazoAviso(
            veiculo: 'Moto',
            categoria: CategoriaAviso.inspecao,
            data: DateTime(2030, 7, 16),
          ),
        ],
        const PreferenciasAvisos(
          ativas: true,
          diasSeguro: 0,
          diasInspecao: null,
        ),
        tz.TZDateTime(lisboa, 2030, 6, 1),
      );
      expect(a.avisos, hasLength(1));
      expect(a.avisos.single.titulo, contains('Seguro'));
    },
  );

  test(
    'Exclui avisos passados e conserva o aviso no dia se a antecedência passou',
    () {
      final a = planearAvisos(
        prazos,
        const PreferenciasAvisos(ativas: true),
        tz.TZDateTime(lisboa, 2030, 7, 15, 18),
      );
      expect(a.avisos, hasLength(1));
      expect(a.avisos.single.instante.day, 16);
      expect(
        planearAvisos(
          prazos,
          const PreferenciasAvisos(ativas: true),
          tz.TZDateTime(lisboa, 2030, 7, 17),
        ).avisos,
        isEmpty,
      );
    },
  );

  test(
    'Reserva os próximos 60 avisos por ordem de data, com IDs distintos',
    () {
      final a = planearAvisos(
        [
          for (var i = 0; i < 90; i++)
            PrazoAviso(
              veiculo: 'Veículo $i',
              categoria: CategoriaAviso.manutencao,
              trabalho: 'Pneus',
              data: DateTime(2030, 9, i + 1),
            ),
        ],
        const PreferenciasAvisos(ativas: true, noDia: false),
        tz.TZDateTime(lisboa, 2030, 1, 1),
      );
      expect(a.avisos, hasLength(60));
      expect(a.adiados, 30);
      expect(a.avisos.map((e) => e.id).toSet(), hasLength(60));
      expect(a.avisos.last.instante.isAfter(a.avisos.first.instante), isTrue);
    },
  );

  test(
    'Preferências e manutenção preservam dados e rejeitam valores inválidos',
    () {
      const p = PreferenciasAvisos(
        ativas: true,
        diasSeguro: null,
        hora: 14,
        minuto: 35,
      );
      expect(PreferenciasAvisos.fromJson(p.toJson()).toJson(), p.toJson());
      expect(
        () => PreferenciasAvisos.fromJson({'hora': 24}),
        throwsFormatException,
      );
      expect(
        () => PreferenciasAvisos.fromJson({'diasSeguro': -1}),
        throwsFormatException,
      );
      final m = ManutencaoPlaneada(
        id: 'm1',
        titulo: 'Escovas',
        data: DateTime(2030, 8, 1),
      );
      expect(ManutencaoPlaneada.fromJson(m.toJson()).toJson(), m.toJson());
      expect(
        () =>
            ManutencaoPlaneada.fromJson({...m.toJson(), 'data': '2030-02-30'}),
        throwsFormatException,
      );
    },
  );

  test('Editar ou eliminar prazos cancela a agenda anterior e não duplica atualizações', () async {
    final b = _Backend();
    final s = ServicoAgendaAvisos(b);
    const p = PreferenciasAvisos(ativas: true);
    await s.atualizar(p, prazos, agora: agora);
    expect(b.pendentes, hasLength(2));
    final limpezas = b.limpezas;
    await s.atualizar(p, prazos, agora: agora);
    expect(b.limpezas, limpezas);
    await s.atualizar(p, [
      PrazoAviso(
        veiculo: 'BMW',
        categoria: CategoriaAviso.seguro,
        data: DateTime(2030, 7, 18),
      ),
    ], agora: agora);
    expect(b.pendentes.every((a) => a.instante.day == 18), isTrue);
    await s.atualizar(p, [], agora: agora);
    expect(b.pendentes, isEmpty);
  });

  test(
    'Não pede permissão automaticamente e cancela os avisos ao desativar',
    () async {
      final b = _Backend()..permitido = false;
      final s = ServicoAgendaAvisos(b);
      const p = PreferenciasAvisos(ativas: true);
      await s.atualizar(p, prazos, agora: agora);
      expect(b.pedidos, 0);
      expect(b.pendentes, isEmpty);
      await s.atualizar(p, prazos, agora: agora, pedirPermissao: true);
      expect(b.pedidos, 1);
      b.permitido = true;
      await s.atualizar(p, prazos, agora: agora);
      expect(b.pendentes, isNotEmpty);
      await s.atualizar(const PreferenciasAvisos(), prazos, agora: agora);
      expect(b.pendentes, isEmpty);
    },
  );

  test(
    'Uma atualização pendente nunca repõe os avisos de um veículo eliminado',
    () async {
      final bloqueio = Completer<void>();
      final b = _Backend()..bloqueio = bloqueio;
      final s = ServicoAgendaAvisos(b);
      final primeira = s.atualizar(
        const PreferenciasAvisos(ativas: true),
        prazos,
        agora: agora,
      );
      final apagar = s.atualizar(
        const PreferenciasAvisos(ativas: true),
        [],
        agora: agora,
      );
      bloqueio.complete();
      await Future.wait([primeira, apagar]);
      expect(b.pendentes, isEmpty);
    },
  );

  test('Falhas de agendamento não deixam uma agenda parcial nem impedem nova tentativa', () async {
    final b = _Backend()..falhar = true;
    final s = ServicoAgendaAvisos(b);
    const p = PreferenciasAvisos(ativas: true);
    await s.atualizar(p, prazos, agora: agora);
    expect(s.erro, isNotNull);
    expect(b.pendentes, isEmpty);
    b.falhar = false;
    await s.atualizar(p, prazos, agora: agora);
    expect(s.erro, isNull);
    expect(b.pendentes, hasLength(2));
  });

  test(
    'No navegador apenas calcula a pré-visualização e nunca chama a entrega',
    () async {
      final b = _Backend()..suportado = false;
      final s = ServicoAgendaAvisos(b);
      await s.atualizar(
        const PreferenciasAvisos(ativas: true),
        prazos,
        agora: agora,
      );
      expect(s.agenda.avisos, hasLength(2));
      expect(b.limpezas, 0);
      expect(b.pedidos, 0);
      expect(b.pendentes, isEmpty);
    },
  );
}
