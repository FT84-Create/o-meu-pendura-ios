import 'idiomas_app.dart';

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'contas.dart';
import 'copia_seguranca.dart';
import 'documentos_legais.dart' show tituloVersaoBeta;
import 'garagem_convidado.dart';
import 'garagem_storage.dart';
import 'eliminar_conta_page.dart';
import 'limpeza_dados_conta.dart';
import 'legais_page.dart';

enum _ModoConta { entrar, criar, recuperar }

class ContaPage extends StatefulWidget {
  const ContaPage({
    super.key,
    required this.contas,
    required this.copias,
    required this.onGaragemAlterada,
    this.limpeza,
    this.contaObrigatoria = false,
    this.podeAlterarGaragem = true,
  });

  final GestorContas contas;
  final ServicoCopiasSeguranca copias;
  final VoidCallback onGaragemAlterada;
  final LimpezaDadosConta? limpeza;
  final bool contaObrigatoria;
  final bool podeAlterarGaragem;

  @override
  State<ContaPage> createState() => _ContaPageState();
}

class _ContaPageState extends State<ContaPage> {
  final _formulario = GlobalKey<FormState>();
  final _nome = TextEditingController();
  final _email = TextEditingController();
  final _palavraPasse = TextEditingController();
  final _confirmacao = TextEditingController();
  late final LimpezaDadosConta _limpeza;
  _ModoConta _modo = _ModoConta.entrar;
  bool _mostrarPalavraPasse = false;
  bool _aCopiar = false;
  int _numeroConvidados = 0;
  String? _mensagemCopia;
  String? _erroCopia;

  GestorContas get _contas => widget.contas;
  bool get _ocupado => _contas.ocupado || _aCopiar;

  @override
  void initState() {
    super.initState();
    _limpeza = widget.limpeza ?? LimpezaDadosConta();
    _contas.addListener(_atualizar);
    _verificarConvidados();
  }

  void _atualizar() {
    if (mounted) setState(() {});
  }

