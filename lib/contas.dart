import 'idiomas_app.dart';

import 'dart:async';

import 'package:flutter/foundation.dart';

@immutable
class PerfilUtilizador {
  const PerfilUtilizador({
    required this.id,
    required this.email,
    this.nome = '',
    this.emailConfirmado = false,
  });

  final String id;
  final String email;
  final String nome;
  final bool emailConfirmado;
  String get nomeApresentacao => nome.trim().isEmpty ? email : nome.trim();
}

class FalhaConta implements Exception {
  const FalhaConta(this.mensagem);
  final String mensagem;
}

abstract interface class FonteContas {
  PerfilUtilizador? get perfil;
  Stream<PerfilUtilizador?> get alteracoes;
  Future<void> entrar(String email, String palavraPasse);
  Future<void> criar(String nome, String email, String palavraPasse);
  Future<void> enviarConfirmacao();
  Future<void> atualizar();
  Future<void> recuperar(String email);
  Future<void> sair();
  Future<void> eliminar(String utilizadorId, String palavraPasse);
}

/// A autenticação é do Firebase; esta classe nunca guarda palavras-passe.
class GestorContas extends ChangeNotifier {
  GestorContas({FonteContas? fonte, this.falhaLigacao, this.diagnosticoLigacao})
    : _fonte = fonte {
    _perfil = fonte?.perfil;
    if (fonte == null) {
      _preparado.complete();
    } else {
      _subscricao = fonte.alteracoes.listen(
        (perfil) {
          if (!_preparado.isCompleted) _preparado.complete();
          if (!ocupado) {
            _perfil = perfil;
            _notificar();
          }
        },
        onError: (Object _) {
          if (!_preparado.isCompleted) _preparado.complete();
          erro = t("Não foi possível atualizar a sessão. Tenta novamente.");
          _notificar();
        },
      );
    }
  }

  final FonteContas? _fonte;
  final String? falhaLigacao;
  final String? diagnosticoLigacao;
  final _preparado = Completer<void>();
  StreamSubscription<PerfilUtilizador?>? _subscricao;
  PerfilUtilizador? _perfil;
  bool _terminado = false;
  bool ocupado = false;
  String? erro;
  String? mensagem;

  PerfilUtilizador? get perfil => _perfil;
  bool get disponivel => _fonte != null;
  bool get convidado => _perfil == null;

  Future<void> preparar() async {
    try {
      await _preparado.future.timeout(const Duration(seconds: 10));
    } on TimeoutException {
      _perfil = _fonte?.perfil;
    }
  }

  Future<bool> _executar(Future<void> Function(FonteContas) acao) async {
    if (ocupado || _terminado) return false;
    final fonte = _fonte;
    if (fonte == null) {
      erro = t(
        "O serviço de contas está indisponível. Podes continuar como convidado e tentar mais tarde.",
      );
      _notificar();
      return false;
    }
    ocupado = true;
    erro = null;
    mensagem = null;
    _notificar();
    try {
      await acao(fonte);
      return true;
    } on FalhaConta catch (falha) {
      erro = falha.mensagem;
      return false;
    } catch (_) {
      erro = t("Não foi possível concluir a operação. Tenta novamente.");
      return false;
    } finally {
      _perfil = fonte.perfil;
      ocupado = false;
      _notificar();
    }
  }

  Future<bool> entrar(String email, String palavraPasse) =>
      _executar((fonte) => fonte.entrar(email.trim(), palavraPasse));

  Future<bool> criar(
    String nome,
    String email,
    String palavraPasse,
  ) => _executar((fonte) async {
    await fonte.criar(nome.trim(), email.trim(), palavraPasse);
    try {
      await fonte.enviarConfirmacao();
      mensagem = t("Conta criada. Enviámos um email de confirmação.");
    } catch (_) {
      // A conta já existe: não apresentamos a criação como falhada.
      mensagem = t(
        "Conta criada. Podes reenviar o email de confirmação em A minha conta.",
      );
    }
  });

  Future<bool> enviarConfirmacao() => _executar((fonte) async {
    if (fonte.perfil == null) {
      throw FalhaConta(t("Entra primeiro na tua conta."));
    }
    await fonte.enviarConfirmacao();
    mensagem = t("Email de confirmação enviado. Verifica também o spam.");
  });

  Future<bool> atualizar() => _executar((fonte) async {
    await fonte.atualizar();
    mensagem = fonte.perfil?.emailConfirmado == true
        ? t("Email confirmado.")
        : t(
            "O email ainda não está confirmado. Abre a ligação que te enviámos.",
          );
  });

  Future<bool> recuperar(String email) => _executar((fonte) async {
    await fonte.recuperar(email.trim());
    mensagem = t(
      "Se existir uma conta com esse email, receberás uma ligação para escolher uma nova palavra-passe.",
    );
  });

  Future<bool> sair() => _executar((fonte) => fonte.sair());

  Future<bool> eliminar({
    required String utilizadorId,
    required String palavraPasse,
    required Future<void> Function(String) prepararDados,
    required Future<void> Function(String) limparDados,
  }) => _executar((fonte) async {
    void verificarSessao() {
      if (fonte.perfil?.id != utilizadorId || utilizadorId.isEmpty) {
        throw FalhaConta(t("A sessão mudou. Volta a abrir A minha conta."));
      }
    }

    verificarSessao();
    if (palavraPasse.isEmpty) {
      throw FalhaConta(t("Indica a tua palavra-passe para confirmar."));
    }
    // Verifica os dados locais antes da ação irreversível no servidor.
    try {
      await prepararDados(utilizadorId);
    } catch (_) {
      throw FalhaConta(
        t(
          "Não foi possível preparar a limpeza deste aparelho. A conta foi mantida. Tenta novamente.",
        ),
      );
    }
    verificarSessao();
    await fonte.eliminar(utilizadorId, palavraPasse);
    try {
      await limparDados(utilizadorId);
      mensagem = t(
        "Conta eliminada. A garagem desta conta neste aparelho foi apagada.",
      );
    } catch (_) {
      // A conta já foi eliminada: não apresentar uma falha de limpeza como
      // uma falha da eliminação no servidor nem repetir a ação remota.
      mensagem = t(
        "Conta eliminada. A limpeza dos dados neste aparelho ficou pendente. Usa Concluir limpeza local para tentar novamente.",
      );
    }
  });

  void _notificar() {
    if (!_terminado) notifyListeners();
  }

  @override
  void dispose() {
    _terminado = true;
    unawaited(_subscricao?.cancel());
    super.dispose();
  }
}

String? validarEmailConta(String? valor) {
  final email = valor?.trim() ?? '';
  if (email.isEmpty) return t("Indica o teu email.");
  if (email.length > 254 ||
      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return t("Indica um email válido.");
  }
  return null;
}

String? validarNomeConta(String? valor) {
  final nome = valor?.trim() ?? '';
  if (nome.isEmpty) return t("Indica o teu nome.");
  if (nome.length > 60) return t("Usa um nome até 60 caracteres.");
  return null;
}
