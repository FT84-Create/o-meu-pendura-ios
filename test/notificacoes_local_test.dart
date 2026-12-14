import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/notificacoes_local.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('iOS prepara os avisos com o pedido de autorização adiado', () async {
    const canal = MethodChannel('dexterous.com/flutter/local_notifications');
    final mensageiro =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final plataformaAnterior = debugDefaultTargetPlatformOverride;
    addTearDown(() {
      mensageiro.setMockMethodCallHandler(canal, null);
      canal.setMethodCallHandler(null);
      debugDefaultTargetPlatformOverride = plataformaAnterior;
    });
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    IOSFlutterLocalNotificationsPlugin.registerWith();

    final chamadas = <String>[];
    var permiteAvisos = false;
    mensageiro.setMockMethodCallHandler(canal, (chamada) async {
      chamadas.add(chamada.method);
      switch (chamada.method) {
        case 'initialize':
          expect(
            chamada.arguments,
            containsPair('requestAlertPermission', false),
          );
          expect(
            chamada.arguments,
            containsPair('requestSoundPermission', false),
          );
          expect(
            chamada.arguments,
            containsPair('requestBadgePermission', false),
          );
          return false;
        case 'getNotificationAppLaunchDetails':
          return {'notificationLaunchedApp': false};
        case 'checkPermissions':
          return {'isEnabled': permiteAvisos};
        case 'requestPermissions':
          expect(chamada.arguments, containsPair('alert', true));
          expect(chamada.arguments, containsPair('sound', true));
          permiteAvisos = true;
          return permiteAvisos;
        default:
          throw MissingPluginException(chamada.method);
      }
    });

    final avisos = NotificacoesLocal();
    await avisos.iniciar(() {});
    expect(chamadas, ['initialize', 'getNotificationAppLaunchDetails']);
    expect(await avisos.autorizado(), isFalse);
    expect(await avisos.pedirPermissao(), isTrue);
    expect(await avisos.autorizado(), isTrue);
  });
}
