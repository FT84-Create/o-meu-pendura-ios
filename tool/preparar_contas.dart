import 'dart:io';

bool temOpcoesWeb(String conteudo) =>
    RegExp(r'\bFirebaseOptions\s+web\s*=\s*(?:const\s+)?FirebaseOptions\s*\(')
        .hasMatch(conteudo);

void main(List<String> argumentos) {
  final projeto = File('pubspec.yaml');
  final opcoes = File('lib/firebase_options.dart');
  if (!projeto.existsSync()) {
    stderr.writeln(
      'Executa este comando na pasta do projeto, ao lado de pubspec.yaml.',
    );
    exitCode = 1;
    return;
  }
  if (!opcoes.existsSync() ||
      !opcoes.readAsStringSync().contains('class DefaultFirebaseOptions')) {
    stderr.writeln(
      'Configura primeiro o Firebase com as opções reais do teu projeto:',
    );
    stderr.writeln(
      'dart pub global run flutterfire_cli:flutterfire configure '
      '--project=o-meu-pendura --platforms=web',
    );
    stderr.writeln('O comando não alterou ficheiros.');
    exitCode = 1;
    return;
  }
  if (argumentos.contains('--web')) {
    if (!temOpcoesWeb(opcoes.readAsStringSync())) {
      stderr.writeln(
        'As opções Firebase deste ficheiro não incluem a plataforma Web.',
      );
      stderr.writeln(
        'Atualiza as opções do mesmo projeto, mantendo Web e Android:',
      );
      stderr.writeln(
        'dart pub global run flutterfire_cli:flutterfire configure '
        '--project=o-meu-pendura --platforms=web,android',
      );
      stderr.writeln('Depois repete: dart run tool/preparar_contas.dart --web');
      exitCode = 1;
      return;
    }
    stdout.writeln('Opções Firebase para Web encontradas.');
  }
  const conteudo = '''// Gerado por tool/preparar_contas.dart; usa a configuração real do FlutterFire.
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

FirebaseOptions? opcoesFirebaseContas() => DefaultFirebaseOptions.currentPlatform;
''';
  final destino = File('lib/configuracao_contas.dart');
  if (destino.existsSync()) {
    if (destino.readAsStringSync() == conteudo) {
      stdout.writeln('A ligação às contas já está preparada.');
      return;
    }
    destino.copySync('${destino.path}.antes_contas');
  }
  destino.writeAsStringSync(conteudo);
  stdout.writeln('Contas ligadas às opções Firebase do teu projeto.');
  stdout.writeln('Ativa Email/Password em Authentication > Sign-in method.');
  stdout.writeln(
    'Depois executa flutter analyze, flutter test e flutter build web.',
  );
}
