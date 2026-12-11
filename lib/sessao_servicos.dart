import 'idiomas_app.dart';

import 'package:firebase_auth/firebase_auth.dart';

class SessaoServicos {
  const SessaoServicos({required this.utilizadorId, required this.token});
  final String utilizadorId;
  final String token;
}

Future<SessaoServicos?> sessaoServicosFirebase() async {
  final auth = FirebaseAuth.instance;
  final user = auth.currentUser;
  if (user == null || user.isAnonymous) return null;
  final token = await user.getIdToken();
  if (token == null ||
      token.isEmpty ||
      auth.currentUser?.uid != user.uid ||
      auth.currentUser?.isAnonymous != false) {
    throw StateError(t("A sessão foi alterada."));
  }
  return SessaoServicos(utilizadorId: user.uid, token: token);
}
