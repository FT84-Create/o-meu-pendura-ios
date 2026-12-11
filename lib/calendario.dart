import 'idiomas_app.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' as services;
import 'package:pendura_calendario/pendura_calendario.dart';
import 'package:url_launcher/url_launcher.dart';

import 'evento_calendario.dart';

Future<ResultadoCalendario> abrirEventoNoCalendario(
  EventoCalendario evento,
  DestinoCalendario destino,
) async {
  final nativo =
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  if (destino == DestinoCalendario.google || !nativo) {
    final abriu = await launchUrl(
      evento.googleUri,
      mode: LaunchMode.externalApplication,
    );
    return abriu
        ? ResultadoCalendario.aberto
        : ResultadoCalendario.indisponivel;
  }
  try {
    final resposta = await PenduraCalendario.abrir(
      titulo: evento.titulo,
      descricao: evento.descricao,
      ano: evento.data.year,
      mes: evento.data.month,
      dia: evento.data.day,
    );
    return ResultadoCalendario.values.firstWhere((r) => r.name == resposta);
  } on services.PlatformException catch (erro) {
    if (erro.code == 'SEM_PERMISSAO') {
      throw FalhaCalendario(
        t(
          "Permite o acesso ao calendário nas definições do iPhone e tenta novamente. Também podes usar o Google Calendário.",
        ),
      );
    }
    return ResultadoCalendario.indisponivel;
  } on services.MissingPluginException {
    throw FalhaCalendario(
      t(
        "Fecha e volta a abrir a app. Se o calendário continuar indisponível, utiliza a opção Google Calendário.",
      ),
    );
  }
}
