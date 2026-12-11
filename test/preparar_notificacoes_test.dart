import 'package:flutter_test/flutter_test.dart';

import '../tool/preparar_notificacoes.dart';

void main() {
  const kotlin = '''plugins {
    id("com.android.application")
    id("kotlin-android")
}
android {
    namespace = "pt.trindade.pendura"
    compileSdk = flutter.compileSdkVersion
    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_11
        targetCompatibility = JavaVersion.VERSION_11
    }
    kotlinOptions {
        jvmTarget = JavaVersion.VERSION_11.toString()
    }
    defaultConfig {
        applicationId = "pt.trindade.pendura"
        minSdk = flutter.minSdkVersion
        targetSdk = flutter.targetSdkVersion
    }
}
''';
  test(
    'Configura Kotlin sem perder identificadores e é idempotente com CRLF',
    () {
      final primeiro = configurarGradleNotificacoes(
        kotlin.replaceAll('\n', '\r\n'),
        kotlin: true,
      );
      expect(primeiro, contains('isCoreLibraryDesugaringEnabled = true'));
      expect(primeiro, contains('com.android.tools:desugar_jdk_libs:2.1.4'));
      expect(primeiro, contains('maxOf(flutter.minSdkVersion, 24)'));
      expect(primeiro, contains('pt.trindade.pendura'));
      expect(primeiro, contains('targetSdk = flutter.targetSdkVersion'));
      expect(primeiro, contains('\r\n'));
      expect(configurarGradleNotificacoes(primeiro, kotlin: true), primeiro);
    },
  );
  test('Suporta Groovy e conserva SDKs mais recentes', () {
    const groovy = '''android {
    compileSdkVersion 37
    defaultConfig {
        minSdkVersion 26
        targetSdkVersion 37
    }
}
''';
    final s = configurarGradleNotificacoes(groovy, kotlin: false);
    expect(s, contains('compileSdkVersion 37'));
    expect(s, contains('minSdkVersion 26'));
    expect(s, contains('coreLibraryDesugaringEnabled true'));
    expect(configurarGradleNotificacoes(s, kotlin: false), s);
  });
  test('Alinha o alvo Kotlin no DSL compilerOptions recente', () {
    const base = '''android {
    compileSdk = 37
    defaultConfig {
        minSdk = 24
    }
}
kotlin {
    compilerOptions {
        jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_21
    }
}
''';
    final s = configurarGradleNotificacoes(base, kotlin: true);
    expect(s, contains('JvmTarget.JVM_17'));
    expect(s, isNot(contains('JvmTarget.JVM_21')));
    expect(configurarGradleNotificacoes(s, kotlin: true), s);
  });
  test('Mantém permissões existentes e configura reinício sem alarmes exatos', () {
    const manifesto =
        '''<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <uses-permission android:name="android.permission.CAMERA" />
    <application android:label="O Meu Pendura"><activity android:name=".MainActivity" /></application>
</manifest>''';
    final s = configurarManifestoNotificacoes(manifesto);
    expect(s, contains('android.permission.CAMERA'));
    expect(s, contains('android.permission.RECEIVE_BOOT_COMPLETED'));
    expect(s, contains('ScheduledNotificationBootReceiver'));
    expect(s, isNot(contains('SCHEDULE_EXACT_ALARM')));
    expect(configurarManifestoNotificacoes(s), s);
  });
  test(
    'Configura AppDelegate Swift clássico e mantém a inscrição dos plugins',
    () {
      const swift = '''import Flutter
import UIKit
class AppDelegate: FlutterAppDelegate {
  override func application(_ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}''';
      final s = configurarDelegateNotificacoes(swift, swift: true);
      expect(s, contains('GeneratedPluginRegistrant.register(with: self)'));
      expect(s, contains('UNUserNotificationCenter.current().delegate = self'));
      expect(configurarDelegateNotificacoes(s, swift: true), s);
    },
  );
  test('Suporta AppDelegate de engine implícito e Objective-C', () {
    const novo = '''import Flutter
class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {}
}''';
    final s = configurarDelegateNotificacoes(novo, swift: true);
    expect(s, contains('didInitializeImplicitFlutterEngine'));
    expect(s, contains('didFinishLaunchingWithOptions'));
    expect(configurarDelegateNotificacoes(s, swift: true), s);
    const objc =
        '- (BOOL)application:(UIApplication *)app didFinishLaunchingWithOptions:(NSDictionary *)options { return YES; }';
    final o = configurarDelegateNotificacoes(objc, swift: false);
    expect(o, contains('UNUserNotificationCenterDelegate'));
    expect(configurarDelegateNotificacoes(o, swift: false), o);
  });
  test('Atualiza mínimos antigos sem baixar AGP e Gradle modernos', () {
    final s = prepararNotificacoes({
      'android/settings.gradle.kts':
          'id("com.android.application") version "8.9.1" apply false',
      'android/gradle/wrapper/gradle-wrapper.properties': 'distributionUrl=https\\://services.gradle.org/distributions/gradle-8.10.2-all.zip',
      'ios/Podfile': "# platform :ios, '12.0'",
    });
    expect(s['android/settings.gradle.kts'], contains('8.11.1'));
    expect(s.values.join(), contains('gradle-8.13-all.zip'));
    expect(s['ios/Podfile'], "platform :ios, '13.0'");
    expect(prepararNotificacoes(s), s);
    const moderno = 'id("com.android.application") version "9.1.1" apply false';
    expect(
      prepararNotificacoes({'android/settings.gradle.kts': moderno})
          .values
          .single,
      moderno,
    );
  });
  test('Configurações incompletas são rejeitadas antes da escrita', () {
    expect(
      () => configurarGradleNotificacoes('android {', kotlin: true),
      throwsFormatException,
    );
    expect(
      () => configurarManifestoNotificacoes('<manifest/>'),
      throwsFormatException,
    );
  });
}
