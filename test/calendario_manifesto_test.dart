import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('O Android aceita as consultas de calendário do manifesto', () {
    final manifesto = File(
      'packages/pendura_calendario/android/src/main/AndroidManifest.xml',
    ).readAsStringSync();
    final consultas = RegExp(r'<intent\b[^>]*>([\s\S]*?)</intent>')
        .allMatches(manifesto)
        .toList();
    expect(consultas, isNotEmpty);

    final tipos = <String>{};
    for (final consulta in consultas) {
      final conteudo = consulta.group(1)!;
      final acoes = RegExp(r'<action\b[^>]*android:name="([^"]+)"')
          .allMatches(conteudo)
          .map((m) => m.group(1))
          .toList();
      final dados = RegExp(r'android:mimeType="([^"]+)"')
          .allMatches(conteudo)
          .toList();

      expect(acoes, ['android.intent.action.INSERT']);
      expect(
        dados,
        hasLength(1),
        reason: 'O Android rejeita consultas com mais de um tipo de dados.',
      );
      tipos.add(dados.single.group(1)!);
    }
    expect(tipos, {
      'vnd.android.cursor.item/event',
      'vnd.android.cursor.dir/event',
    });
  });
}
