import 'dart:io';

String _normalizar(String s) => s.replaceAll('\r\n', '\n');

int _fecho(String texto, int inicio) {
  var nivel = 0;
  String? aspas;
  for (var i = inicio; i < texto.length; i++) {
    final c = texto[i];
    if (aspas != null) {
      if (c == r'\') {
        i++;
      } else if (c == aspas) {
        aspas = null;
      }
      continue;
    }
    if (c == '"' || c == "'") {
      aspas = c;
      continue;
    }
    if (texto.startsWith('//', i)) {
      final fim = texto.indexOf('\n', i);
      if (fim < 0) {
        break;
      }
      i = fim;
      continue;
    }
    if (texto.startsWith('/*', i)) {
      final fim = texto.indexOf('*/', i + 2);
      if (fim < 0) {
        break;
      }
      i = fim + 1;
      continue;
    }
    if (c == '{') {
      nivel++;
    }
    if (c == '}' && --nivel == 0) {
      return i;
    }
  }
  throw const FormatException(
    'Bloco de configuração incompleto. Nada foi alterado.',
  );
}

String _incluirBloco(String texto, String nome, List<String> linhas) {
  final m = RegExp(
    '^([ \\t]*)${RegExp.escape(nome)}\\s*\\{',
    multiLine: true,
  ).firstMatch(texto);
  if (m == null) {
    return '$texto\n$nome {\n${linhas.map((s) => '    $s').join('\n')}\n}\n';
  }
  final abre = texto.indexOf('{', m.start);
  final fecha = _fecho(texto, abre);
  var corpo = texto.substring(abre + 1, fecha);
  for (final linha in linhas) {
    final chave = linha.split(RegExp(r'\s|=')).first;
    final padrao = RegExp(
      '^[ \\t]*${RegExp.escape(chave)}(?:\\s|=)[^\\n]*',
      multiLine: true,
    );
    final inserida = '${m[1]}    $linha';
    corpo = padrao.hasMatch(corpo)
        ? corpo.replaceFirst(padrao, inserida)
        : '$corpo\n$inserida\n';
  }
  return texto.replaceRange(abre + 1, fecha, corpo);
}

