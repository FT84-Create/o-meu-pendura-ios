import 'dart:io';

import 'package:o_meu_pendura/documentos_legais.dart';
import 'package:o_meu_pendura/regiao_app.dart';

Future<void> main() async {
  try {
    const marcador = '<!-- O Meu Pendura: documento legal gerado -->';
    for (final idioma in IdiomaApp.values) {
      await comRegiaoApp(RegiaoApp(idioma: idioma), () async {
        final subpasta = idioma == IdiomaApp.portugues
            ? ''
            : '${idioma.lingua}/';
        for (final entrada in [
          ('termos.html', 'TERMOS_BETA_TESTER_V1.md', termosBeta),
          ('privacidade.html', 'POLITICA_PRIVACIDADE.md', politicaPrivacidade),
        ]) {
          final html = File('web/$subpasta${entrada.$1}');
          if (await html.exists() &&
              !(await html.readAsString()).contains(marcador)) {
            throw const FileSystemException(
              'Existe uma página legal criada manualmente. Preserva-a antes de gerar.',
            );
          }
          await html.parent.create(recursive: true);
          await html.writeAsString(
            '$marcador\n${htmlDocumentoLegal(entrada.$3)}',
            flush: true,
          );
          final markdown = File(
            idioma == IdiomaApp.portugues
                ? entrada.$2
                : 'docs/$subpasta${entrada.$2}',
          );
          await markdown.parent.create(recursive: true);
          await markdown.writeAsString(entrada.$3.markdown(), flush: true);
        }
      });
    }
    stdout.writeln(
      'Termos e privacidade atualizados na app, em Markdown e nas páginas Web.',
    );
  } catch (_) {
    stderr.writeln(
      'Não foi possível preparar os documentos. Verifica as páginas existentes em web/termos.html e web/privacidade.html.',
    );
    exitCode = 1;
  }
}
