import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/contas.dart';

import 'apoio_contas.dart';

void main() {
  late FonteContasTeste fonte;
  late GestorContas contas;

  setUp(() async {
    fonte = FonteContasTeste(
      inicial: const PerfilUtilizador(
        id: 'conta-a',
        email: 'teste@example.com',
      ),
    );
    contas = GestorContas(fonte: fonte);
    await contas.preparar();
  });

  tearDown(() async {
    contas.dispose();
    await fonte.fechar();
  });

  Future<void> semAcao(String _) async {}

  test('Elimina no servidor antes de limpar e conserva a sessão ocupada até terminar', () async {
    final fimLimpeza = Completer<void>();
    final etapas = <String>[];
    final tarefa = contas.eliminar(
      utilizadorId: 'conta-a',
      palavraPasse: 'PalavraPasse123',
      prepararDados: (id) async {
        etapas.add('preparar-$id');
      },
      limparDados: (id) async {
        expect(fonte.perfil, isNull);
        etapas.add('limpar-$id');
        await fimLimpeza.future;
      },
    );
    await Future<void>.delayed(Duration.zero);
    expect(fonte.eliminacoes, 1);
    expect(contas.ocupado, isTrue);
    expect(contas.perfil?.id, 'conta-a');
    fimLimpeza.complete();
    expect(await tarefa, isTrue);
    expect(etapas, ['preparar-conta-a', 'limpar-conta-a']);
    expect(contas.convidado, isTrue);
    expect(contas.mensagem, startsWith('Conta eliminada.'));
  });

  test(
    'Uma falha local antes da eliminação mantém a conta e não apaga ficheiros',
    () async {
      var limpou = false;
      expect(
        await contas.eliminar(
          utilizadorId: 'conta-a',
          palavraPasse: 'PalavraPasse123',
          prepararDados: (_) async => throw StateError('Garagem ilegível'),
          limparDados: (_) async {
            limpou = true;
          },
        ),
        isFalse,
      );
      expect(fonte.eliminacoes, 0);
      expect(limpou, isFalse);
      expect(contas.perfil?.id, 'conta-a');
      expect(contas.erro, contains('A conta foi mantida'));
    },
  );

  test(
    'Palavra-passe recusada mantém a conta e não inicia a limpeza',
    () async {
      fonte.falha = const FalhaConta(
        'O email ou a palavra-passe não estão corretos.',
      );
      var limpou = false;
      expect(
        await contas.eliminar(
          utilizadorId: 'conta-a',
          palavraPasse: 'errada',
          prepararDados: semAcao,
          limparDados: (_) async {
            limpou = true;
          },
        ),
        isFalse,
      );
      expect(limpou, isFalse);
      expect(contas.perfil?.id, 'conta-a');
      expect(contas.ocupado, isFalse);
      expect(contas.erro, contains('não estão corretos'));
    },
  );

  test('Falha de limpeza após confirmação mantém a conta eliminada e indica pendência', () async {
    expect(
      await contas.eliminar(
        utilizadorId: 'conta-a',
        palavraPasse: 'PalavraPasse123',
        prepararDados: semAcao,
        limparDados: (_) async => throw StateError('Falha de ficheiro'),
      ),
      isTrue,
    );
    expect(contas.convidado, isTrue);
    expect(fonte.eliminacoes, 1);
    expect(contas.erro, isNull);
    expect(contas.mensagem, contains('ficou pendente'));
  });

  test(
    'Não duplica eliminações nem permite outro login enquanto elimina',
    () async {
      fonte.pendente = Completer<void>();
      final primeira = contas.eliminar(
        utilizadorId: 'conta-a',
        palavraPasse: 'PalavraPasse123',
        prepararDados: semAcao,
        limparDados: semAcao,
      );
      await Future<void>.delayed(Duration.zero);
      expect(
        await contas.eliminar(
          utilizadorId: 'conta-a',
          palavraPasse: 'PalavraPasse123',
          prepararDados: semAcao,
          limparDados: semAcao,
        ),
        isFalse,
      );
      expect(await contas.entrar('outro@example.com', 'outra'), isFalse);
      expect(fonte.eliminacoes, 1);
      expect(fonte.entradas, 0);
      fonte.pendente!.complete();
      expect(await primeira, isTrue);
    },
  );

  test(
    'Uma sessão alterada durante a preparação nunca elimina a conta nova',
    () async {
      final preparar = Completer<void>();
      final tarefa = contas.eliminar(
        utilizadorId: 'conta-a',
        palavraPasse: 'PalavraPasse123',
        prepararDados: (_) => preparar.future,
        limparDados: semAcao,
      );
      fonte.mudarPerfil(
        const PerfilUtilizador(id: 'conta-b', email: 'outro@example.com'),
      );
      preparar.complete();
      expect(await tarefa, isFalse);
      expect(fonte.eliminacoes, 0);
      expect(contas.perfil?.id, 'conta-b');
    },
  );

  test(
    'Convidado e palavra-passe vazia não chegam ao pedido de eliminação',
    () async {
      expect(
        await contas.eliminar(
          utilizadorId: 'conta-a',
          palavraPasse: '',
          prepararDados: semAcao,
          limparDados: semAcao,
        ),
        isFalse,
      );
      await contas.sair();
      expect(
        await contas.eliminar(
          utilizadorId: 'conta-a',
          palavraPasse: 'PalavraPasse123',
          prepararDados: semAcao,
          limparDados: semAcao,
        ),
        isFalse,
      );
      expect(fonte.eliminacoes, 0);
    },
  );
}
