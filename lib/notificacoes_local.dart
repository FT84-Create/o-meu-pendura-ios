import 'idiomas_app.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';

import 'planeador_avisos.dart';
import 'servico_avisos.dart';

class NotificacoesLocal implements BackendAvisos {
  final _plugin = FlutterLocalNotificationsPlugin();
  @override
  bool get suportado =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  @override
  bool abriuPorAviso = false;

  @override
  Future<void> iniciar(void Function() onAbrir) async {
    if (!suportado) {
      return;
    }
    final ok = await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_pendura_notificacao'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          defaultPresentBadge: false,
        ),
      ),
      onDidReceiveNotificationResponse: (_) => onAbrir(),
    );
    // O plugin no iOS devolve false quando ainda não pedimos autorização.
    if (ok == null ||
        (defaultTargetPlatform == TargetPlatform.android && !ok)) {
      throw StateError(t("Não foi possível iniciar as notificações."));
    }
    abriuPorAviso =
        (await _plugin.getNotificationAppLaunchDetails())
            ?.didNotificationLaunchApp ??
        false;
  }

  @override
  Future<String> fusoHorario() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  @override
  Future<bool> autorizado() async {
    if (!suportado) {
      return false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.areNotificationsEnabled() ??
          false;
    }
    final estado = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.checkPermissions();
    return estado?.isEnabled == true || estado?.isProvisionalEnabled == true;
  }

  @override
  Future<bool> pedirPermissao() async {
    if (!suportado) {
      return false;
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, sound: true, badge: false) ??
        false;
  }

  @override
  Future<void> cancelarPendentes() => _plugin.cancelAllPendingNotifications();

  @override
  Future<void> agendar(AvisoPlaneado aviso) => _plugin.zonedSchedule(
    id: aviso.id,
    scheduledDate: aviso.instante,
    title: aviso.titulo,
    body: aviso.texto,
    payload: 'garagem',
    androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    notificationDetails: NotificationDetails(
      android: AndroidNotificationDetails(
        'prazos_veiculos_v1',
        t("Prazos dos veículos"),
        channelDescription: t(
          "Inspeções, seguros e manutenções do O Meu Pendura",
        ),
        importance: Importance.high,
        priority: Priority.high,
        icon: 'ic_pendura_notificacao',
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentSound: true,
        presentBadge: false,
        threadIdentifier: 'prazos_veiculos',
      ),
    ),
  );
}
