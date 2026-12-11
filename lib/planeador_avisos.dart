import 'idiomas_app.dart';

import 'dart:convert';

import 'package:timezone/timezone.dart' as tz;

enum CategoriaAviso { inspecao, seguro, manutencao }

class PreferenciasAvisos {
  const PreferenciasAvisos({
    this.ativas = false,
    this.diasInspecao = 30,
    this.diasSeguro = 30,
    this.diasManutencao = 7,
    this.noDia = true,
    this.hora = 9,
    this.minuto = 0,
  });
  final bool ativas;
  final int? diasInspecao, diasSeguro, diasManutencao;
  final bool noDia;
  final int hora, minuto;

  int? antecedencia(CategoriaAviso categoria) => switch (categoria) {
    CategoriaAviso.inspecao => diasInspecao,
    CategoriaAviso.seguro => diasSeguro,
    CategoriaAviso.manutencao => diasManutencao,
  };

  factory PreferenciasAvisos.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic>) {
      throw FormatException(t("Preferências de notificações inválidas."));
    }
    int? dias(String chave, int padrao) {
      final n = valor.containsKey(chave) ? valor[chave] : padrao;
      if (n != null && (n is! int || n < 0 || n > 365)) {
        throw FormatException(t("Antecedência inválida."));
      }
      return n as int?;
    }

    final ativas = valor['ativas'] ?? false;
    final noDia = valor['noDia'] ?? true;
    final hora = valor['hora'] ?? 9;
    final minuto = valor['minuto'] ?? 0;
    if (ativas is! bool ||
        noDia is! bool ||
        hora is! int ||
        hora < 0 ||
        hora > 23 ||
        minuto is! int ||
        minuto < 0 ||
        minuto > 59) {
      throw FormatException(t("Horário de notificações inválido."));
    }
    return PreferenciasAvisos(
      ativas: ativas,
      noDia: noDia,
      hora: hora,
      minuto: minuto,
      diasInspecao: dias('diasInspecao', 30),
      diasSeguro: dias('diasSeguro', 30),
      diasManutencao: dias('diasManutencao', 7),
    );
  }

  Map<String, Object?> toJson() => {
    'ativas': ativas,
    'diasInspecao': diasInspecao,
    'diasSeguro': diasSeguro,
    'diasManutencao': diasManutencao,
    'noDia': noDia,
    'hora': hora,
    'minuto': minuto,
  };
}

class PrazoAviso {
  const PrazoAviso({
    required this.veiculo,
    required this.categoria,
    required this.data,
    this.trabalho = '',
  });
  final String veiculo;
  final CategoriaAviso categoria;
  final DateTime data;
  final String trabalho;
}

class AvisoPlaneado {
  const AvisoPlaneado({
    required this.id,
    required this.instante,
    required this.titulo,
    required this.texto,
  });
  final int id;
  final tz.TZDateTime instante;
  final String titulo, texto;

  Map<String, Object> toJson() => {
    'id': id,
    'instante': instante.millisecondsSinceEpoch,
    'fuso': instante.location.name,
    'titulo': titulo,
    'texto': texto,
  };
}

class AgendaAvisos {
  AgendaAvisos(List<AvisoPlaneado> todos, {int limite = 60})
    : avisos = List.unmodifiable(todos.take(limite)),
      adiados = todos.length > limite ? todos.length - limite : 0;
  final List<AvisoPlaneado> avisos;
  final int adiados;
  String get assinatura => jsonEncode(avisos.map((a) => a.toJson()).toList());
}

/// Datas de calendário, sem subtrair horas de um dia com mudança de horário.
AgendaAvisos planearAvisos(
  Iterable<PrazoAviso> prazos,
  PreferenciasAvisos preferencias,
  tz.TZDateTime agora,
) {
  final resultado = <AvisoPlaneado>[];
  if (preferencias.ativas) {
    for (final prazo in prazos) {
      final dias = preferencias.antecedencia(prazo.categoria);
      if (dias == null) {
        continue;
      }
      for (final antecedencia in {dias, if (preferencias.noDia) 0}) {
        final dia = DateTime.utc(
          prazo.data.year,
          prazo.data.month,
          prazo.data.day,
        ).subtract(Duration(days: antecedencia));
        final quando = tz.TZDateTime(
          agora.location,
          dia.year,
          dia.month,
          dia.day,
          preferencias.hora,
          preferencias.minuto,
        );
        if (!quando.isAfter(agora)) {
          continue;
        }
        final assunto = switch (prazo.categoria) {
          CategoriaAviso.inspecao => t("Inspeção"),
          CategoriaAviso.seguro => t("Seguro"),
          CategoriaAviso.manutencao => prazo.trabalho,
        };
        final data =
            '${prazo.data.day.toString().padLeft(2, '0')}/'
            '${prazo.data.month.toString().padLeft(2, '0')}/${prazo.data.year}';
        final detalhe = antecedencia == 0 ? 'hoje' : 'em $data';
        resultado.add(
          AvisoPlaneado(
            id: 0,
            instante: quando,
            titulo: '${prazo.veiculo} · $assunto',
            texto: t("{p0} {p1}. Consulta os detalhes no O Meu Pendura.", [
              assunto,
              detalhe,
            ]),
          ),
        );
      }
    }
  }
  resultado.sort((a, b) {
    final data = a.instante.compareTo(b.instante);
    if (data != 0) {
      return data;
    }
    final titulo = a.titulo.compareTo(b.titulo);
    return titulo != 0 ? titulo : a.texto.compareTo(b.texto);
  });
  return AgendaAvisos([
    for (var i = 0; i < resultado.length; i++)
      AvisoPlaneado(
        id: 20000 + i,
        instante: resultado[i].instante,
        titulo: resultado[i].titulo,
        texto: resultado[i].texto,
      ),
  ]);
}
