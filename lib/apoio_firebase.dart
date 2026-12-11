import 'idiomas_app.dart';

import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'apoio.dart';
import 'configuracao_contas.dart';
import 'acesso_beta.dart';
import 'app_check_pendura.dart';
import 'protocolo_apoio.dart';
import 'sessao_servicos.dart';

export 'sessao_servicos.dart' show SessaoServicos;

class ConfiguracaoEnvioApoio {
  const ConfiguracaoEnvioApoio({
    required this.projeto,
    required this.chavePublica,
  });
  final String projeto;
  final String chavePublica;
}

FirebaseOptions _opcoesInicializadas() => Firebase.app().options;

ConfiguracaoEnvioApoio configuracaoEnvioApoio({
  FirebaseOptions? Function()? lerOpcoesInicializadas,
  FirebaseOptions? Function()? lerOpcoesDoProjeto,
}) {
  FirebaseOptions? opcoes;
  try {
    opcoes = (lerOpcoesInicializadas ?? _opcoesInicializadas)();
  } on FirebaseException catch (erro) {
    if (erro.code != 'no-app') rethrow;
  }
  // O formulário REST só precisa das opções públicas. Uma falha ao iniciar
  // Authentication não deve impedir o apoio a convidados.
  opcoes ??= (lerOpcoesDoProjeto ?? opcoesFirebaseContas)();
  if (opcoes == null) {
    throw _falhaApoio(
      'configuracao_ausente',
      t(
        "O envio de mensagens ainda não está configurado nesta versão da app. Contacta o suporte.",
      ),
    );
  }
  return ConfiguracaoEnvioApoio(
    projeto: opcoes.projectId,
    chavePublica: opcoes.apiKey,
  );
}

http.Client criarClienteApoio() => http.Client();

FalhaApoio _falhaApoio(String codigo, String mensagem) {
  if (kDebugMode) debugPrint(t("[apoio] {p0}", [codigo]));
  return FalhaApoio(mensagem);
}

/// O servidor valida a conta, o intervalo de 1 minuto e 5 mensagens/hora.
/// A repetição só confirma o envio depois de comparar o conteúdo da conta.
class EnvioApoioFirebase implements EnvioApoio {
  const EnvioApoioFirebase({
    this.obterConfiguracao = configuracaoEnvioApoio,
    this.criarCliente = criarClienteApoio,
    this.obterSessao = sessaoServicosFirebase,
    this.cabecalhosProtecao = cabecalhosAppCheck,
    this.tempoLimite = const Duration(seconds: 20),
  });
  final ConfiguracaoEnvioApoio Function() obterConfiguracao;
  final http.Client Function() criarCliente;
  final Future<SessaoServicos?> Function() obterSessao;
  final Future<Map<String, String>> Function() cabecalhosProtecao;
  final Duration tempoLimite;

