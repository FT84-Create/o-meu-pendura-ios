import 'idiomas_app.dart';

import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import 'configuracao_contas.dart';
import 'contas.dart';
import 'app_check_pendura.dart';
import 'dados_remotos_conta.dart';

class FalhaArranqueContas implements Exception {
  const FalhaArranqueContas(this.mensagem, this.codigo);
  final String mensagem;
  final String codigo;
}

FirebaseOptions validarOpcoesContas(FirebaseOptions? opcoes) {
  if (opcoes == null) {
    throw FalhaArranqueContas(
      t(
        "Esta versão não tem a ligação às contas preparada. Contacta o suporte.",
      ),
      'firebase/configuracao-ausente',
    );
  }
  if (opcoes.apiKey.isEmpty ||
      opcoes.appId.isEmpty ||
      opcoes.projectId.isEmpty) {
    throw FalhaArranqueContas(
      t(
        "A configuração das contas desta versão está incompleta. Contacta o suporte.",
      ),
      'firebase/opcoes-incompletas',
    );
  }
  return opcoes;
}

FalhaArranqueContas diagnosticarArranqueContas(Object erro) {
  if (erro is FalhaArranqueContas) return erro;
  if (erro is UnsupportedError) {
    return FalhaArranqueContas(
      t(
        "As contas ainda não estão configuradas para esta plataforma nesta versão.",
      ),
      'firebase/plataforma-nao-configurada',
    );
  }
  if (erro is TimeoutException) {
    return FalhaArranqueContas(
      t(
        "O serviço demorou demasiado a iniciar. Volta a abrir a app e tenta novamente.",
      ),
      'firebase/tempo-limite',
    );
  }
  String parteSegura(String valor) =>
      RegExp(r'^[a-zA-Z0-9_./-]{1,100}$').hasMatch(valor)
      ? valor
      : 'codigo-indisponivel';
  if (erro is FirebaseException) {
    return FalhaArranqueContas(
      t(
        "Não foi possível iniciar as contas nesta versão. Copia o diagnóstico e envia-o ao suporte.",
      ),
      'firebase/${parteSegura(erro.plugin)}/${parteSegura(erro.code)}',
    );
  }
  return FalhaArranqueContas(
    t(
      "Não foi possível iniciar as contas nesta versão. Copia o diagnóstico e envia-o ao suporte.",
    ),
    'firebase/arranque/${parteSegura(erro.runtimeType.toString())}',
  );
}

Future<FonteContas> _abrirFonteFirebase() async {
  var etapa = 'configuracao';
  try {
    // O Firebase no iPhone lê as opções do GoogleService-Info.plist.
    final usarConfiguracaoIos =
        !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    final opcoes = usarConfiguracaoIos
        ? null
        : validarOpcoesContas(opcoesFirebaseContas());
    etapa = 'inicializacao';
    final app = await Firebase.initializeApp(options: opcoes);
    if (usarConfiguracaoIos) validarOpcoesContas(app.options);
    etapa = 'protecao';
    try {
      await iniciarAppCheck();
    } on FalhaAppCheck {
      // Preserva a identidade para consulta/exportação. Os pedidos REST
      // continuam a exigir a verificação e falham fechados se ela não existir.
      if (kDebugMode) debugPrint('[contas] firebase/app-check-pendente');
    }
    etapa = 'autenticacao';
    final auth = FirebaseAuth.instanceFor(app: app);
    etapa = 'idioma';
    await auth.setLanguageCode('pt');
    return ContasFirebase(auth);
  } catch (erro) {
    final falha = diagnosticarArranqueContas(erro);
    throw FalhaArranqueContas(falha.mensagem, '${falha.codigo}/$etapa');
  }
}

Future<GestorContas> iniciarContas({
  Future<FonteContas> Function()? obterFonte,
}) async {
  try {
    final fonte = await (obterFonte ?? _abrirFonteFirebase)();
    final gestor = GestorContas(fonte: fonte);
    await gestor.preparar();
    return gestor;
  } catch (erro) {
    final falha = diagnosticarArranqueContas(erro);
    // Não expor a mensagem bruta, opções, chaves ou pilha da exceção.
    if (kDebugMode) debugPrint('[contas] ${falha.codigo}');
    return GestorContas(
      falhaLigacao: falha.mensagem,
      diagnosticoLigacao: falha.codigo,
    );
  }
}

