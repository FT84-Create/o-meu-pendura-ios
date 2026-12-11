import 'idiomas_app.dart';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';

const appCheckAtivo = bool.fromEnvironment('PENDURA_APP_CHECK');
const chaveRecaptchaPublica = String.fromEnvironment(
  'PENDURA_RECAPTCHA_SITE_KEY',
);
Future<void>? _inicioAppCheck;

class FalhaAppCheck implements Exception {
  const FalhaAppCheck();
  String get mensagem => t(
    "Não foi possível verificar a segurança desta versão. Tenta novamente ou contacta o suporte.",
  );
}

/// Só é ativado depois de registar o APK/Web na consola. Nunca inclui tokens
/// de depuração nem credenciais privadas na compilação de distribuição.
Future<void> iniciarAppCheck() async {
  if (!appCheckAtivo) return;
  final existente = _inicioAppCheck;
  if (existente != null) return existente;
  final tarefa = _ativar().catchError(
    (Object _) => throw const FalhaAppCheck(),
  );
  _inicioAppCheck = tarefa;
  try {
    await tarefa;
  } catch (_) {
    _inicioAppCheck = null;
    rethrow;
  }
}

Future<void> _ativar() async {
  if (kIsWeb && chaveRecaptchaPublica.isEmpty) {
    throw StateError(t("Falta a chave pública reCAPTCHA da edição Web."));
  }
  await FirebaseAppCheck.instance.activate(
    providerWeb: kIsWeb
        ? ReCaptchaEnterpriseProvider(chaveRecaptchaPublica)
        : null,
    providerAndroid: kReleaseMode
        ? const AndroidPlayIntegrityProvider()
        : const AndroidDebugProvider(),
    providerApple: const AppleDeviceCheckProvider(),
  );
}

Future<Map<String, String>> cabecalhosAppCheck() async {
  if (!appCheckAtivo) return const {};
  await iniciarAppCheck();
  try {
    final token = await FirebaseAppCheck.instance.getToken();
    if (token == null || token.isEmpty) throw const FalhaAppCheck();
    return {'X-Firebase-AppCheck': token};
  } catch (_) {
    throw const FalhaAppCheck();
  }
}
