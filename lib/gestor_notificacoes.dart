import 'idiomas_app.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as dados_tz;

import 'garagem_storage.dart';
import 'planeador_avisos.dart';
import 'servico_avisos.dart';
import 'perfil_local.dart';

class GestorNotificacoes extends ChangeNotifier {
  GestorNotificacoes(
    BackendAvisos backend, {
    this._utilizadorId,
    this.podeAgendar,
    this.limiteAgendamento,
    this.autorizarAlteracoes,
  }) : servico = ServicoAgendaAvisos(
         backend,
         podeAgendar: podeAgendar,
         limiteAgendamento: limiteAgendamento,
       );
  final bool Function()? podeAgendar;
  final DateTime? Function()? limiteAgendamento;
  final Future<void> Function(String?)? autorizarAlteracoes;
  static const chave = 'o_meu_pendura.notificacoes.v1';
  final ServicoAgendaAvisos servico;
  final _storage = SharedPreferencesAsync();
  PreferenciasAvisos preferencias = const PreferenciasAvisos();
  bool abriuPorAviso = false;
  bool carregadas = false;
  String? erro;
  Future<void>? _inicio;
  Future<void> _fila = Future.value();
  String? _utilizadorId;
  String? get utilizadorId => _utilizadorId;
  String get _chaveLocal => chaveLocalDoPerfil(chave, _utilizadorId);

  Future<void> alterarPerfil(String? utilizadorId) {
    final tarefa = _fila.then((_) async {
      await iniciar();
      if (_utilizadorId == utilizadorId) return;
      // Retira os avisos da sessão anterior antes de ler o perfil seguinte.
      await servico.atualizar(const PreferenciasAvisos(), []);
      _utilizadorId = utilizadorId;
      abriuPorAviso = false;
      preferencias = const PreferenciasAvisos();
      try {
        final texto = await _storage.getString(_chaveLocal);
        if (texto != null) {
          preferencias = PreferenciasAvisos.fromJson(jsonDecode(texto));
        }
        await _sincronizar(false);
      } catch (_) {
        erro = t(
          "Não foi possível ler os avisos desta conta. Tenta novamente.",
        );
        notifyListeners();
      }
    });
    _fila = tarefa;
    return tarefa;
  }

  Future<void> iniciar() => _inicio ??= _iniciar();
  Future<void> _iniciar() async {
    try {
      dados_tz.initializeTimeZones();
      final texto = await _storage.getString(_chaveLocal);
      preferencias = texto == null
          ? const PreferenciasAvisos()
          : PreferenciasAvisos.fromJson(jsonDecode(texto));
      await servico.backend.iniciar(() {
        abriuPorAviso = true;
        notifyListeners();
      });
      abriuPorAviso = abriuPorAviso || servico.backend.abriuPorAviso;
      carregadas = true;
    } catch (_) {
      erro = t(
        "Não foi possível preparar as notificações. Verifica a configuração da app e tenta novamente.",
      );
    }
    notifyListeners();
  }

  Future<void> sincronizar({bool pedirPermissao = false}) {
    final tarefa = _fila.then((_) => _sincronizar(pedirPermissao));
    _fila = tarefa;
    return tarefa;
  }

  Future<void> _sincronizar(bool pedirPermissao) async {
    await iniciar();
    if (!carregadas) {
      return;
    }
    try {
      if (!preferencias.ativas || podeAgendar?.call() == false) {
        await servico.atualizar(
          podeAgendar?.call() == false
              ? const PreferenciasAvisos()
              : preferencias,
          [],
          pedirPermissao: pedirPermissao,
        );
        erro = servico.erro;
        notifyListeners();
        return;
      }
      final veiculos = await GaragemStorage(utilizadorId: _utilizadorId)
          .carregar();
      final prazos = <PrazoAviso>[
        for (final v in veiculos) ...[
          if (v.proximaInspecao case final data?)
            PrazoAviso(
              veiculo: v.nome,
              categoria: CategoriaAviso.inspecao,
              data: data,
            ),
          if (v.seguroAte case final data?)
            PrazoAviso(
              veiculo: v.nome,
              categoria: CategoriaAviso.seguro,
              data: data,
            ),
          for (final m in v.manutencoes)
            if (m.data case final data?)
              PrazoAviso(
                veiculo: v.nome,
                categoria: CategoriaAviso.manutencao,
                data: data,
                trabalho: m.titulo,
              ),
        ],
      ];
      await servico.atualizar(
        preferencias,
        prazos,
        pedirPermissao: pedirPermissao,
      );
      erro = servico.erro;
    } catch (_) {
      erro = t(
        "Não foi possível ler os prazos da garagem. Os avisos anteriores não foram alterados.",
      );
    }
    notifyListeners();
  }

  Future<void> guardar(PreferenciasAvisos novas) {
    final perfilAoAbrir = _utilizadorId;
    final tarefa = _fila.then((_) async {
      await iniciar();
      if (!carregadas) {
        throw StateError(t("As notificações ainda não estão disponíveis."));
      }
      if (perfilAoAbrir != _utilizadorId) {
        throw StateError(
          t("A sessão foi alterada. Volta a abrir as notificações."),
        );
      }
      await autorizarAlteracoes?.call(perfilAoAbrir);
      if (perfilAoAbrir != _utilizadorId) {
        throw StateError(
          t("A sessão foi alterada. Volta a abrir as notificações."),
        );
      }
      // Serializa a gravação com a troca de perfil e nunca grava na conta nova
      // uma edição que estava aberta na sessão anterior.
      final validadas = PreferenciasAvisos.fromJson(novas.toJson());
      await _storage.setString(_chaveLocal, jsonEncode(validadas.toJson()));
      preferencias = validadas;
      await _sincronizar(novas.ativas);
    });
    // O chamador recebe a falha, mas a fila continua utilizável para recuperar.
    _fila = tarefa.then<void>((_) {}, onError: (Object _) {});
    return tarefa;
  }

  Future<void> tentarNovamente() async {
    if (!carregadas) {
      _inicio = null;
    }
    await sincronizar();
  }
}