class ContasFirebase implements FonteContas {
  ContasFirebase(this.auth);
  final FirebaseAuth auth;

  static PerfilUtilizador? _ler(User? user) => user == null
      ? null
      : PerfilUtilizador(
          id: user.uid,
          email: user.email ?? '',
          nome: user.displayName ?? '',
          emailConfirmado: user.emailVerified,
        );

  @override
  PerfilUtilizador? get perfil => _ler(auth.currentUser);

  @override
  Stream<PerfilUtilizador?> get alteracoes => auth.userChanges().map(_ler);

  Future<void> _traduzir(Future<void> Function() acao) async {
    try {
      await acao();
    } on FirebaseAuthException catch (e) {
      throw FalhaConta(mensagemErroConta(e.code));
    }
  }

  @override
  Future<void> entrar(String email, String palavraPasse) => _traduzir(() async {
    await auth.signInWithEmailAndPassword(email: email, password: palavraPasse);
  });

  @override
  Future<void> criar(String nome, String email, String palavraPasse) =>
      _traduzir(() async {
        final resposta = await auth.createUserWithEmailAndPassword(
          email: email,
          password: palavraPasse,
        );
        final user = resposta.user;
        if (user == null) {
          throw FalhaConta(t("Não foi possível criar a conta."));
        }
        try {
          await user.updateDisplayName(nome);
        } on FirebaseAuthException {
          // A identidade já foi criada e continua válida mesmo sem o nome.
        }
      });

  @override
  Future<void> enviarConfirmacao() => _traduzir(() async {
    final user = auth.currentUser;
    if (user == null) throw FalhaConta(t("Entra primeiro na tua conta."));
    if (!user.emailVerified) await user.sendEmailVerification();
  });

  @override
  Future<void> atualizar() => _traduzir(() async {
    try {
      await auth.currentUser?.reload();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-disabled' ||
          e.code == 'user-not-found' ||
          e.code == 'user-token-expired' ||
          e.code == 'invalid-user-token') {
        await auth.signOut();
      }
      rethrow;
    }
  });

  @override
  Future<void> recuperar(String email) => _traduzir(() async {
    try {
      await auth.sendPasswordResetEmail(email: email);
    } on FirebaseAuthException catch (e) {
      if (e.code != 'user-not-found') rethrow;
    }
  });

  @override
  Future<void> sair() => _traduzir(auth.signOut);

  @override
  Future<void> eliminar(String utilizadorId, String palavraPasse) =>
      _traduzir(() async {
        final user = auth.currentUser;
        if (user == null || user.uid != utilizadorId || user.email == null) {
          throw FalhaConta(t("A sessão mudou. Volta a entrar na tua conta."));
        }
        final credencial = EmailAuthProvider.credential(
          email: user.email!,
          password: palavraPasse,
        );
        await user.reauthenticateWithCredential(credencial);
        if (auth.currentUser?.uid != utilizadorId) {
          throw FalhaConta(t("A sessão mudou. A conta não foi eliminada."));
        }
        await apagarDadosRemotosConta(utilizadorId);
        if (auth.currentUser?.uid != utilizadorId) {
          throw FalhaConta(t("A sessão mudou. A conta não foi eliminada."));
        }
        await user.delete();
      });
}

String mensagemErroConta(String codigo) => switch (codigo) {
  'invalid-email' => t("Indica um email válido."),
  'email-already-in-use' => t(
    "Já existe uma conta com esse email. Entra ou recupera a palavra-passe.",
  ),
  'weak-password' => t("Escolhe uma palavra-passe mais forte."),
  'invalid-credential' ||
  'user-not-found' ||
  'wrong-password' ||
  'invalid-login-credentials' => t(
    "O email ou a palavra-passe não estão corretos.",
  ),
  'user-disabled' => t("Esta conta está desativada."),
  'too-many-requests' => t(
    "Foram feitas demasiadas tentativas. Tenta mais tarde.",
  ),
  'network-request-failed' => t(
    "Não foi possível ligar ao serviço. Verifica a ligação à Internet.",
  ),
  'operation-not-allowed' || 'configuration-not-found' => t(
    "O serviço de contas ainda não está disponível. Podes continuar como convidado.",
  ),
  'user-token-expired' || 'invalid-user-token' || 'requires-recent-login' => t(
    "A sessão expirou. Volta a entrar na tua conta.",
  ),
  _ => t("Não foi possível concluir a operação. Tenta novamente."),
};