String configurarGradleNotificacoes(String original, {required bool kotlin}) {
  var s = _normalizar(original);
  final android = RegExp(r'^android\s*\{', multiLine: true).firstMatch(s);
  if (android == null) {
    throw const FormatException('Não encontrei android { no Gradle da app.');
  }
  final abre = s.indexOf('{', android.start);
  final fecha = _fecho(s, abre);
  var corpo = s.substring(abre + 1, fecha);
  final compilacao = RegExp(
    r'(^[ \t]*compileSdk(?:Version)?\s*(?:=\s*)?)([^\n]+)',
    multiLine: true,
  );
  final sdk = compilacao.firstMatch(corpo);
  if (sdk == null) {
    throw const FormatException('Não encontrei compileSdk no Gradle da app.');
  }
  final atual = sdk[2]!.trim();
  String minimo(String valor, int n) {
    final numero = int.tryParse(valor);
    if (numero != null) {
      return '${numero < n ? n : numero}';
    }
    if (valor.startsWith('maxOf(') || valor.startsWith('Math.max(')) {
      return valor;
    }
    if (valor.contains('flutter.')) {
      return kotlin ? 'maxOf($valor, $n)' : 'Math.max($valor, $n)';
    }
    throw FormatException(
      'Valor personalizado "$valor". Consulta LEIA-ME_NOTIFICACOES.md.',
    );
  }

  corpo = corpo.replaceRange(
    sdk.start,
    sdk.end,
    '${sdk[1]}${minimo(atual, 36)}',
  );
  corpo = _incluirBloco(
    corpo,
    'compileOptions',
    kotlin
        ? [
            'isCoreLibraryDesugaringEnabled = true',
            'sourceCompatibility = JavaVersion.VERSION_17',
            'targetCompatibility = JavaVersion.VERSION_17',
          ]
        : [
            'coreLibraryDesugaringEnabled true',
            'sourceCompatibility JavaVersion.VERSION_17',
            'targetCompatibility JavaVersion.VERSION_17',
          ],
  );
  final minSdk = RegExp(
    r'(^[ \t]*minSdk(?:Version)?\s*(?:=\s*)?)([^\n]+)',
    multiLine: true,
  );
  final min = minSdk.firstMatch(corpo);
  if (min == null) {
    throw const FormatException('Não encontrei minSdk no Gradle da app.');
  }
  corpo = corpo.replaceRange(
    min.start,
    min.end,
    '${min[1]}${minimo(min[2]!.trim(), 24)}',
  );
  if (RegExp(r'\bkotlinOptions\s*\{').hasMatch(corpo)) {
    corpo = _incluirBloco(corpo, 'kotlinOptions', [
      'jvmTarget = JavaVersion.VERSION_17.toString()',
    ]);
  }
  s = s.replaceRange(abre + 1, fecha, corpo);
  s = s.replaceAllMapped(
    RegExp(r'jvmTarget\.set\([^\n]+\)'),
    (_) => 'jvmTarget.set(org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17)',
  );
  if (!s.contains('kotlinOptions') &&
      s.contains('compilerOptions') &&
      !s.contains('jvmTarget.set(')) {
    s = _incluirBloco(s, 'compilerOptions', [
      'jvmTarget = org.jetbrains.kotlin.gradle.dsl.JvmTarget.JVM_17',
    ]);
  }
  if (!s.contains('com.android.tools:desugar_jdk_libs:')) {
    s += kotlin
        ? '\ndependencies {\n    coreLibraryDesugaring("com.android.tools:desugar_jdk_libs:2.1.4")\n}\n'
        : "\ndependencies {\n    coreLibraryDesugaring 'com.android.tools:desugar_jdk_libs:2.1.4'\n}\n";
  } else {
    s = s.replaceAllMapped(
      RegExp(r'com.android.tools:desugar_jdk_libs:(\d+\.\d+\.\d+)'),
      (m) => _anterior(m[1]!, '2.1.4')
          ? 'com.android.tools:desugar_jdk_libs:2.1.4'
          : m[0]!,
    );
  }
  return original.contains('\r\n') ? s.replaceAll('\n', '\r\n') : s;
}

bool _anterior(String a, String b) {
  final aa = a.split('.').map(int.parse).toList();
  final bb = b.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final x = i < aa.length ? aa[i] : 0;
    final y = i < bb.length ? bb[i] : 0;
    if (x != y) {
      return x < y;
    }
  }
  return false;
}

String configurarManifestoNotificacoes(String original) {
  var s = _normalizar(original);
  if (!s.contains('</manifest>') || !s.contains('</application>')) {
    throw const FormatException('AndroidManifest.xml incompleto.');
  }
  for (final permissao in ['POST_NOTIFICATIONS', 'RECEIVE_BOOT_COMPLETED']) {
    if (!s.contains('android.permission.$permissao')) {
      s = s.replaceFirst(
        '<application',
        '<uses-permission android:name="android.permission.$permissao" />\n    <application',
      );
    }
  }
  const marcador = '<!-- O Meu Pendura: avisos locais -->';
  if (!s.contains(marcador)) {
    if (s.contains(
      'com.dexterous.flutterlocalnotifications.ScheduledNotification',
    )) {
      throw const FormatException(
        'Já existem receivers de notificações. Consulta o LEIA-ME antes de os alterar.',
      );
    }
    s = s.replaceFirst('</application>', '''$marcador
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationReceiver" />
        <receiver android:exported="false" android:name="com.dexterous.flutterlocalnotifications.ScheduledNotificationBootReceiver">
            <intent-filter>
                <action android:name="android.intent.action.BOOT_COMPLETED" />
                <action android:name="android.intent.action.MY_PACKAGE_REPLACED" />
                <action android:name="android.intent.action.QUICKBOOT_POWERON" />
                <action android:name="com.htc.intent.action.QUICKBOOT_POWERON" />
            </intent-filter>
        </receiver>
    </application>''');
  }
  return original.contains('\r\n') ? s.replaceAll('\n', '\r\n') : s;
}

