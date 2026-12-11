import 'idiomas_app.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'acesso_beta.dart';
import 'apoio.dart';
import 'apoio_firebase.dart';
import 'app_check_pendura.dart';
import 'privacidade_storage.dart';
import 'documentos_legais.dart';

Future<String> tokenContaBeta(String uid) async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null || user.isAnonymous || user.uid != uid) {
    throw FalhaAcessoBeta(
      t("Entra novamente na conta para confirmar o acesso."),
    );
  }
  final token = await user.getIdToken();
  if (token == null ||
      auth.currentUser?.uid != uid ||
      auth.currentUser?.isAnonymous != false) {
    throw FalhaAcessoBeta(t("A sessão foi alterada. Entra novamente."));
  }
  return token;
}

bool eAndroidNativoBeta() =>
    !kIsWeb && kReleaseMode && defaultTargetPlatform == TargetPlatform.android;

class AcessoBetaFirebase {
  AcessoBetaFirebase({
    this.obterConfiguracao = configuracaoEnvioApoio,
    this.obterToken = tokenContaBeta,
    this.criarCliente = criarClienteApoio,
    this.tempoLimite = const Duration(seconds: 15),
    this.cabecalhosProtecao = cabecalhosAppCheck,
    ContadorAtivacoesBeta? contador,
  }) : contador = contador ?? ContadorAtivacoesBeta();

  final ConfiguracaoEnvioApoio Function() obterConfiguracao;
  final Future<String> Function(String) obterToken;
  final http.Client Function() criarCliente;
  final Duration tempoLimite;
  final Future<Map<String, String>> Function() cabecalhosProtecao;
  final ContadorAtivacoesBeta contador;

  Future<RespostaAcessoBeta> consultar(String uid) async {
    http.Client? cliente;
    try {
      final config = obterConfiguracao();
      if (!RegExp(r'^[a-z][a-z0-9-]{4,28}[a-z0-9]$').hasMatch(config.projeto) ||
          config.chavePublica.isEmpty ||
          uid.isEmpty ||
          uid.contains('/')) {
        throw FalhaAcessoBeta(
          t("A configuração da BETA está incompleta. Contacta o suporte."),
        );
      }
      final token = await obterToken(uid);
      final cabecalhos = {
        'Content-Type': 'application/json; charset=utf-8',
        'Authorization': 'Bearer $token',
        'Cache-Control': 'no-store',
        ...await cabecalhosProtecao(),
      };
      final base = 'projects/${config.projeto}/databases/(default)/documents';
      cliente = criarCliente();
      Future<Map<String, dynamic>> obter(String caminho) async {
        final nome = '$base/$caminho';
        final resposta = await cliente!
            .post(
              Uri.https('firestore.googleapis.com', '/v1/$base:batchGet', {
                'key': config.chavePublica,
              }),
              headers: cabecalhos,
              body: jsonEncode({
                'documents': [nome],
              }),
            )
            .timeout(tempoLimite);
        if (resposta.statusCode == 401 || resposta.statusCode == 403) {
          throw FalhaAcessoBeta(
            t(
              "O serviço não autorizou o acesso à BETA. Confirma a sessão e tenta novamente. Se persistir, contacta o suporte.",
            ),
          );
        }
        if (resposta.statusCode != 200) {
          throw FalhaAcessoBeta(
            t(
              "O serviço da BETA está temporariamente indisponível. Tenta novamente.",
            ),
          );
        }
        return lerDocumentoBeta(jsonDecode(resposta.body), nome);
      }

      final configuracao = await obter('beta_config/publica');
      final documento = configuracao['found'];
      final campos = documento is Map<String, dynamic>
          ? documento['fields']
          : null;
      if (campos is! Map<String, dynamic> ||
          campos['ativa'] is! Map ||
          campos['ativa']['booleanValue'] is! bool ||
          campos['fimExclusivo'] is! Map) {
        throw FalhaAcessoBeta(
          t(
            "A BETA ainda não foi configurada no servidor. Contacta o suporte.",
          ),
        );
      }
      final ativa = campos['ativa']['booleanValue'] as bool;
      final fim = lerInstanteBeta(campos['fimExclusivo']['timestampValue']);
      final servidor = lerInstanteBeta(configuracao['readTime']);
      if (!ativa || !servidor.isBefore(fim)) {
        return RespostaAcessoBeta(
          permitido: false,
          servidor: servidor,
          fimExclusivo: fim,
          mensagem: ativa
              ? t("O período desta BETA terminou.")
              : t("A BETA está temporariamente suspensa."),
        );
      }
      // As regras confirmam a conta e request.time. Um documento "missing"
      // autorizado vale como comprovativo; não há concessões guardadas offline.
      final acesso = await obter('beta_acesso/$uid');
      final instante = lerInstanteBeta(acesso['readTime']);
      if (!instante.isBefore(fim)) {
        return RespostaAcessoBeta(
          permitido: false,
          servidor: instante,
          fimExclusivo: fim,
          mensagem: t("O período desta BETA terminou."),
        );
      }
      try {
        await contador.registar(
          cliente,
          base,
          config.chavePublica,
          cabecalhos,
          utilizadorId: uid,
        );
      } catch (_) {
        // A contagem é auxiliar: uma falha não impede um acesso autorizado.
      }
      return RespostaAcessoBeta(
        permitido: true,
        servidor: instante,
        fimExclusivo: fim,
      );
    } on FalhaAppCheck catch (e) {
      throw FalhaAcessoBeta(e.mensagem);
    } on FalhaAcessoBeta {
      rethrow;
    } on FormatException {
      throw FalhaAcessoBeta(
        t(
          "A resposta do serviço da BETA é inválida. Tenta novamente ou contacta o suporte.",
        ),
      );
    } catch (_) {
      throw FalhaAcessoBeta(
        t(
          "Não foi possível confirmar o acesso online. Verifica a ligação e tenta novamente.",
        ),
      );
    } finally {
      cliente?.close();
    }
  }
}

