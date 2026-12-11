import 'idiomas_app.dart';

import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import 'documentos_legais.dart';

const emailApoio = 'o.meu.pendura@gmail.com';
const colecaoMensagensApoio = 'apoio_mensagens';
const limiteMensagemApoio = 2000;

enum AssuntoApoio {
  duvida('Dúvida'),
  sugestao('Sugestão'),
  problema('Problema'),
  opiniao('Opinião');

  const AssuntoApoio(this._rotulo);
  final String _rotulo;
  String get rotulo => t(_rotulo);
}

@immutable
class InformacoesApoio {
  const InformacoesApoio({
    this.versao = '',
    this.compilacao = '',
    required this.plataforma,
  });

  final String versao;
  final String compilacao;
  final String plataforma;
  String get versaoApresentacao => versao.isEmpty
      ? tituloVersaoBeta
      : compilacao.isEmpty
      ? t("{p0} · BETA TESTER V1", [versao])
      : t("{p0} ({p1}) · BETA TESTER V1", [versao, compilacao]);
}

typedef LerInformacoesApoio = Future<InformacoesApoio> Function();

Future<InformacoesApoio> lerInformacoesApoio() async {
  final sistema = switch (defaultTargetPlatform) {
    TargetPlatform.android => 'Android',
    TargetPlatform.iOS => 'iOS',
    TargetPlatform.windows => 'Windows',
    TargetPlatform.macOS => 'macOS',
    TargetPlatform.linux => 'Linux',
    TargetPlatform.fuchsia => t("Fuchsia"),
  };
  final plataforma = kIsWeb ? t("Web · {p0}", [sistema]) : sistema;
  try {
    final pacote = await PackageInfo.fromPlatform().timeout(
      const Duration(seconds: 4),
    );
    return InformacoesApoio(
      versao: pacote.version,
      compilacao: pacote.buildNumber,
      plataforma: plataforma,
    );
  } catch (_) {
    // A ajuda continua acessível se a plataforma não devolver a versão.
    return InformacoesApoio(plataforma: plataforma);
  }
}

@immutable
class MensagemApoio {
  const MensagemApoio({
    required this.id,
    required this.assunto,
    required this.mensagem,
    required this.email,
    required this.informacoes,
  });

  factory MensagemApoio.criar({
    required AssuntoApoio assunto,
    required String mensagem,
    required String email,
    required InformacoesApoio informacoes,
  }) {
    const caracteres =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final aleatorio = Random.secure();
    final id = List.generate(
      20,
      (_) => caracteres[aleatorio.nextInt(caracteres.length)],
    ).join();
    return MensagemApoio(
      id: id,
      assunto: assunto,
      mensagem: mensagem.trim(),
      email: email.trim(),
      informacoes: informacoes,
    );
  }

  final String id;
  final AssuntoApoio assunto;
  final String mensagem;
  final String email;
  final InformacoesApoio informacoes;

  Map<String, String> get campos => {
    'categoria': assunto.name,
    'mensagem': mensagem,
    'email': email,
    'versao': informacoes.versao.substring(
      0,
      min(informacoes.versao.length, 64),
    ),
    'compilacao': informacoes.compilacao.substring(
      0,
      min(informacoes.compilacao.length, 64),
    ),
    'plataforma': informacoes.plataforma.substring(
      0,
      min(informacoes.plataforma.length, 64),
    ),
  };

  String get textoParaCopiar =>
      t("O Meu Pendura — {p0}\n\n{p1}\n\n{p2}Versão: {p3}\nPlataforma: {p4}", [
        assunto.rotulo,
        mensagem,
        email.isEmpty ? '' : t("Email para resposta: {p0}\n", [email]),
        informacoes.versaoApresentacao,
        informacoes.plataforma,
      ]);

  bool corresponde(AssuntoApoio categoria, String texto, String contacto) =>
      assunto == categoria &&
      mensagem == texto.trim() &&
      email == contacto.trim();
}

String? validarMensagemApoio(String? valor) {
  final texto = valor?.trim() ?? '';
  if (texto.length < 10) {
    return t("Escreve uma mensagem com pelo menos 10 caracteres.");
  }
  if (texto.length > limiteMensagemApoio) {
    return t("Usa até 2000 caracteres.");
  }
  return null;
}

String? validarEmailApoio(String? valor) {
  final email = valor?.trim() ?? '';
  if (email.isEmpty) return null;
  if (email.length > 254 ||
      !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
    return t("Indica um email válido ou deixa o campo vazio.");
  }
  return null;
}

class FalhaApoio implements Exception {
  const FalhaApoio(this.mensagem);
  final String mensagem;
}

abstract interface class EnvioApoio {
  Future<void> enviar(MensagemApoio mensagem);
}
