import 'idiomas_app.dart';

import 'package:timezone/timezone.dart' as tz;

import 'planeador_avisos.dart';

abstract interface class BackendAvisos {
  bool get suportado;
  bool get abriuPorAviso;
  Future<void> iniciar(void Function() onAbrir);
  Future<String> fusoHorario();
  Future<bool> autorizado();
  Future<bool> pedirPermissao();
  Future<void> cancelarPendentes();
  Future<void> agendar(AvisoPlaneado aviso);
}

/// Serializa alterações: uma edição antiga nunca pode repor os avisos de um
/// veículo que entretanto foi eliminado ou substituído por um restauro.
class ServicoAgendaAvisos {
  ServicoAgendaAvisos(this.backend, {this.podeAgendar, this.limiteAgendamento});
  final bool Function()? podeAgendar;
  final DateTime? Function()? limiteAgendamento;
  final BackendAvisos backend;
  Future<void> _fila = Future.value();
  String? _assinatura;
  AgendaAvisos agenda = AgendaAvisos([]);
  bool permitido = false;
  String? erro;

  Future<void> atualizar(
    PreferenciasAvisos preferencias,
    List<PrazoAviso> prazos, {
    bool pedirPermissao = false,
    DateTime Function()? agora,
  }) {
    final copia = List<PrazoAviso>.unmodifiable(prazos);
    final tarefa = _fila.then((_) async {
      erro = null;
      try {
        final local = tz.getLocation(await backend.fusoHorario());
        final instante = tz.TZDateTime.from(
          agora?.call() ?? DateTime.now(),
          local,
        );
        agenda = planearAvisos(copia, preferencias, instante);
        final fim = limiteAgendamento?.call();
        if (fim != null) {
          agenda = AgendaAvisos(
            agenda.avisos.where((a) => a.instante.isBefore(fim)).toList(),
          );
        }
        if (podeAgendar?.call() == false) {
          agenda = AgendaAvisos([]);
          if (backend.suportado) await backend.cancelarPendentes();
          _assinatura = null;
          return;
        }
        if (!backend.suportado) {
          return;
        }
        if (!preferencias.ativas) {
          await backend.cancelarPendentes();
          _assinatura = null;
          permitido = await backend.autorizado();
          return;
        }
        permitido = await backend.autorizado();
        if (!permitido && pedirPermissao) {
          permitido = await backend.pedirPermissao();
        }
        if (!permitido) {
          await backend.cancelarPendentes();
          _assinatura = null;
          return;
        }
        if (_assinatura == agenda.assinatura) {
          return;
        }
        // Limpa primeiro os avisos anteriores, incluindo os de prazos removidos.
        await backend.cancelarPendentes();
        _assinatura = null;
        for (final aviso in agenda.avisos) {
          if (podeAgendar?.call() == false) {
            await backend.cancelarPendentes();
            return;
          }
          await backend.agendar(aviso);
        }
        _assinatura = agenda.assinatura;
      } catch (_) {
        _assinatura = null;
        erro = t(
          "Não foi possível atualizar os avisos no telemóvel. Os teus dados continuam guardados. Tenta novamente.",
        );
        if (backend.suportado) {
          try {
            await backend.cancelarPendentes();
          } catch (_) {}
        }
      }
    });
    _fila = tarefa;
    return tarefa;
  }

  Future<void> testar({DateTime Function()? agora}) async {
    await _fila;
    if (podeAgendar?.call() == false ||
        !backend.suportado ||
        !await backend.autorizado()) {
      throw StateError(t("Ativa primeiro as notificações neste telemóvel."));
    }
    final local = tz.getLocation(await backend.fusoHorario());
    final data = tz.TZDateTime.from(
      agora?.call() ?? DateTime.now(),
      local,
    ).add(const Duration(minutes: 1));
    final fim = limiteAgendamento?.call();
    if (podeAgendar?.call() == false || (fim != null && !data.isBefore(fim))) {
      throw StateError(t("O teste de avisos está fora do período da BETA."));
    }
    await backend.agendar(
      AvisoPlaneado(
        id: 29999,
        instante: data,
        titulo: 'O Meu Pendura',
        texto: t(
          "O teu aviso de teste chegou. Os teus veículos, sempre contigo.",
        ),
      ),
    );
  }
}