/// Conta primeiras ativações Android; não representa aparelhos físicos únicos.
/// O ID não é incluído nas cópias .pendura.json nem contém dados da conta.
class ContadorAtivacoesBeta {
  ContadorAtivacoesBeta({
    this.deveContar = eAndroidNativoBeta,
    this.lerInformacoes = lerInformacoesApoio,
    this.obterConsentimento = consentimentoContagemBeta,
  });
  final bool Function() deveContar;
  final LerInformacoesApoio lerInformacoes;
  final Future<bool> Function() obterConsentimento;
  static const chaveId = 'o_meu_pendura.beta.instalacao.v2';
  static const chaveConfirmada = 'o_meu_pendura.beta.contada.v2';
  bool _tentou = false;

  Future<void> registar(
    http.Client cliente,
    String base,
    String chave,
    Map<String, String> cabecalhos, {
    required String utilizadorId,
  }) async {
    if (_tentou || !deveContar() || !await obterConsentimento()) return;
    _tentou = true;
    final preferencias = SharedPreferencesAsync();
    if (await preferencias.getBool(chaveConfirmada) == true) return;
    var id = await preferencias.getString(chaveId);
    if (id == null || !RegExp(r'^[a-f0-9]{32}$').hasMatch(id)) {
      final aleatorio = Random.secure();
      id = List.generate(
        16,
        (_) => aleatorio.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      await preferencias.setString(chaveId, id);
    }
    final info = await lerInformacoes();
    String curto(String s) => s.length > 64 ? s.substring(0, 64) : s;
    final corpo = {
      'writes': [
        {
          'update': {
            'name': '$base/beta_instalacoes/$id',
            'fields': {
              'versao': {'stringValue': curto(info.versao)},
              'compilacao': {'stringValue': curto(info.compilacao)},
              'plataforma': {'stringValue': 'Android'},
              'utilizadorId': {'stringValue': utilizadorId},
              'edicao': {'stringValue': edicaoBeta},
            },
          },
          'currentDocument': {'exists': false},
          'updateTransforms': [
            {'fieldPath': 'criadaEm', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
        {
          'update': {
            'name': '$base/beta_estatisticas/tester_v1',
            'fields': {
              'ultimaInstalacao': {'stringValue': id},
            },
          },
          'updateMask': {
            'fieldPaths': ['ultimaInstalacao'],
          },
          'updateTransforms': [
            {
              'fieldPath': 'total',
              'increment': {'integerValue': '1'},
            },
            {'fieldPath': 'atualizadoEm', 'setToServerValue': 'REQUEST_TIME'},
          ],
        },
      ],
    };
    final resposta = await cliente
        .post(
          Uri.https('firestore.googleapis.com', '/v1/$base:commit', {
            'key': chave,
          }),
          headers: cabecalhos,
          body: jsonEncode(corpo),
        )
        .timeout(const Duration(seconds: 5));
    final dados = jsonDecode(resposta.body);
    final completa =
        resposta.statusCode == 200 &&
        dados is Map &&
        dados['commitTime'] is String &&
        dados['writeResults'] is List &&
        (dados['writeResults'] as List).length == 2;
    final jaContada =
        resposta.statusCode == 409 &&
        dados is Map &&
        dados['error'] is Map &&
        dados['error']['status'] == 'ALREADY_EXISTS';
    if (completa || jaContada) {
      await preferencias.setBool(chaveConfirmada, true);
    }
  }
}

Future<bool> consentimentoContagemBeta() =>
    PrivacidadeStorage().permiteContagem();
