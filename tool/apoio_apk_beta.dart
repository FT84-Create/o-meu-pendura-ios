// © 2026 Fernando M. Trindade · TriniSat Solutions.
const versaoPublica = '1.0.0-beta.1';

enum FormatoDistribuicaoBeta { apk, aab }

FormatoDistribuicaoBeta lerFormatoDistribuicaoBeta(List<String> argumentos) {
  if (argumentos.isEmpty) return FormatoDistribuicaoBeta.apk;
  if (argumentos.length == 1 && argumentos.single == '--aab') {
    return FormatoDistribuicaoBeta.aab;
  }
  throw const FormatException(
    'Usa dart run tool/criar_apk_beta.dart ou dart run tool/criar_aab_beta.dart.',
  );
}

int proximaCompilacao(String pubspec, int ultima) {
  final declarado = RegExp(
    r'^version:\s*["\x27]?[0-9.]+(?:-[0-9A-Za-z.-]+)?\+([0-9]+)',
    multiLine: true,
  ).firstMatch(pubspec);
  final atual = int.tryParse(declarado?.group(1) ?? '') ?? 0;
  final maior = atual > ultima ? atual : ultima;
  return maior < 1 ? 2 : maior + 1;
}

/// Preserva atividades, serviços, permissões e applicationId já configurados.
String prepararManifestoBeta(String original) {
  final comentarios = RegExp(r'<!--[\s\S]*?-->').allMatches(original).toList();
  bool visivel(RegExpMatch m) =>
      !comentarios.any((c) => c.start <= m.start && m.start < c.end);
  final aplicacoes = RegExp(r'<application\b[^>]*>')
      .allMatches(original)
      .where(visivel)
      .toList();
  final finais = RegExp(r'</manifest\s*>')
      .allMatches(original)
      .where(visivel)
      .toList();
  if (aplicacoes.length != 1 || finais.length != 1) {
    throw const FormatException(
      'Não reconheci o manifesto Android. O ficheiro foi mantido.',
    );
  }
  final aplicacao = aplicacoes.single;
  var cabecalho = aplicacao.group(0)!;
  final rotulo = RegExp(r'''android:label\s*=\s*["'][^"']*["']''');
  if (rotulo.allMatches(cabecalho).length > 1) {
    throw const FormatException(
      'O manifesto contém mais de um nome de aplicação.',
    );
  }
  cabecalho = rotulo.hasMatch(cabecalho)
      ? cabecalho.replaceFirst(rotulo, 'android:label="O Meu Pendura BETA"')
      : cabecalho.replaceFirst(
          '<application',
          '<application android:label="O Meu Pendura BETA"',
        );
  final permissoes = RegExp(r'<uses-permission\b[^>]*>')
      .allMatches(original)
      .where(visivel);
  final temInternet = permissoes.any(
    (m) =>
        RegExp(r'''android:name\s*=\s*["']android\.permission\.INTERNET["']''')
            .hasMatch(m.group(0)!),
  );
  var resultado = original;
  if (!temInternet) {
    final quebra = original.contains('\r\n') ? '\r\n' : '\n';
    resultado = resultado.replaceRange(
      finais.single.start,
      finais.single.start,
      '    <uses-permission android:name="android.permission.INTERNET"/>$quebra',
    );
  }
  return resultado.replaceRange(aplicacao.start, aplicacao.end, cabecalho);
}

/// Lê o formato habitual de local.properties/key.properties sem imprimir valores.
Map<String, String> lerPropriedadesJava(String texto) {
  String descodificar(String valor) {
    final saida = StringBuffer();
    for (var i = 0; i < valor.length; i++) {
      final c = valor[i];
      if (c != r'\') {
        saida.write(c);
        continue;
      }
      i++;
      if (i >= valor.length) {
        throw const FormatException('Propriedade Java incompleta.');
      }
      final proximo = valor[i];
      if (proximo == 'u') {
        if (i + 4 >= valor.length) {
          throw const FormatException('Escape Unicode incompleto.');
        }
        final codigo = int.tryParse(valor.substring(i + 1, i + 5), radix: 16);
        if (codigo == null) {
          throw const FormatException('Escape Unicode inválido.');
        }
        saida.writeCharCode(codigo);
        i += 4;
      } else {
        saida.write(switch (proximo) {
          'n' => '\n',
          'r' => '\r',
          't' => '\t',
          'f' => '\f',
          _ => proximo,
        });
      }
    }
    return saida.toString();
  }

  final resultado = <String, String>{};
  for (var linha in texto.split(RegExp(r'\r?\n'))) {
    linha = linha.trimLeft();
    if (linha.isEmpty || linha.startsWith('#') || linha.startsWith('!')) {
      continue;
    }
    var separador = -1;
    var escapado = false;
    for (var i = 0; i < linha.length; i++) {
      if (!escapado &&
          (linha[i] == '=' ||
              linha[i] == ':' ||
              linha[i] == ' ' ||
              linha[i] == '\t')) {
        separador = i;
        break;
      }
      if (!escapado && linha[i] == r'\') {
        escapado = true;
      } else {
        escapado = false;
      }
    }
    if (separador < 0) {
      throw const FormatException(
        'Propriedade Java sem separador. Usa o formato chave=valor.',
      );
    }
    final chave = descodificar(linha.substring(0, separador));
    var inicio = separador;
    while (inicio < linha.length &&
        (linha[inicio] == ' ' || linha[inicio] == '\t')) {
      inicio++;
    }
    if (inicio < linha.length &&
        (linha[inicio] == '=' || linha[inicio] == ':')) {
      inicio++;
    }
    while (inicio < linha.length &&
        (linha[inicio] == ' ' || linha[inicio] == '\t')) {
      inicio++;
    }
    resultado[chave] = descodificar(linha.substring(inicio));
  }
  return resultado;
}

String validarManifestoCompilado(String badging, int compilacao) {
  if (badging.contains('application-debuggable')) {
    throw const FormatException(
      'O APK permite depuração. Não foi colocado em dist.',
    );
  }
  final pacote = RegExp(
    r"""package:\s+name='([^']+)'\s+versionCode='([^']+)'\s+versionName='([^']+)'""",
  ).firstMatch(badging);
  if (pacote == null ||
      pacote.group(2) != '$compilacao' ||
      pacote.group(3) != versaoPublica) {
    throw const FormatException(
      'A versão do APK não corresponde à compilação pedida.',
    );
  }
  if (!badging.contains("name='android.permission.INTERNET'")) {
    throw const FormatException('O APK final não tem a permissão de Internet.');
  }
  return pacote.group(1)!;
}

void validarCertificadoApk(String verificacao, String esperado) {
  final assinantes = RegExp(
    r'Signer #\d+ certificate SHA-256 digest:\s*([a-fA-F0-9]{64})',
  ).allMatches(verificacao).map((m) => m.group(1)!.toLowerCase()).toList();
  if (assinantes.length != 1 ||
      assinantes.single != esperado.toLowerCase() ||
      RegExp(
        r'CN\s*=\s*Android\s*Debug',
        caseSensitive: false,
      ).hasMatch(verificacao)) {
    throw const FormatException(
      'O certificado do APK não corresponde à chave de distribuição.',
    );
  }
}