String configurarDelegateNotificacoes(String original, {required bool swift}) {
  if (original.contains('UNUserNotificationCenter.current().delegate') ||
      original.contains(
        '[UNUserNotificationCenter currentNotificationCenter].delegate',
      )) {
    return original;
  }
  var s = _normalizar(original);
  if (swift) {
    final padrao = RegExp(
      r'override\s+func\s+application\s*\([\s\S]*?didFinishLaunchingWithOptions[\s\S]*?\)\s*->\s*Bool\s*\{',
    );
    final m = padrao.firstMatch(s);
    const linha = '\n    UNUserNotificationCenter.current().delegate = self\n';
    if (m != null) {
      s = s.replaceRange(m.end, m.end, linha);
    } else {
      final classe = RegExp(
        r'class\s+AppDelegate\s*:\s*FlutterAppDelegate[^\{]*\{',
      ).firstMatch(s);
      if (classe == null) {
        throw const FormatException(
          'AppDelegate Swift personalizado: consulta o LEIA-ME.',
        );
      }
      s = s.replaceRange(classe.end, classe.end, '''
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {$linha
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
''');
    }
    if (!s.contains('import UserNotifications')) {
      s = 'import UserNotifications\n$s';
    }
  } else {
    final m = RegExp(r'didFinishLaunchingWithOptions[^\{]*\{').firstMatch(s);
    if (m == null) {
      throw const FormatException(
        'AppDelegate Objective-C personalizado: consulta o LEIA-ME.',
      );
    }
    s = s.replaceRange(
      m.end,
      m.end,
      '\n  [UNUserNotificationCenter currentNotificationCenter].delegate = (id<UNUserNotificationCenterDelegate>) self;\n',
    );
    if (!s.contains('UserNotifications/UserNotifications.h')) {
      s = '#import <UserNotifications/UserNotifications.h>\n$s';
    }
  }
  return original.contains('\r\n') ? s.replaceAll('\n', '\r\n') : s;
}

Map<String, String> prepararNotificacoes(Map<String, String> ficheiros) {
  final resultado = Map<String, String>.of(ficheiros);
  for (final caminho in ficheiros.keys) {
    final conteudo = ficheiros[caminho]!;
    if (caminho == 'android/app/src/main/AndroidManifest.xml') {
      resultado[caminho] = configurarManifestoNotificacoes(conteudo);
    } else if (caminho == 'android/app/build.gradle.kts' ||
        caminho == 'android/app/build.gradle') {
      resultado[caminho] = configurarGradleNotificacoes(
        conteudo,
        kotlin: caminho.endsWith('.kts'),
      );
    } else if (caminho.endsWith('AppDelegate.swift') ||
        caminho.endsWith('AppDelegate.m')) {
      resultado[caminho] = configurarDelegateNotificacoes(
        conteudo,
        swift: caminho.endsWith('.swift'),
      );
    } else if (caminho == 'ios/Podfile') {
      final p = RegExp(
        r'''^\s*#?\s*platform\s*:ios,\s*['"]([0-9.]+)['"]''',
        multiLine: true,
      );
      final m = p.firstMatch(conteudo);
      if (m != null && _anterior(m[1]!, '13.0')) {
        resultado[caminho] = conteudo.replaceRange(
          m.start,
          m.end,
          "platform :ios, '13.0'",
        );
      }
    } else if (caminho.endsWith('project.pbxproj')) {
      resultado[caminho] = conteudo.replaceAllMapped(
        RegExp(r'IPHONEOS_DEPLOYMENT_TARGET\s*=\s*([0-9.]+);'),
        (m) => _anterior(m[1]!, '13.0')
            ? 'IPHONEOS_DEPLOYMENT_TARGET = 13.0;'
            : m[0]!,
      );
    } else if (caminho.contains('settings.gradle') ||
        caminho == 'android/build.gradle') {
      resultado[caminho] = conteudo
          .replaceAllMapped(
            RegExp(
              r'''(id\s*\(?["']com\.android\.application["']\)?\s+version\s+["'])([0-9.]+)(["'])''',
            ),
            (m) =>
                '${m[1]}${_anterior(m[2]!, '8.11.1') ? '8.11.1' : m[2]}${m[3]}',
          )
          .replaceAllMapped(
            RegExp(r'(com.android.tools.build:gradle:)([0-9.]+)'),
            (m) => '${m[1]}${_anterior(m[2]!, '8.11.1') ? '8.11.1' : m[2]}',
          );
    } else if (caminho.endsWith('gradle-wrapper.properties')) {
      resultado[caminho] = conteudo.replaceAllMapped(
        RegExp(r'gradle-(\d+\.\d+(?:\.\d+)?)-(all|bin)\.zip'),
        (m) => _anterior(m[1]!, '8.13') ? 'gradle-8.13-${m[2]}.zip' : m[0]!,
      );
    }
  }
  return resultado;
}