  Future<void> _copiarDiagnostico() async {
    final codigo = _contas.diagnosticoLigacao;
    if (codigo == null) return;
    await Clipboard.setData(
      ClipboardData(
        text: t("O Meu Pendura — diagnóstico de contas\nCódigo: {p0}\n{p1}", [
          codigo,
          _contas.falhaLigacao ?? '',
        ]),
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t("Diagnóstico copiado."))));
    }
  }

  Future<void> _verificarConvidados() async {
    final id = _contas.perfil?.id;
    if (id == null) return;
    try {
      final destino = await GaragemStorage(utilizadorId: id).carregar();
      final convidados = await GaragemStorage().carregar();
      if (mounted && _contas.perfil?.id == id) {
        setState(
          () => _numeroConvidados = destino.isEmpty ? convidados.length : 0,
        );
      }
    } catch (_) {
      // Uma garagem ilegível não impede o acesso à conta nem é substituída.
      if (mounted) {
        setState(
          () => _erroCopia = t(
            "Não foi possível verificar a garagem de convidado.",
          ),
        );
      }
    }
  }

  void _mudarModo(_ModoConta modo) {
    if (_ocupado) return;
    setState(() {
      _modo = modo;
      _palavraPasse.clear();
      _confirmacao.clear();
      _formulario.currentState?.reset();
    });
  }

  Future<void> _submeter() async {
    if (_ocupado || !(_formulario.currentState?.validate() ?? false)) return;
    final sucesso = switch (_modo) {
      _ModoConta.entrar => await _contas.entrar(
        _email.text,
        _palavraPasse.text,
      ),
      _ModoConta.criar => await _contas.criar(
        _nome.text,
        _email.text,
        _palavraPasse.text,
      ),
      _ModoConta.recuperar => await _contas.recuperar(_email.text),
    };
    if (!mounted) return;
    if (sucesso) {
      _palavraPasse.clear();
      _confirmacao.clear();
      if (mounted && _modo != _ModoConta.recuperar) {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _copiarConvidados() async {
    final id = _contas.perfil?.id;
    if (_ocupado || id == null || !widget.podeAlterarGaragem) return;
    setState(() {
      _aCopiar = true;
      _erroCopia = null;
      _mensagemCopia = null;
    });
    try {
      int? indice;
      String? esperado;
      final limite = widget.copias.limiteVeiculos;
      if (limite == 1 && _numeroConvidados > 1) {
        final veiculos = await GaragemStorage().carregar();
        if (!mounted || _contas.perfil?.id != id) return;
        indice = await showDialog<int>(
          context: context,
          builder: (context) => SimpleDialog(
            title: Text(t("Escolhe 1 veículo para a BETA")),
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  t(
                    "Os restantes dados de convidado serão mantidos e podem ser exportados.",
                  ),
                ),
              ),
              for (var i = 0; i < veiculos.length; i++)
                SimpleDialogOption(
                  onPressed: () => Navigator.of(context).pop(i),
                  child: Text('${veiculos[i].nome} · ${veiculos[i].matricula}'),
                ),
            ],
          ),
        );
        if (indice == null || !mounted || _contas.perfil?.id != id) return;
        esperado = jsonEncode(veiculos[indice].toJson());
      }
      final numero = await copiarGaragemConvidado(
        utilizadorId: id,
        indiceSelecionado: indice,
        veiculoEsperado: esperado,
        servico: widget.copias,
        sessaoValida: () => _contas.perfil?.id == id,
      );
      if (!mounted || _contas.perfil?.id != id) return;
      widget.onGaragemAlterada();
      setState(() {
        _numeroConvidados = 0;
        _mensagemCopia = numero == 1
            ? t("O veículo foi copiado para a garagem desta conta.")
            : t("{p0} veículos copiados para a garagem desta conta.", [numero]);
      });
    } catch (e) {
      if (mounted) {
        setState(
          () => _erroCopia = e is FalhaCopiaSeguranca
              ? e.mensagem
              : t(
                  "Não foi possível copiar a garagem. Os dados anteriores foram mantidos.",
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _aCopiar = false);
    }
  }

  @override
  void dispose() {
    _contas.removeListener(_atualizar);
    _nome.dispose();
    _email.dispose();
    _palavraPasse.dispose();
    _confirmacao.dispose();
    super.dispose();
  }

  Widget _aviso(String texto, {bool erro = false}) {
    final cores = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: erro ? cores.errorContainer : cores.secondaryContainer,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            texto,
            style: TextStyle(
              color: erro ? cores.onErrorContainer : cores.onSecondaryContainer,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _perfil(PerfilUtilizador perfil) => [
    const Icon(Icons.account_circle_outlined, size: 64),
    const SizedBox(height: 16),
    Text(
      perfil.nomeApresentacao,
      style: Theme.of(context).textTheme.headlineSmall,
      textAlign: TextAlign.center,
    ),
    const SizedBox(height: 8),
    Text(perfil.email, textAlign: TextAlign.center),
    const SizedBox(height: 12),
    Center(
      child: Chip(
        label: Text(widget.contaObrigatoria ? tituloVersaoBeta : t("Free")),
      ),
    ),
    const SizedBox(height: 12),
    const _NotaPlanosFinais(),
    const SizedBox(height: 20),
    ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        perfil.emailConfirmado
            ? Icons.verified_outlined
            : Icons.mark_email_unread_outlined,
      ),
      title: Text(
        perfil.emailConfirmado
            ? t("Email confirmado")
            : t("Confirma o teu email"),
      ),
      subtitle: perfil.emailConfirmado
          ? null
          : Text(
              t("Abre a ligação no email que te enviámos e confirma abaixo."),
            ),
    ),
    if (!perfil.emailConfirmado) ...[
      OutlinedButton.icon(
        key: const ValueKey('reenviarConfirmacao'),
        onPressed: _ocupado ? null : _contas.enviarConfirmacao,
        icon: const Icon(Icons.forward_to_inbox_outlined),
        label: Text(t("Reenviar email de confirmação")),
      ),
      TextButton(
        key: const ValueKey('atualizarConfirmacao'),
        onPressed: _ocupado ? null : _contas.atualizar,
        child: Text(t("Já confirmei o email")),
      ),
      const SizedBox(height: 12),
    ],
    Text(
      t(
        "Os veículos e ficheiros desta conta ficam guardados neste dispositivo. A sincronização entre dispositivos ainda não está disponível.",
      ),
    ),
    const SizedBox(height: 12),
    Text(
      t(
        "A contagem Android é opcional. Escolhe em Privacidade e preferências.",
      ),
      key: const ValueKey('infoContagemAndroidConta'),
      style: Theme.of(context).textTheme.bodySmall,
    ),
    TextButton.icon(
      key: const ValueKey('abrirPrivacidadeConta'),
      onPressed: _ocupado
          ? null
          : () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => const PreferenciasPrivacidadePage(),
              ),
            ),
      icon: const Icon(Icons.privacy_tip_outlined),
      label: Text(t("Privacidade e preferências")),
    ),
    const SizedBox(height: 24),
    if (_numeroConvidados > 0) ...[
      Text(
        t("Tens {p0} {p1} como convidado.", [
          _numeroConvidados,
          _numeroConvidados == 1
              ? t("veículo guardado")
              : t("veículos guardados"),
        ]),
      ),
      const SizedBox(height: 8),
      Text(
        t(
          "Podes copiá-los, com as fotografias e documentos, para a garagem vazia desta conta neste dispositivo. A garagem de convidado é mantida.",
        ),
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        key: const ValueKey('copiarGaragemConvidado'),
        onPressed: _ocupado || !widget.podeAlterarGaragem
            ? null
            : _copiarConvidados,
        icon: const Icon(Icons.drive_file_move_outline),
        label: Text(
          _aCopiar
              ? t("A copiar a garagem…")
              : widget.copias.limiteVeiculos == 1 && _numeroConvidados > 1
              ? t("Escolher 1 veículo de convidado")
              : t("Copiar garagem de convidado"),
        ),
      ),
      const SizedBox(height: 24),
    ],
    OutlinedButton.icon(
      key: const ValueKey('terminarSessao'),
      onPressed: _ocupado ? null : _contas.sair,
      icon: const Icon(Icons.logout),
      label: Text(t("Terminar sessão")),
    ),
    const SizedBox(height: 16),
    TextButton.icon(
      key: const ValueKey('abrirEliminarConta'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      onPressed: _ocupado
          ? null
          : () => Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder: (_) => EliminarContaPage(
                  contas: _contas,
                  perfil: perfil,
                  limpeza: _limpeza,
                ),
              ),
            ),
      icon: const Icon(Icons.delete_forever_outlined),
      label: Text(t("Eliminar conta")),
    ),
  ];

  List<Widget> _autenticacao() {
    final criar = _modo == _ModoConta.criar;
    final recuperar = _modo == _ModoConta.recuperar;
    return [
      Text(
        criar
            ? t("Cria a tua conta")
            : recuperar
            ? t("Recuperar acesso")
            : t("Bem-vindo de volta"),
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      Text(
        recuperar
            ? t(
                "Enviamos-te uma ligação para escolheres uma nova palavra-passe.",
              )
            : widget.contaObrigatoria
            ? t(
                "Esta BETA pública requer uma conta. Podes consultar e exportar os dados anteriores de convidado no início.",
              )
            : t(
                "A conta é opcional. Podes utilizar a tua garagem como convidado.",
              ),
      ),
      const SizedBox(height: 12),
      const BotoesDocumentosLegais(),
      const SizedBox(height: 12),
      if (!_contas.disponivel) ...[
        _aviso(
          widget.contaObrigatoria
              ? t(
                  "Não foi possível ligar ao serviço de contas. Verifica a ligação e tenta novamente.",
                )
              : _contas.falhaLigacao ??
                    t(
                      "Não foi possível ligar ao serviço de contas. Podes continuar como convidado e tentar mais tarde.",
                    ),
        ),
        if (_contas.diagnosticoLigacao case final codigo?) ...[
          const SizedBox(height: 8),
          SelectableText(
            t("Código: {p0}", [codigo]),
            key: const ValueKey('diagnosticoContas'),
          ),
          TextButton.icon(
            key: const ValueKey('copiarDiagnosticoContas'),
            onPressed: _copiarDiagnostico,
            icon: const Icon(Icons.copy_outlined),
            label: Text(t("Copiar diagnóstico")),
          ),
        ],
      ],
      Form(
        key: _formulario,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (criar) ...[
                TextFormField(
                  key: const ValueKey('nomeConta'),
                  controller: _nome,
                  enabled: !_ocupado,
                  decoration: InputDecoration(labelText: t("Nome")),
                  textCapitalization: TextCapitalization.words,
                  autofillHints: const [AutofillHints.name],
                  textInputAction: TextInputAction.next,
                  validator: validarNomeConta,
                ),
                const SizedBox(height: 16),
              ],
              TextFormField(
                key: const ValueKey('emailConta'),
                controller: _email,
                enabled: !_ocupado,
                decoration: InputDecoration(labelText: t("Email")),
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                textInputAction: recuperar
                    ? TextInputAction.done
                    : TextInputAction.next,
                validator: validarEmailConta,
                onFieldSubmitted: recuperar ? (_) => _submeter() : null,
              ),
              if (!recuperar) ...[
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('palavraPasseConta'),
                  controller: _palavraPasse,
                  enabled: !_ocupado,
                  decoration: InputDecoration(
                    labelText: t('Palavra-passe'),
                    helperText: criar
                        ? t("Usa pelo menos 8 caracteres.")
                        : null,
                    suffixIcon: IconButton(
                      tooltip: _mostrarPalavraPasse
                          ? t("Ocultar palavra-passe")
                          : t("Mostrar palavra-passe"),
                      onPressed: () => setState(
                        () => _mostrarPalavraPasse = !_mostrarPalavraPasse,
                      ),
                      icon: Icon(
                        _mostrarPalavraPasse
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                      ),
                    ),
                  ),
                  obscureText: !_mostrarPalavraPasse,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: [
                    criar ? AutofillHints.newPassword : AutofillHints.password,
                  ],
                  textInputAction: criar
                      ? TextInputAction.next
                      : TextInputAction.done,
                  validator: (valor) {
                    if (valor == null || valor.isEmpty) {
                      return t("Indica a palavra-passe.");
                    }
                    if (criar && valor.length < 8) {
                      return t("Usa pelo menos 8 caracteres.");
                    }
                    return null;
                  },
                  onFieldSubmitted: criar ? null : (_) => _submeter(),
                ),
              ],
              if (criar) ...[
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('confirmacaoPalavraPasse'),
                  controller: _confirmacao,
                  enabled: !_ocupado,
                  decoration: InputDecoration(
                    labelText: t("Confirmar palavra-passe"),
                  ),
                  obscureText: !_mostrarPalavraPasse,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.newPassword],
                  textInputAction: TextInputAction.done,
                  validator: (valor) => valor == _palavraPasse.text
                      ? null
                      : t("As palavras-passe não coincidem."),
                  onFieldSubmitted: (_) => _submeter(),
                ),
              ],
              const SizedBox(height: 24),
              FilledButton(
                key: const ValueKey('submeterConta'),
                onPressed: _ocupado || !_contas.disponivel ? null : _submeter,
                child: Text(
                  _contas.ocupado
                      ? 'Aguarda…'
                      : criar
                      ? t("Criar conta")
                      : recuperar
                      ? t("Enviar ligação de recuperação")
                      : t("Entrar na conta"),
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),
      if (_modo == _ModoConta.entrar) ...[
        TextButton(
          key: const ValueKey('recuperarConta'),
          onPressed: _ocupado ? null : () => _mudarModo(_ModoConta.recuperar),
          child: Text(t("Esqueci-me da palavra-passe")),
        ),
        TextButton(
          key: const ValueKey('criarConta'),
          onPressed: _ocupado ? null : () => _mudarModo(_ModoConta.criar),
          child: Text(t("Ainda não tenho conta")),
        ),
      ] else
        TextButton(
          key: const ValueKey('voltarLogin'),
          onPressed: _ocupado ? null : () => _mudarModo(_ModoConta.entrar),
          child: Text(t("Já tenho conta. Entrar")),
        ),
      const SizedBox(height: 16),
      if (!widget.contaObrigatoria)
        OutlinedButton.icon(
          key: const ValueKey('continuarConvidadoConta'),
          onPressed: _ocupado ? null : () => Navigator.of(context).pop(true),
          icon: const Icon(Icons.person_outline),
          label: Text(t("Continuar como convidado")),
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final perfil = _contas.perfil;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(
          title: Text(perfil == null ? t("Conta") : t("A minha conta")),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_contas.erro case final erro?) _aviso(erro, erro: true),
                    if (_contas.mensagem case final mensagem?) _aviso(mensagem),
                    if (_erroCopia case final erro?) _aviso(erro, erro: true),
                    if (_mensagemCopia case final mensagem?) _aviso(mensagem),
                    ...perfil == null ? _autenticacao() : _perfil(perfil),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NotaPlanosFinais extends StatelessWidget {
  const _NotaPlanosFinais();

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('notaPlanosFinais'),
    margin: EdgeInsets.zero,
    child: ExpansionTile(
      leading: Icon(Icons.layers_outlined),
      title: Text(t("Planos previstos para a versão final")),
      subtitle: Text(t("FREE · PREMIUM · PRO")),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        Text(
          t(
            "Estes planos estão previstos para a versão final e ainda não estão disponíveis nesta BETA.",
          ),
        ),
        SizedBox(height: 16),
        Text('FREE', style: TextStyle(fontWeight: FontWeight.w600)),
        Text(t("Plano gratuito para 1 viatura.")),
        SizedBox(height: 12),
        Text('PREMIUM', style: TextStyle(fontWeight: FontWeight.w600)),
        Text(
          t(
            "Garagem para 3 viaturas, com opção de acrescentar +2 lugares por um valor extra.",
          ),
        ),
        SizedBox(height: 12),
        Text('PRO', style: TextStyle(fontWeight: FontWeight.w600)),
        Text(
          t(
            "Subscrição para gestão de frotas, com várias viaturas e condutores. Os limites e condições serão anunciados.",
          ),
        ),
        SizedBox(height: 16),
        Text(
          t(
            "Os preços e condições finais serão divulgados antes do lançamento. Durante esta BETA, mantém-se o limite de 1 viatura.",
          ),
        ),
      ],
    ),
  );
}
