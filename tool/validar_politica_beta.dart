import 'dart:async';
import 'dart:io';

import 'package:o_meu_pendura/acesso_beta.dart';

void _verificar(bool condicao, String detalhe) {
  if (!condicao) throw StateError(detalhe);
}

Future<void> _recusa(Future<void> Function() executar) async {
  try {
    await executar();
  } on FalhaAcessoBeta {
    return;
  }
  throw StateError('A operação deveria ter sido recusada.');
}

final _fim = DateTime.utc(2027, 2, 1);
RespostaAcessoBeta _resposta({DateTime? servidor, bool permitido = true}) =>
    RespostaAcessoBeta(
      permitido: permitido,
      servidor: servidor ?? _fim.subtract(const Duration(hours: 1)),
      fimExclusivo: _fim,
    );

Map<String, Future<void> Function()> casosPoliticaBeta() => {
  'Sem conta não consulta o servidor nem permite gravar': () async {
    var pedidos = 0;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async {
        pedidos++;
        return _resposta();
      },
    );
    try {
      await g.verificar();
      await _recusa(() => g.exigirEdicao(null));
      _verificar(!g.podeEditar && pedidos == 0, 'Convidado autorizado.');
    } finally {
      g.dispose();
    }
  },
  'Uma sessão começa sem autorização e aguarda o servidor': () async {
    final pendente = Completer<RespostaAcessoBeta>();
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) => pendente.future,
    );
    try {
      g.definirUtilizador('a');
      _verificar(
        !g.podeEditar && g.verificando,
        'Concessão antes da resposta.',
      );
      pendente.complete(_resposta());
      await g.verificar();
      _verificar(g.podeEditar, 'Concessão válida recusada.');
    } finally {
      g.dispose();
    }
  },
  '31 de janeiro está incluído; 1 de fevereiro já não está': () async {
    var tempo = Duration.zero;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      decorrido: () => tempo,
      consultar: (_) async =>
          _resposta(servidor: _fim.subtract(const Duration(microseconds: 1))),
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      _verificar(g.podeEditar, 'Último instante excluído.');
      tempo = const Duration(microseconds: 1);
      _verificar(!g.podeEditar, 'Limite exclusivo ultrapassado.');
    } finally {
      g.dispose();
    }
  },
  'Uma resposta recebida após o prazo não prolonga a BETA': () async {
    var tempo = Duration.zero;
    final pendente = Completer<RespostaAcessoBeta>();
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      decorrido: () => tempo,
      consultar: (_) => pendente.future,
    );
    try {
      g.definirUtilizador('a');
      tempo = const Duration(seconds: 3);
      pendente.complete(
        _resposta(servidor: _fim.subtract(const Duration(seconds: 2))),
      );
      await g.verificar();
      _verificar(!g.podeEditar, 'Tempo de rede prolongou o acesso.');
    } finally {
      g.dispose();
    }
  },
  'Servidor suspenso retira a edição sem apagar dados': () async {
    var ativa = true;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async => _resposta(permitido: ativa),
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      ativa = false;
      await _recusa(() => g.exigirEdicao('a'));
      _verificar(!g.podeEditar, 'Suspensão ignorada.');
    } finally {
      g.dispose();
    }
  },
  'Falha de rede revoga a autorização anterior e pode recuperar': () async {
    var online = true;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async {
        if (!online) throw StateError('offline');
        return _resposta();
      },
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      online = false;
      await _recusa(() => g.exigirEdicao('a'));
      _verificar(!g.podeEditar, 'Autorização offline conservada.');
      online = true;
      await g.exigirEdicao('a');
      _verificar(g.podeEditar, 'Não recuperou após nova confirmação.');
    } finally {
      g.dispose();
    }
  },
  'Sair invalida imediatamente uma resposta antiga': () async {
    final p = Completer<RespostaAcessoBeta>();
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) => p.future,
    );
    try {
      g.definirUtilizador('a');
      final antigo = g.verificar();
      g.definirUtilizador(null);
      p.complete(_resposta());
      await antigo;
      _verificar(
        !g.podeEditar && !g.verificando,
        'Resposta antiga recuperou sessão.',
      );
    } finally {
      g.dispose();
    }
  },
  'Trocar de UID nunca reutiliza o acesso da conta anterior': () async {
    final a = Completer<RespostaAcessoBeta>();
    final b = Completer<RespostaAcessoBeta>();
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (uid) => uid == 'a' ? a.future : b.future,
    );
    try {
      g.definirUtilizador('a');
      final antigo = g.verificar();
      g.definirUtilizador('b');
      final novo = g.verificar();
      a.complete(_resposta());
      await antigo;
      _verificar(!g.podeEditar, 'Acesso de A transferido para B.');
      b.complete(_resposta(permitido: false));
      await novo;
      await _recusa(() => g.exigirEdicao('a'));
      _verificar(!g.podeEditar, 'B autorizado indevidamente.');
    } finally {
      g.dispose();
    }
  },
  'Uma edição iniciada antes de sair não grava após reentrar': () async {
    final p = Completer<RespostaAcessoBeta>();
    var pedidos = 0;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) {
        pedidos++;
        return pedidos == 1 ? Future.value(_resposta()) : p.future;
      },
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      final gravacao = g.exigirEdicao('a');
      final verificacao = _recusa(() => gravacao);
      g.definirUtilizador(null);
      g.definirUtilizador('a');
      p.complete(_resposta());
      await verificacao;
    } finally {
      g.dispose();
    }
  },
  'Pedidos simultâneos partilham uma consulta pendente': () async {
    var pedidos = 0;
    final p = Completer<RespostaAcessoBeta>();
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) {
        pedidos++;
        return p.future;
      },
    );
    try {
      g.definirUtilizador('a');
      final primeiro = g.verificar(), segundo = g.verificar();
      p.complete(_resposta());
      await Future.wait([primeiro, segundo]);
      _verificar(pedidos == 1, 'Consultas concorrentes duplicadas.');
    } finally {
      g.dispose();
    }
  },
  'Cada gravação concluída exige nova confirmação': () async {
    var pedidos = 0;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async {
        pedidos++;
        return _resposta();
      },
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      await g.exigirEdicao('a');
      await g.exigirEdicao('a');
      _verificar(pedidos == 3, 'Gravação utilizou autorização antiga.');
    } finally {
      g.dispose();
    }
  },
  'Um novo arranque exige confirmação de novo': () async {
    final a = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async => _resposta(),
    );
    a.definirUtilizador('a');
    await a.verificar();
    _verificar(a.podeEditar, 'Preparação falhou.');
    a.dispose();
    final p = Completer<RespostaAcessoBeta>();
    final b = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) => p.future,
    );
    try {
      b.definirUtilizador('a');
      _verificar(!b.podeEditar, 'Persistência de concessão entre arranques.');
      p.complete(_resposta(permitido: false));
      await b.verificar();
    } finally {
      b.dispose();
    }
  },
  'Permite prolongar a data remotamente': () async {
    var fim = _fim;
    final g = GestorAcessoBeta(
      verificarPeriodicamente: false,
      consultar: (_) async => RespostaAcessoBeta(
        permitido: true,
        servidor: _fim,
        fimExclusivo: fim,
      ),
    );
    try {
      g.definirUtilizador('a');
      await g.verificar();
      _verificar(!g.podeEditar, 'Prazo inicial não foi aplicado.');
      fim = _fim.add(const Duration(days: 7));
      await g.exigirEdicao('a');
      _verificar(g.podeEditar && g.fimExclusivo == fim, 'Nova data ignorada.');
    } finally {
      g.dispose();
    }
  },
  'Aceita documento ausente apenas com caminho e readTime exatos': () async {
    const nome = 'projects/demo/databases/(default)/documents/beta_acesso/a';
    final r = lerDocumentoBeta([
      {'missing': nome, 'readTime': '2027-01-31T23:59:59Z'},
    ], nome);
    _verificar(r['missing'] == nome, 'Leitura autorizada ausente recusada.');
    var recusas = 0;
    for (final valor in <Object?>[
      [],
      {},
      [
        {'missing': nome},
      ],
      [
        {'missing': 'outro', 'readTime': '2027-01-01T00:00:00Z'},
      ],
      [
        {'missing': nome, 'readTime': '2027-01-01'},
      ],
      [
        {
          'missing': nome,
          'found': {'name': nome},
          'readTime': '2027-01-01T00:00:00Z',
        },
      ],
      [
        {'missing': nome, 'readTime': '2027-01-01T00:00:00Z'},
        {'missing': nome},
      ],
    ]) {
      try {
        lerDocumentoBeta(valor, nome);
      } on FormatException {
        recusas++;
      }
    }
    _verificar(recusas == 7, 'Resposta incompleta ou ambígua autorizada.');
  },
};

Future<void> main() async {
  final casos = casosPoliticaBeta();
  for (final caso in casos.entries) {
    try {
      await caso.value();
    } catch (e) {
      throw StateError('${caso.key}: $e');
    }
  }
  stdout.writeln('${casos.length} verificações de acesso BETA passaram.');
}
