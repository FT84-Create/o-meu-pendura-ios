import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:o_meu_pendura/contas_firebase.dart';

import '../tool/preparar_contas.dart' as preparacao;
import 'apoio_contas.dart';

void main() {
  test('A preparação Web distingue opções Web de um ficheiro só com Android', () {
    const android =
        'class DefaultFirebaseOptions { '
        'static const FirebaseOptions android = FirebaseOptions(apiKey: "exemplo"); }';
    const web =
        'class DefaultFirebaseOptions { '
        'static const FirebaseOptions web = FirebaseOptions(apiKey: "exemplo"); }';
    expect(preparacao.temOpcoesWeb(android), isFalse);
    expect(preparacao.temOpcoesWeb(web), isTrue);
  });

  test(
    'Uma plataforma não configurada mantém convidado e identifica o problema',
    () async {
      final contas = await iniciarContas(
        obterFonte: () async => throw UnsupportedError('Web ausente'),
      );
      addTearDown(contas.dispose);
      expect(contas.disponivel, isFalse);
      expect(contas.convidado, isTrue);
      expect(contas.diagnosticoLigacao, 'firebase/plataforma-nao-configurada');
      expect(contas.falhaLigacao, contains('plataforma'));
    },
  );

  test('Conserva o código Firebase e nunca publica a mensagem bruta ou credenciais', () async {
    const privado = 'senha-exemplo segredo=123 pessoa@example.com';
    final contas = await iniciarContas(
      obterFonte: () async => throw FirebaseException(
        plugin: 'firebase_core',
        code: 'duplicate-app',
        message: privado,
      ),
    );
    addTearDown(contas.dispose);
    expect(contas.diagnosticoLigacao, 'firebase/firebase_core/duplicate-app');
    expect(contas.falhaLigacao, isNot(contains(privado)));
    expect(contas.falhaLigacao, isNot(contains('pessoa@example.com')));
    expect(contas.perfil, isNull);
  });

  test(
    'Campos de código inesperados não são copiados como URLs ou dados pessoais',
    () {
      final falha = diagnosticarArranqueContas(
        FirebaseException(
          plugin: 'https://exemplo.invalid/?key=segredo',
          code: 'pessoa@example.com',
          message: 'Não mostrar esta mensagem',
        ),
      );
      expect(falha.codigo, 'firebase/codigo-indisponivel/codigo-indisponivel');
      expect(falha.mensagem, isNot(contains('segredo')));
    },
  );

  test('Opções ausentes são identificadas antes de iniciar o SDK', () {
    expect(
      () => validarOpcoesContas(null),
      throwsA(
        isA<FalhaArranqueContas>().having(
          (f) => f.codigo,
          'código',
          'firebase/configuracao-ausente',
        ),
      ),
    );
  });

  test(
    'Tempo limite e falha inesperada têm diagnóstico sem a mensagem original',
    () {
      expect(
        diagnosticarArranqueContas(TimeoutException('Não expor')).codigo,
        'firebase/tempo-limite',
      );
      final falha = diagnosticarArranqueContas(StateError('Não expor'));
      expect(falha.codigo, startsWith('firebase/arranque/'));
      expect(falha.mensagem, isNot(contains('Não expor')));
    },
  );

  test('Uma fonte pronta conserva o funcionamento das contas sem mostrar diagnóstico', () async {
    final fonte = FonteContasTeste();
    final contas = await iniciarContas(obterFonte: () async => fonte);
    addTearDown(() async {
      contas.dispose();
      await fonte.fechar();
    });
    expect(contas.disponivel, isTrue);
    expect(contas.diagnosticoLigacao, isNull);
    expect(contas.falhaLigacao, isNull);
    expect(
      await contas.criar('Teste', 'teste@example.com', 'PalavraPasse123'),
      isTrue,
    );
    expect(contas.perfil?.email, 'teste@example.com');
    expect(fonte.criacoes, 1);
  });
}
