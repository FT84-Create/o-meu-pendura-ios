import 'package:flutter/services.dart';

/// Android devolve "aberto" quando mostra o editor. Apenas o delegado do
/// editor iOS consegue confirmar "guardado" ou "cancelado".
class PenduraCalendario {
  static const _canal = MethodChannel('pt.omeupendura/calendario');

  static Future<String> abrir({
    required String titulo,
    required String descricao,
    required int ano,
    required int mes,
    required int dia,
  }) async {
    final resultado = await _canal.invokeMethod<String>('abrir', {
      'titulo': titulo,
      'descricao': descricao,
      'ano': ano,
      'mes': mes,
      'dia': dia,
    });
    if (!{
      'aberto',
      'guardado',
      'cancelado',
      'indisponivel',
    }.contains(resultado)) {
      throw PlatformException(
        code: 'RESPOSTA_INVALIDA',
        message: 'O calendário não confirmou a operação.',
      );
    }
    return resultado!;
  }
}
