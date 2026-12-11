import 'idiomas_app.dart';

import 'dart:async';

const avisoPrazoBeta =
    'BETA pública: 1 veículo e conta obrigatória. Prevista até 31 de janeiro '
    'de 2027. O acesso é confirmado online. Após o fecho, podes consultar e '
    'exportar os dados e eliminar a conta.';
const avisoContagemBeta =
    'A contagem de ativações Android é opcional e está desligada por defeito. '
    'Se aceitares, enviamos um ID aleatório da instalação, a versão, a plataforma '
    'e a data, ligados ao identificador técnico da conta. Podes retirar a opção '
    'em Privacidade e preferências. Não recolhemos identificadores do hardware.';
const mensagemConsultaBeta =
    'Os teus dados continuam neste aparelho. Podes consultá-los, exportar '
    'uma cópia de segurança e gerir ou eliminar a conta.';

class FalhaAcessoBeta implements Exception {
  const FalhaAcessoBeta(this.mensagem);
  final String mensagem;
  @override
  String toString() => mensagem;
}

class RespostaAcessoBeta {
  const RespostaAcessoBeta({
    required this.permitido,
    required this.servidor,
    required this.fimExclusivo,
    this.mensagem = '',
  });
  final bool permitido;
  final DateTime servidor;
  final DateTime fimExclusivo;
  final String mensagem;
}

typedef ConsultarAcessoBeta = Future<RespostaAcessoBeta> Function(String uid);

/// A data do telefone nunca concede acesso. Não conserva autorizações entre
/// arranques; durante a sessão usa apenas o tempo decorrido de um Stopwatch.
class GestorAcessoBeta {
  GestorAcessoBeta({
    required this.consultar,
    Duration Function()? decorrido,
    bool verificarPeriodicamente = true,
  }) {
    final cronometro = Stopwatch()..start();
    _decorrido = decorrido ?? (() => cronometro.elapsed);
    if (verificarPeriodicamente) {
      _temporizador = Timer.periodic(const Duration(seconds: 1), (_) {
        final permitido = podeEditar;
        if (_ultimoPermitido != permitido) _avisar();
        _segundos++;
        if (_emPrimeiroPlano && _segundos >= 60) {
          _segundos = 0;
          unawaited(verificar());
        }
      });
    }
  }

  final ConsultarAcessoBeta consultar;
  late final Duration Function() _decorrido;
  final _alteracoes = StreamController<void>.broadcast(sync: true);
  Stream<void> get alteracoes => _alteracoes.stream;
  String? _uid;
  String? get utilizadorId => _uid;
  int _geracao = 0;
  int _segundos = 0;
  bool _emPrimeiroPlano = true;
  bool _eliminado = false;
  bool _ultimoPermitido = false;
  bool verificando = false;
  String mensagem = t("Entra ou cria uma conta para participar na BETA.");
  Duration? _validoAte;
  DateTime? fimExclusivo;
  Future<void>? _pedido;

  bool get podeEditar =>
      !_eliminado &&
      _uid != null &&
      _validoAte != null &&
      _decorrido() < _validoAte!;

  void _avisar() {
    if (_eliminado) return;
    _ultimoPermitido = podeEditar;
    _alteracoes.add(null);
  }

  void definirUtilizador(String? uid) {
    if (_uid == uid || _eliminado) return;
    _uid = uid;
    _geracao++;
    _pedido = null;
    _validoAte = null;
    fimExclusivo = null;
    verificando = false;
    mensagem = uid == null
        ? t("Entra ou cria uma conta para participar na BETA.")
        : t("A confirmar o acesso à BETA…");
    _avisar();
    if (uid != null) unawaited(verificar());
  }

  void definirPrimeiroPlano(bool ativo) {
    _emPrimeiroPlano = ativo;
    if (ativo) unawaited(verificar());
  }

  Future<void> verificar() {
    if (_eliminado || _uid == null) return Future.value();
    if (_pedido case final atual?) return atual;
    final pedido = _consultar(_uid!, _geracao);
    _pedido = pedido;
    unawaited(
      pedido.whenComplete(() {
        if (identical(_pedido, pedido)) _pedido = null;
      }),
    );
    return pedido;
  }

  Future<void> _consultar(String uid, int geracao) async {
    final inicio = _decorrido();
    verificando = true;
    _avisar();
    try {
      final resposta = await consultar(uid);
      if (_eliminado || geracao != _geracao || uid != _uid) return;
      fimExclusivo = resposta.fimExclusivo;
      final restante = resposta.fimExclusivo.difference(resposta.servidor);
      _validoAte = resposta.permitido && restante > Duration.zero
          ? inicio + restante
          : null;
      mensagem = podeEditar
          ? t("Acesso à BETA confirmado.")
          : resposta.mensagem.isNotEmpty
          ? resposta.mensagem
          : t("O período desta BETA terminou.");
    } on FalhaAcessoBeta catch (erro) {
      if (geracao != _geracao || _eliminado) return;
      _validoAte = null;
      mensagem = erro.mensagem;
    } catch (_) {
      if (geracao != _geracao || _eliminado) return;
      _validoAte = null;
      mensagem = t(
        "Não foi possível confirmar o acesso online. Verifica a ligação e tenta novamente.",
      );
    } finally {
      if (geracao == _geracao && !_eliminado) {
        verificando = false;
        _avisar();
      }
    }
  }

  /// Uma gravação exige nova confirmação online, incluindo após retomar a app.
  Future<void> exigirEdicao(String? uidEsperado) async {
    final geracao = _geracao;
    if (uidEsperado == null || uidEsperado != _uid || _eliminado) {
      throw FalhaAcessoBeta(t("Entra novamente na conta para continuar."));
    }
    await verificar();
    if (geracao != _geracao || uidEsperado != _uid || !podeEditar) {
      throw FalhaAcessoBeta(
        t(
          "{p0} Os teus dados continuam neste aparelho. Podes consultá-los, exportar uma cópia de segurança e gerir ou eliminar a conta.",
          [mensagem],
        ),
      );
    }
  }

  void dispose() {
    _eliminado = true;
    _geracao++;
    _temporizador?.cancel();
    unawaited(_alteracoes.close());
  }

  Timer? _temporizador;
}

/// O REST devolve readTime mesmo quando o documento autorizado não existe.
/// Aceita exatamente um resultado, com o nome pedido e data UTC do servidor.
Map<String, dynamic> lerDocumentoBeta(Object? dados, String nome) {
  final lista = dados is List ? dados : [dados];
  if (lista.length != 1 || lista.single is! Map<String, dynamic>) {
    throw FormatException(t("Resposta incompleta."));
  }
  final entrada = lista.single as Map<String, dynamic>;
  final found = entrada['found'];
  if (!(found is Map<String, dynamic> &&
          found['name'] == nome &&
          !entrada.containsKey('missing')) &&
      !(entrada['missing'] == nome && !entrada.containsKey('found'))) {
    throw FormatException(t("Documento inesperado."));
  }
  lerInstanteBeta(entrada['readTime']);
  return entrada;
}

DateTime lerInstanteBeta(Object? valor) {
  final data = valor is String ? DateTime.tryParse(valor) : null;
  if (data == null || !data.isUtc) {
    throw FormatException(t("Data do servidor inválida."));
  }
  return data;
}