void main() {
  final caminhos = [
    'android/app/src/main/AndroidManifest.xml',
    'android/app/build.gradle.kts',
    'android/app/build.gradle',
    'android/settings.gradle.kts',
    'android/settings.gradle',
    'android/build.gradle',
    'android/gradle/wrapper/gradle-wrapper.properties',
    'ios/Runner/AppDelegate.swift',
    'ios/Runner/AppDelegate.m',
    'ios/Podfile',
    'ios/Runner.xcodeproj/project.pbxproj',
  ];
  try {
    if (!File('pubspec.yaml').existsSync()) {
      throw const FormatException(
        'Executa este comando na pasta G:\\Projetos\\o_meu_pendura.',
      );
    }
    final antes = {
      for (final c in caminhos)
        if (File(c).existsSync()) c: File(c).readAsStringSync(),
    };
    if (!antes.containsKey(caminhos.first) ||
        !antes.keys.any((c) => c.startsWith('android/app/build.gradle'))) {
      throw const FormatException(
        'Faltam os ficheiros Android do projeto. Consulta o LEIA-ME.',
      );
    }
    // Calcula e valida todas as alterações antes de escrever qualquer ficheiro.
    final depois = prepararNotificacoes(antes);
    final recursos = {
      'android/app/src/main/res/drawable/ic_pendura_notificacao.xml':
          'tool/recursos_notificacoes/ic_pendura_notificacao.xml',
      'android/app/src/main/res/raw/pendura_notificacoes_keep.xml':
          'tool/recursos_notificacoes/pendura_notificacoes_keep.xml',
    };
    for (final item in recursos.entries) {
      final origem = File(item.value);
      if (!origem.existsSync()) {
        throw FormatException(
          'Falta ${item.value}. Extrai primeiro o ZIP completo.',
        );
      }
      depois[item.key] = origem.readAsStringSync();
      if (File(item.key).existsSync()) {
        antes[item.key] = File(item.key).readAsStringSync();
      }
    }
    final escritos = <String>[];
    try {
      for (final item in depois.entries) {
        if (antes[item.key] == item.value) {
          continue;
        }
        final ficheiro = File(item.key)..parent.createSync(recursive: true);
        if (antes.containsKey(item.key) &&
            !File('${item.key}.antes_notificacoes').existsSync()) {
          File('${item.key}.antes_notificacoes')
              .writeAsStringSync(antes[item.key]!, flush: true);
        }
        escritos.add(item.key);
        ficheiro.writeAsStringSync(item.value, flush: true);
      }
    } catch (_) {
      for (final c in escritos.reversed) {
        if (antes.containsKey(c)) {
          File(c).writeAsStringSync(antes[c]!, flush: true);
        } else if (File(c).existsSync()) {
          File(c).deleteSync();
        }
      }
      rethrow;
    }
    stdout.writeln(
      'Notificações configuradas. ${escritos.length} ficheiros atualizados. '
      'As cópias dos ficheiros anteriores terminam em .antes_notificacoes.',
    );
    stdout.writeln('Executa flutter pub get, flutter analyze e flutter test.');
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível escrever a configuração: ${erro.message}');
    exitCode = 1;
  }
}
