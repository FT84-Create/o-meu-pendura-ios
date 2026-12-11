import 'dart:async';

import 'package:o_meu_pendura/contas.dart';

class FonteContasTeste implements FonteContas {
  FonteContasTeste({PerfilUtilizador? inicial}) : perfil = inicial;
  final eventos = StreamController<PerfilUtilizador?>.broadcast();
  @override
  PerfilUtilizador? perfil;
  PerfilUtilizador proximoPerfil = const PerfilUtilizador(
    id: 'conta-a',
    email: 'teste@example.com',
    nome: 'Conta A',
  );
  int entradas = 0,
      criacoes = 0,
      confirmacoes = 0,
      recuperacoes = 0,
      eliminacoes = 0;
  Object? falha;
  bool falharConfirmacao = false;
  Completer<void>? pendente;

  @override
  Stream<PerfilUtilizador?> get alteracoes async* {
    yield perfil;
    yield* eventos.stream;
  }

  Future<void> _verificar() async {
    await pendente?.future;
    final erro = falha;
    if (erro != null) throw erro;
  }

  void mudarPerfil(PerfilUtilizador? novo) {
    perfil = novo;
    eventos.add(novo);
  }

  @override
  Future<void> entrar(String email, String palavraPasse) async {
    entradas++;
    await _verificar();
    mudarPerfil(proximoPerfil);
  }

  @override
  Future<void> criar(String nome, String email, String palavraPasse) async {
    criacoes++;
    await _verificar();
    mudarPerfil(
      PerfilUtilizador(id: proximoPerfil.id, nome: nome, email: email),
    );
  }

  @override
  Future<void> enviarConfirmacao() async {
    confirmacoes++;
    if (falharConfirmacao) throw const FalhaConta('Falha de envio simulada.');
    await _verificar();
  }

  @override
  Future<void> atualizar() async {
    await _verificar();
    final atual = perfil;
    if (atual != null) {
      mudarPerfil(
        PerfilUtilizador(
          id: atual.id,
          email: atual.email,
          nome: atual.nome,
          emailConfirmado: true,
        ),
      );
    }
  }

  @override
  Future<void> recuperar(String email) async {
    recuperacoes++;
    await _verificar();
  }

  @override
  Future<void> sair() async {
    await _verificar();
    mudarPerfil(null);
  }

  @override
  Future<void> eliminar(String utilizadorId, String palavraPasse) async {
    eliminacoes++;
    if (perfil?.id != utilizadorId) throw const FalhaConta('A sessão mudou.');
    await _verificar();
    if (perfil?.id != utilizadorId) throw const FalhaConta('A sessão mudou.');
    mudarPerfil(null);
  }

  Future<void> fechar() => eventos.close();
}
