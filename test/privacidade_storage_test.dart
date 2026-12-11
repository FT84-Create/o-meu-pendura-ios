import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/documentos_legais.dart';
import 'package:o_meu_pendura/privacidade_storage.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test('Sem decisão os termos e a contagem ficam desativados', () async {
    final p = await PrivacidadeStorage().carregar();
    expect(p.termosAceites, isFalse);
    expect(p.permiteContagem, isFalse);
    await expectLater(
      PrivacidadeStorage().alterarContagem(true),
      throwsStateError,
    );
    expect(
      await SharedPreferencesAsync().getString(PrivacidadeStorage.chave),
      isNull,
    );
  });
  test('Aceitação não autoriza implicitamente a contagem', () async {
    final storage = PrivacidadeStorage();
    await storage.aceitar(contagem: false, agora: DateTime.utc(2026, 12, 1));
    final p = await storage.carregar();
    expect(p.termosAceites, isTrue);
    expect(p.permiteContagem, isFalse);
    expect(p.documentos, versaoDocumentosLegais);
  });
  test('Retirar contagem preserva aceitação, data e documento', () async {
    final storage = PrivacidadeStorage();
    await storage.aceitar(contagem: true, agora: DateTime.utc(2026, 12, 1));
    await storage.alterarContagem(false);
    final p = await storage.carregar();
    expect(p.termosAceites, isTrue);
    expect(p.permiteContagem, isFalse);
    expect(p.aceiteEm, DateTime.utc(2026, 12, 1));
  });
  test(
    'Dados inválidos ou documento antigo nunca autorizam contagem',
    () async {
      final storage = PrivacidadeStorage(), prefs = SharedPreferencesAsync();
      for (final texto in [
        '{"contagem":true}',
        'invalid-json',
        jsonEncode({
          'documentos': 'betatester-v1-2026-11-30',
          'contagem': true,
          'aceiteEm': '2026-11-30T00:00:00Z',
        }),
        jsonEncode({
          'documentos': versaoDocumentosLegais,
          'contagem': true,
          'aceiteEm': '2026-11-30',
        }),
      ]) {
        await prefs.setString(PrivacidadeStorage.chave, texto);
        expect(await storage.permiteContagem(), isFalse);
      }
    },
  );
}
