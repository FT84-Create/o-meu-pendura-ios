import 'dart:convert';
import 'dart:io';

/// Gera o catálogo incluído na app. Não faz pedidos de rede.
void main() {
  final pasta = Directory('lib/l10n');
  final catalogos = <String, Map<String, dynamic>>{
    for (final idioma in ['pt', 'en', 'es'])
      idioma: jsonDecode(
        File('${pasta.path}/app_$idioma.arb').readAsStringSync(),
      ) as Map<String, dynamic>,
  };
  final original = catalogos['pt']!;
  final chaves = original.keys.where((k) => !k.startsWith('@')).toSet();
  Map<String, int> argumentos(String texto) {
    final resultado = <String, int>{};
    for (final m in RegExp(r'\{p\d+\}').allMatches(texto)) {
      resultado.update(m[0]!, (n) => n + 1, ifAbsent: () => 1);
    }
    return resultado;
  }

  String literal(String s) => jsonEncode(s).replaceAll(r'$', r'\$');
  final saida = StringBuffer(
    '// Gerado por tool/gerar_idiomas.dart a partir dos catálogos ARB.\n'
    '// Edita os ficheiros ARB e volta a executar o gerador.\n'
    'const mensagensApp = <String, Map<String, String>>{\n',
  );
  for (final idioma in ['en', 'es']) {
    final catalogo = catalogos[idioma]!;
    final atuais = catalogo.keys.where((k) => !k.startsWith('@')).toSet();
    if (atuais.length != chaves.length || !atuais.containsAll(chaves)) {
      throw FormatException('Catálogo $idioma incompleto.');
    }
    saida.writeln('  ${literal(idioma)}: {');
    for (final chave in chaves.toList()..sort()) {
      final fonte = original[chave] as String;
      final destino = catalogo[chave];
      if (destino is! String || destino.isEmpty) {
        throw FormatException('Tradução $idioma/$chave vazia.');
      }
      final a = argumentos(fonte), b = argumentos(destino);
      if (a.length != b.length || a.keys.any((k) => a[k] != b[k])) {
        throw FormatException('Argumentos alterados em $idioma/$chave.');
      }
      saida.writeln('    ${literal(fonte)}: ${literal(destino)},');
    }
    saida.writeln('  },');
  }
  saida.writeln('};');
  File('${pasta.path}/mensagens_app.dart').writeAsStringSync(saida.toString());
  stdout.writeln(
    '${chaves.length} textos validados em português, inglês e espanhol.',
  );
}
