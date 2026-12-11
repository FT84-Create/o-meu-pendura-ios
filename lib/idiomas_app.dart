import 'regiao_app.dart';
import 'l10n/mensagens_app.dart';

/// Só os textos da aplicação passam por esta função. Os nomes, notas,
/// documentos e outros conteúdos introduzidos pelo utilizador são preservados.
String t(String original, [List<Object?> argumentos = const []]) {
  final idioma = regiaoApp.idioma.lingua;
  final traduzido = mensagensApp[idioma]?[original] ?? original;
  return traduzido.replaceAllMapped(RegExp(r'\{p(\d+)\}'), (m) {
    final indice = int.parse(m[1]!);
    return indice < argumentos.length ? '${argumentos[indice]}' : m[0]!;
  });
}
