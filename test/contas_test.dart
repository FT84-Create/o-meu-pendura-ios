import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/contas.dart';
import 'package:o_meu_pendura/contas_firebase.dart';

import 'apoio_contas.dart';

void main() {
  late FonteContasTeste fonte;
  late GestorContas contas;

  setUp(() async {
    fonte = FonteContasTeste();
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
  });
  tearDown(() async {
    contas.dispose();
    await fonte.fechar();
  });

  test('Entrar, confirmar email e sair atualizam a identidade', () async {
    expect(contas.convidado, isTrue);
    expect(
      await contas.entrar('teste@example.com', 'UmaPalavraPasse123'),
      isTrue,
    );
    expect(contas.perfil?.id, 'conta-a');
    expect(contas.perfil?.emailConfirmado, isFalse);
    expect(await contas.atualizar(), isTrue);
    expect(contas.perfil?.emailConfirmado, isTrue);
    expect(await contas.sair(), isTrue);
    expect(contas.convidado, isTrue);
  });

  test('Criar conta envia confirmação e normaliza nome e email', () async {
    expect(
      await contas.criar(
        ' Fernando ',
        ' teste@example.com ',
        'UmaPalavraPasse123',
      ),
      isTrue,
    );
    expect(contas.perfil?.nome, 'Fernando');
    expect(contas.perfil?.email, 'teste@example.com');
    expect(fonte.confirmacoes, 1);
  });

  test(
    'Falhar o email de confirmação não transforma a conta criada em falha',
    () async {
      fonte.falharConfirmacao = true;
      expect(
        await contas.criar(
          'Fernando',
          'teste@example.com',
          'UmaPalavraPasse123',
        ),
        isTrue,
      );
      expect(contas.perfil, isNotNull);
      expect(contas.erro, isNull);
      expect(contas.mensagem, contains('reenviar'));
    },
  );

  test(
    'Não duplica pedidos de autenticação enquanto um está pendente',
    () async {
      fonte.pendente = Completer<void>();
      final primeiro = contas.entrar('teste@example.com', 'UmaPalavraPasse123');
      expect(contas.ocupado, isTrue);
      expect(
        await contas.entrar('teste@example.com', 'UmaPalavraPasse123'),
        isFalse,
      );
      expect(fonte.entradas, 1);
      fonte.pendente!.complete();
      expect(await primeiro, isTrue);
    },
  );

  test(
    'Recuperação mantém uma resposta que não revela se o email existe',
    () async {
      expect(await contas.recuperar('teste@example.com'), isTrue);
      expect(fonte.recuperacoes, 1);
      expect(contas.mensagem, startsWith('Se existir uma conta'));
      expect(contas.convidado, isTrue);
    },
  );

  test('Uma falha de login mantém o estado de convidado', () async {
    fonte.falha = const FalhaConta(
      'O email ou a palavra-passe não estão corretos.',
    );
    expect(await contas.entrar('teste@example.com', 'errada'), isFalse);
    expect(contas.convidado, isTrue);
    expect(contas.ocupado, isFalse);
    expect(contas.erro, contains('não estão corretos'));
  });

  test('Fonte indisponível mantém acesso como convidado', () async {
    final indisponivel = GestorContas();
    await indisponivel.preparar();
    expect(indisponivel.disponivel, isFalse);
    expect(indisponivel.convidado, isTrue);
    expect(
      await indisponivel.entrar('teste@example.com', 'UmaPalavraPasse123'),
      isFalse,
    );
    expect(indisponivel.erro, contains('convidado'));
    indisponivel.dispose();
  });

  test(
    'Não distingue utilizador inexistente de palavra-passe errada no login',
    () {
      expect(
        mensagemErroConta('user-not-found'),
        mensagemErroConta('wrong-password'),
      );
      expect(
        mensagemErroConta('invalid-credential'),
        mensagemErroConta('wrong-password'),
      );
    },
  );

  test('Valida email e nome sem exigir uma conta para a garagem', () {
    expect(validarEmailConta(''), isNotNull);
    expect(validarEmailConta('sem-arroba'), isNotNull);
    expect(validarEmailConta('user@exemplo.pt'), isNull);
    expect(validarNomeConta('  '), isNotNull);
    expect(validarNomeConta('Fernando Trindade'), isNull);
  });
}
