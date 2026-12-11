import 'package:flutter_test/flutter_test.dart';
import 'package:timezone/data/latest_all.dart' as dados_tz;

import 'package:o_meu_pendura/planeador_avisos.dart';
import 'package:o_meu_pendura/servico_avisos.dart';

class _BackendBeta implements BackendAvisos {
  final agendados = <AvisoPlaneado>[];
  @override
  bool get suportado => true;
  @override
  bool get abriuPorAviso => false;
  @override
  Future<void> iniciar(void Function() onAbrir) async {}
  @override
  Future<String> fusoHorario() async => 'Europe/Lisbon';
  @override
  Future<bool> autorizado() async => true;
  @override
  Future<bool> pedirPermissao() async => true;
  @override
  Future<void> cancelarPendentes() async => agendados.clear();
  @override
  Future<void> agendar(AvisoPlaneado aviso) async => agendados.add(aviso);
}

void main() {
  setUp(dados_tz.initializeTimeZones);
  test(
    'Não agenda avisos fora do prazo da BETA e cancela ao perder acesso',
    () async {
      final backend = _BackendBeta();
      var permitido = true;
      final fim = DateTime.utc(2027, 2, 1);
      final servico = ServicoAgendaAvisos(
        backend,
        podeAgendar: () => permitido,
        limiteAgendamento: () => fim,
      );
      const prefs = PreferenciasAvisos(ativas: true, diasSeguro: 1);
      final prazos = [
        PrazoAviso(
          veiculo: 'Antes',
          categoria: CategoriaAviso.seguro,
          data: DateTime(2027, 1, 30),
        ),
        PrazoAviso(
          veiculo: 'Depois',
          categoria: CategoriaAviso.seguro,
          data: DateTime(2027, 2, 2),
        ),
      ];
      await servico.atualizar(
        prefs,
        prazos,
        agora: () => DateTime(2027, 1, 29),
      );
      expect(servico.erro, isNull);
      expect(backend.agendados, hasLength(2));
      expect(
        backend.agendados.every((a) => a.titulo.startsWith('Antes ·')),
        isTrue,
      );
      expect(backend.agendados.every((a) => a.instante.isBefore(fim)), isTrue);
      expect(
        backend.agendados.any((a) => a.titulo.contains('Depois')),
        isFalse,
      );
      permitido = false;
      await servico.atualizar(prefs, prazos);
      expect(backend.agendados, isEmpty);
      await expectLater(servico.testar(), throwsStateError);
    },
  );
  test('Aviso de teste não atravessa a hora de fecho', () async {
    final backend = _BackendBeta();
    final fim = DateTime.utc(2027, 2, 1);
    final servico = ServicoAgendaAvisos(
      backend,
      podeAgendar: () => true,
      limiteAgendamento: () => fim,
    );
    await expectLater(
      servico.testar(agora: () => fim.subtract(const Duration(seconds: 30))),
      throwsStateError,
    );
    expect(backend.agendados, isEmpty);
  });
}