  @override
  Future<void> enviar(MensagemApoio mensagem) async {
    if (validarMensagemApoio(mensagem.mensagem) != null ||
        validarEmailApoio(mensagem.email) != null ||
        !RegExp(r'^[A-Za-z0-9]{20}$').hasMatch(mensagem.id)) {
      throw FalhaApoio(t("Verifica os campos da mensagem."));
    }
    final ConfiguracaoEnvioApoio config;
    try {
      config = obterConfiguracao();
      if (!RegExp(r'^[a-z][a-z0-9-]{4,28}[a-z0-9]$').hasMatch(config.projeto) ||
          config.chavePublica.isEmpty) {
        throw _falhaApoio(
          'configuracao_invalida',
          t(
            "O envio de mensagens não está configurado corretamente. Contacta o suporte.",
          ),
        );
      }
    } on FalhaApoio {
      rethrow;
    } catch (_) {
      throw _falhaApoio(
        'configuracao_erro',
        t(
          "Não foi possível carregar a configuração do serviço de apoio. Contacta o suporte.",
        ),
      );
    }
    http.Client? cliente;
    try {
      final sessao = await obterSessao();
      if (sessao == null) {
        throw _falhaApoio(
          'conta_necessaria',
          t(
            "Entra na conta para enviar pelo formulário. Se não conseguires entrar, copia a mensagem e contacta o suporte por email.",
          ),
        );
      }
      final base = 'projects/${config.projeto}/databases/(default)/documents';
      final headers = {
        'Content-Type': 'application/json; charset=utf-8',
        'Cache-Control': 'no-store',
        'Authorization': 'Bearer ${sessao.token}',
        ...await cabecalhosProtecao(),
      };
      cliente = criarCliente();
      Future<Map<String, dynamic>> ler(String caminho) async {
        final nome = '$base/$caminho';
        final r = await cliente!
            .post(
              Uri.https('firestore.googleapis.com', '/v1/$base:batchGet', {
                'key': config.chavePublica,
              }),
              headers: headers,
              body: jsonEncode({
                'documents': [nome],
              }),
            )
            .timeout(tempoLimite);
        _validarHttp(r.statusCode);
        return lerDocumentoBeta(jsonDecode(r.body), nome);
      }

      Future<bool> confirmar() async => confirmarMensagemApoio(
        resposta: await ler('apoio_mensagens/${mensagem.id}'),
        utilizadorId: sessao.utilizadorId,
        campos: mensagem.campos,
      );
      if (await confirmar()) return;
      final quota = await ler('apoio_limites/${sessao.utilizadorId}');
      final writes = escritasApoioProtegido(
        base: base,
        id: mensagem.id,
        utilizadorId: sessao.utilizadorId,
        campos: mensagem.campos,
        quota: quota,
      );
      // Revalida a identidade antes da gravação: nunca usa a sessão seguinte.
      final atual = await obterSessao();
      if (atual?.utilizadorId != sessao.utilizadorId) {
        throw FalhaApoio(t("A sessão mudou. Entra novamente antes de enviar."));
      }
      final resposta = await cliente
          .post(
            Uri.https('firestore.googleapis.com', '/v1/$base:commit', {
              'key': config.chavePublica,
            }),
            headers: headers,
            body: jsonEncode({'writes': writes}),
          )
          .timeout(tempoLimite);
      Object? dados;
      try {
        dados = jsonDecode(resposta.body);
      } catch (_) {
        throw _falhaApoio(
          'resposta_invalida_http_${resposta.statusCode}',
          t("Não foi possível confirmar o envio. Tenta novamente."),
        );
      }
      if (resposta.statusCode == 200 &&
          dados is Map &&
          dados['commitTime'] is String &&
          dados['writeResults'] is List &&
          (dados['writeResults'] as List).length == 2) {
        return;
      }
      if (resposta.statusCode == 409 || resposta.statusCode == 403) {
        if (await confirmar()) return;
      }
      _validarHttp(resposta.statusCode);
      throw _falhaApoio(
        'envio_incompleto',
        t(
          "Não foi possível confirmar o envio. Tenta novamente ou copia o texto.",
        ),
      );
    } on FalhaApoio {
      rethrow;
    } on FalhaAppCheck catch (e) {
      throw _falhaApoio('protecao_pendente', e.mensagem);
    } on FalhaLimiteApoio catch (e) {
      throw _falhaApoio('limite_envios', e.mensagem);
    } on TimeoutException {
      throw _falhaApoio(
        'tempo_limite',
        t(
          "A ligação demorou demasiado. O envio ainda não foi confirmado. Tenta novamente.",
        ),
      );
    } on http.ClientException {
      throw _falhaApoio(
        'ligacao_bloqueada',
        t(
          "Não foi possível contactar o serviço. Verifica a ligação e se o navegador permite o acesso ao serviço.",
        ),
      );
    } on FormatException {
      throw _falhaApoio(
        'resposta_invalida',
        t(
          "Não foi possível confirmar o envio. Tenta novamente ou copia o texto para o suporte.",
        ),
      );
    } catch (_) {
      throw _falhaApoio(
        'erro_interno',
        t(
          "Ocorreu um erro ao enviar a mensagem. Podes tentar novamente ou copiar o texto para o suporte.",
        ),
      );
    } finally {
      cliente?.close();
    }
  }

  void _validarHttp(int codigo) {
    if (codigo == 200) return;
    if (codigo == 429) {
      throw _falhaApoio(
        'quota_excedida',
        t("Foram feitos demasiados envios. Tenta mais tarde."),
      );
    }
    if (codigo == 401 || codigo == 403) {
      throw _falhaApoio(
        'autorizacao_http_$codigo',
        t(
          "O envio não foi autorizado. Confirma a conta, aguarda um minuto e tenta novamente. Podes copiar a mensagem para contactar por email.",
        ),
      );
    }
    throw _falhaApoio(
      'envio_http_$codigo',
      t(
        "O serviço de apoio está temporariamente indisponível. Tenta mais tarde.",
      ),
    );
  }
}
