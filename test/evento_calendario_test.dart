import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/evento_calendario.dart';

void main() {
  test('Eventos de dia inteiro terminam no dia seguinte, incluindo fim do ano e ano bissexto', () {
    for (final caso in [
      (DateTime(2030, 12, 31), '20301231/20310101'),
      (DateTime(2032, 2, 29), '20320229/20320301'),
      (DateTime(2030, 3, 31), '20300331/20300401'),
    ]) {
      final e = EventoCalendario(
        titulo: 'Inspeção',
        data: caso.$1,
        descricao: 'Prazo',
      );
      expect(e.googleUri.queryParameters['dates'], caso.$2);
    }
  });
  test(
    'O URL Google preserva acentos e separadores sem alterar os parâmetros',
    () {
      final e = EventoCalendario(
        titulo: 'Revisão & pneus + escovas',
        data: DateTime(2030, 6, 20),
        descricao: 'Linha 1\nLinha 2? & text=outro',
      );
      final uri = Uri.parse(e.googleUri.toString());
      expect(uri.scheme, 'https');
      expect(uri.host, 'calendar.google.com');
      expect(uri.queryParameters['action'], 'TEMPLATE');
      expect(uri.queryParameters['text'], e.titulo);
      expect(uri.queryParameters['details'], e.descricao);
      expect(uri.queryParameters, hasLength(4));
    },
  );
}
