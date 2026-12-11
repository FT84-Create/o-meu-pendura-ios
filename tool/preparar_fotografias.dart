import 'dart:io';

String incluirDescricaoFotografias(String plist) {
  if (RegExp(r'<key>\s*NSPhotoLibraryUsageDescription\s*</key>')
      .hasMatch(plist)) {
    return plist;
  }
  final fim = plist.lastIndexOf('</dict>');
  if (fim < 0 || !plist.contains('<plist')) {
    throw const FormatException(
      'Não reconheci o ficheiro Info.plist. '
      'O ficheiro não foi alterado.',
    );
  }
  final quebra = plist.contains('\r\n') ? '\r\n' : '\n';
  final entrada =
      '\t<key>NSPhotoLibraryUsageDescription</key>$quebra'
      '\t<string>Permite escolher uma fotografia para personalizar '
      'os teus veículos.</string>$quebra';
  return plist.substring(0, fim) + entrada + plist.substring(fim);
}

void main() {
  if (!File('pubspec.yaml').existsSync()) {
    stderr.writeln('Executa este comando na pasta o_meu_pendura.');
    exitCode = 1;
    return;
  }
  final ficheiro = File('ios/Runner/Info.plist');
  if (!ficheiro.existsSync()) {
    stdout.writeln(
      'A pasta iOS ainda não está disponível. '
      'Antes de testar no iPhone, segue LEIA-ME_FOTOGRAFIAS.md.',
    );
    return;
  }
  try {
    final antes = ficheiro.readAsStringSync();
    final depois = incluirDescricaoFotografias(antes);
    if (antes == depois) {
      stdout.writeln('O acesso às fotografias no iOS já está configurado.');
      return;
    }
    final copia = File('ios/Runner/Info.plist.antes_fotografias');
    if (!copia.existsSync()) copia.writeAsStringSync(antes, flush: true);
    ficheiro.writeAsStringSync(depois, flush: true);
    stdout.writeln(
      'Fotografias configuradas para iOS. '
      'Foi guardada uma cópia de Info.plist.',
    );
  } on FormatException catch (erro) {
    stderr.writeln(erro.message);
    exitCode = 1;
  } on FileSystemException catch (erro) {
    stderr.writeln('Não foi possível configurar iOS: ${erro.message}');
    exitCode = 1;
  }
}
