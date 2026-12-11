import 'dart:io';

import 'desenvolvimento_privado.dart';

Future<void> main() async {
  try {
    final projeto = Directory.current;
    await prepararExclusoesPrivadas(projeto);
    final copia = await guardarDesenvolvimentoPrivado(projeto);
    stdout.writeln('Cópia privada do desenvolvimento: ${copia.path}');
    stdout.writeln(
      'Guarda uma segunda cópia segura desta pasta e da assinatura original. Não a envies aos testadores.',
    );
  } catch (_) {
    stderr.writeln(
      'Não foi possível criar a cópia privada. Verifica o acesso à pasta pessoal e o espaço disponível.',
    );
    exitCode = 1;
  }
}
