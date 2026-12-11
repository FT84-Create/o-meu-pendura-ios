enum DestinoCalendario { sistema, google }

enum ResultadoCalendario { aberto, guardado, cancelado, indisponivel }

class FalhaCalendario implements Exception {
  const FalhaCalendario(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class EventoCalendario {
  const EventoCalendario({
    required this.titulo,
    required this.data,
    required this.descricao,
  });
  final String titulo, descricao;
  final DateTime data;

  String _dia(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}'
      '${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';

  /// Dias inteiros com fim exclusivo, sem deslocar a data ao mudar de fuso.
  Uri get googleUri {
    final inicio = DateTime.utc(data.year, data.month, data.day);
    final fim = DateTime.utc(data.year, data.month, data.day + 1);
    return Uri.https('calendar.google.com', '/calendar/render', {
      'action': 'TEMPLATE',
      'text': titulo,
      'dates': '${_dia(inicio)}/${_dia(fim)}',
      'details': descricao,
    });
  }
}

typedef AbrirEventoCalendario = Future<ResultadoCalendario> Function(
  EventoCalendario evento,
  DestinoCalendario destino,
);
