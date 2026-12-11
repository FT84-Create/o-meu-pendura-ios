import 'idiomas_app.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio.dart';
import 'apoio_firebase.dart';
import 'guia_utilizacao_page.dart';
import 'icone_app.dart';
import 'identidade_app.dart';
import 'legais_page.dart';

class BotaoApoio extends StatelessWidget {
  const BotaoApoio({
    super.key,
    this.envio = const EnvioApoioFirebase(),
    this.lerInformacoes = lerInformacoesApoio,
    this.ativo = true,
  });

  final EnvioApoio envio;
  final LerInformacoesApoio lerInformacoes;
  final bool ativo;

  @override
  Widget build(BuildContext context) => FloatingActionButton.small(
    key: const ValueKey('abrirAjuda'),
    heroTag: null,
    tooltip: t("Ajuda, opiniões e informações"),
    onPressed: !ativo
        ? null
        : () => Navigator.of(context).push<void>(
            MaterialPageRoute(
              builder: (_) =>
                  AjudaPage(envio: envio, lerInformacoes: lerInformacoes),
            ),
          ),
    child: const Icon(Icons.chat_bubble_outline),
  );
}

class AjudaPage extends StatefulWidget {
  const AjudaPage({
    super.key,
    this.envio = const EnvioApoioFirebase(),
    this.lerInformacoes = lerInformacoesApoio,
  });

  final EnvioApoio envio;
  final LerInformacoesApoio lerInformacoes;

  @override
  State<AjudaPage> createState() => _AjudaPageState();
}

class _AjudaPageState extends State<AjudaPage> {
  late final Future<InformacoesApoio> _informacoes;

  @override
  void initState() {
    super.initState();
    _informacoes = widget.lerInformacoes();
  }

  void _abrirFormulario(AssuntoApoio assunto) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MensagemApoioPage(
          envio: widget.envio,
          informacoes: _informacoes,
          assuntoInicial: assunto,
        ),
      ),
    );
  }

  Future<void> _copiarEmail() async {
    await Clipboard.setData(const ClipboardData(text: emailApoio));
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(t("Email copiado."))));
    }
  }

  Widget _duvida(String pergunta, String resposta) => ExpansionTile(
    title: Text(pergunta),
    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
    expandedCrossAxisAlignment: CrossAxisAlignment.start,
    children: [Align(alignment: Alignment.centerLeft, child: Text(resposta))],
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t("Ajuda e informações"))),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    t("Como podemos ajudar?"),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t(
                      "Encontra uma resposta rápida ou fala connosco. A tua opinião ajuda-nos a melhorar a app.",
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          key: const ValueKey('abrirGuiaAjuda'),
                          leading: const Icon(Icons.menu_book_outlined),
                          title: Text(t("Como usar a app")),
                          subtitle: Text(
                            t(
                              "Um guia prático, passo a passo, para começares.",
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Navigator.of(context).push<void>(
                            MaterialPageRoute(
                              builder: (_) => const GuiaUtilizacaoPage(),
                            ),
                          ),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          key: const ValueKey('enviarOpiniao'),
                          leading: const Icon(Icons.lightbulb_outline),
                          title: Text(t("Enviar opinião ou sugestão")),
                          subtitle: Text(
                            t(
                              "Conta-nos o que gostaste e o que podemos melhorar.",
                            ),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _abrirFormulario(AssuntoApoio.sugestao),
                        ),
                        const Divider(height: 1),
                        ListTile(
                          key: const ValueKey('comunicarProblema'),
                          leading: const Icon(Icons.bug_report_outlined),
                          title: Text(t("Comunicar um problema")),
                          subtitle: Text(
                            t("Explica o que aconteceu e em que ecrã."),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => _abrirFormulario(AssuntoApoio.problema),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  ListTile(
                    key: const ValueKey('abrirPreferenciasPrivacidade'),
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: Text(t("Privacidade e preferências")),
                    subtitle: Text(
                      t("Termos, dados pessoais e contagem opcional."),
                    ),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (_) => const PreferenciasPrivacidadePage(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t("Ajuda rápida"),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  _duvida(
                    t("Preciso de criar conta?"),
                    t(
                      "Nesta BETA pública precisas de conta e confirmação online para alterar dados. O teste está previsto até 31 de janeiro de 2027. Depois podes consultar e exportar os dados e gerir ou eliminar a conta.",
                    ),
                  ),
                  _duvida(
                    t("Onde ficam guardados os meus veículos e ficheiros?"),
                    t(
                      "Ficam neste aparelho ou navegador. Ter conta ainda não sincroniza a garagem entre dispositivos. Usa Cópia de segurança para exportar os dados.",
                    ),
                  ),
                  _duvida(
                    t("Como passo a garagem de convidado para a conta?"),
                    t(
                      "Entra na conta e abre A minha conta. Se a garagem dessa conta estiver vazia e a BETA estiver ativa, podes copiar um veículo de convidado com os seus anexos. Se houver vários, escolhes um. A garagem original é mantida; também podes consultar e exportar os dados anteriores no início.",
                    ),
                  ),
                  _duvida(
                    t("Como funcionam os avisos?"),
                    t(
                      "Abre Notificações na garagem e escolhe os avisos que queres ativar. As notificações locais dependem do suporte e das permissões do aparelho; não estão disponíveis na versão Web atual.",
                    ),
                  ),
                  _duvida(
                    t("Como recupero a palavra-passe?"),
                    t(
                      "Em Entrar ou criar conta, escolhe Esqueci-me da palavra-passe. Indica o email e segue a ligação recebida. Verifica também a pasta de spam.",
                    ),
                  ),
                  _duvida(
                    t("Como elimino a minha conta?"),
                    t(
                      "Abre A minha conta e escolhe Eliminar conta. Lê o que será apagado, introduz a palavra-passe atual e confirma. A conta e a garagem desse perfil neste aparelho são eliminadas. As cópias exportadas, os dados locais noutros aparelhos e a garagem de convidado são independentes.",
                    ),
                  ),
                  const SizedBox(height: 24),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              IconeApp(
                                size: 36,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  t("Sobre O Meu Pendura"),
                                  style: Theme.of(context).textTheme.titleLarge,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            t(
                              "O teu companheiro de viagem.\nUm projeto TriniSat Solutions.",
                            ),
                          ),
                          const SizedBox(height: 16),
                          const RodapeMarca(),
                          const SizedBox(height: 12),
                          const AvisoTestePublico(),
                          const SizedBox(height: 12),
                          FutureBuilder<InformacoesApoio>(
                            future: _informacoes,
                            builder: (_, estado) => Text(
                              estado.hasData
                                  ? '${estado.data!.versaoApresentacao}\n${estado.data!.plataforma}'
                                  : t("BETA TEST · Versão em testes"),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(t("Contacto de suporte")),
                          SelectableText(emailApoio),
                          TextButton.icon(
                            onPressed: _copiarEmail,
                            icon: const Icon(Icons.copy_outlined),
                            label: Text(t("Copiar email")),
                          ),
                          TextButton(
                            key: const ValueKey('abrirDireitosAutor'),
                            onPressed: () => Navigator.of(context).push<void>(
                              MaterialPageRoute(
                                builder: (_) => const DireitosAutorPage(),
                              ),
                            ),
                            child: Text(t("Direitos de autor")),
                          ),
                          TextButton(
                            key: const ValueKey('licencasApp'),
                            onPressed: () => showLicensePage(
                              context: context,
                              applicationName: 'O Meu Pendura',
                              applicationLegalese: direitosApp,
                            ),
                            child: Text(t("Licenças dos componentes")),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class MensagemApoioPage extends StatefulWidget {
  const MensagemApoioPage({
    super.key,
    required this.envio,
    required this.informacoes,
    this.assuntoInicial = AssuntoApoio.sugestao,
  });

  final EnvioApoio envio;
  final Future<InformacoesApoio> informacoes;
  final AssuntoApoio assuntoInicial;

  @override
  State<MensagemApoioPage> createState() => _MensagemApoioPageState();
}

class _MensagemApoioPageState extends State<MensagemApoioPage> {
  final _form = GlobalKey<FormState>();
  final _mensagem = TextEditingController();
  final _email = TextEditingController();
  late AssuntoApoio _assunto;
  bool _aEnviar = false;
  bool _enviada = false;
  String? _erro;
  MensagemApoio? _pedido;

  @override
  void initState() {
    super.initState();
    _assunto = widget.assuntoInicial;
  }

  Future<InformacoesApoio> _lerInformacoes() async {
    try {
      return await widget.informacoes;
    } catch (_) {
      return InformacoesApoio(plataforma: t("Não disponível"));
    }
  }

  Future<void> _enviar() async {
    if (_aEnviar || !(_form.currentState?.validate() ?? false)) return;
    setState(() {
      _aEnviar = true;
      _erro = null;
    });
    try {
      final info = await _lerInformacoes();
      if (!mounted) return;
      if (_pedido == null ||
          !_pedido!.corresponde(_assunto, _mensagem.text, _email.text)) {
        _pedido = MensagemApoio.criar(
          assunto: _assunto,
          mensagem: _mensagem.text,
          email: _email.text,
          informacoes: info,
        );
      }
      await widget.envio.enviar(_pedido!);
      if (mounted) {
        setState(() {
          _enviada = true;
          _mensagem.clear();
          _email.clear();
        });
      }
    } catch (erro) {
      if (mounted) {
        setState(
          () => _erro = erro is FalhaApoio
              ? erro.mensagem
              : t(
                  "Não foi possível enviar. A mensagem continua no formulário.",
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _aEnviar = false);
    }
  }

  Future<void> _copiarMensagem() async {
    final info = await _lerInformacoes();
    if (!mounted) return;
    final pedido = MensagemApoio.criar(
      assunto: _assunto,
      mensagem: _mensagem.text,
      email: _email.text,
      informacoes: info,
    );
    await Clipboard.setData(ClipboardData(text: pedido.textoParaCopiar));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t("Mensagem copiada. Podes enviá-la para o email de suporte."),
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _mensagem.dispose();
    _email.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_aEnviar,
    child: Scaffold(
      appBar: AppBar(title: Text(t("Enviar mensagem"))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: _enviada
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 64,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          t("Mensagem enviada"),
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          t(
                            "Obrigado por ajudares a melhorar O Meu Pendura. Se deixaste um email, a equipa pode responder-te por esse contacto.",
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: Text(t("Concluir")),
                        ),
                      ],
                    )
                  : Form(
                      key: _form,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            t(
                              "Tens uma ideia, uma dúvida ou encontraste um problema? Conta-nos.",
                            ),
                          ),
                          const SizedBox(height: 24),
                          DropdownButtonFormField<AssuntoApoio>(
                            key: const ValueKey('assuntoApoio'),
                            initialValue: _assunto,
                            decoration: InputDecoration(
                              labelText: t("Assunto"),
                            ),
                            items: [
                              for (final assunto in AssuntoApoio.values)
                                DropdownMenuItem(
                                  value: assunto,
                                  child: Text(assunto.rotulo),
                                ),
                            ],
                            onChanged: _aEnviar
                                ? null
                                : (valor) {
                                    if (valor != null) {
                                      setState(() => _assunto = valor);
                                    }
                                  },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const ValueKey('mensagemApoio'),
                            controller: _mensagem,
                            enabled: !_aEnviar,
                            decoration: InputDecoration(
                              labelText: t("Mensagem"),
                              alignLabelWithHint: true,
                              errorMaxLines: 3,
                            ),
                            minLines: 5,
                            maxLines: 9,
                            maxLength: limiteMensagemApoio,
                            textCapitalization: TextCapitalization.sentences,
                            validator: validarMensagemApoio,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: const ValueKey('emailApoio'),
                            controller: _email,
                            enabled: !_aEnviar,
                            decoration: InputDecoration(
                              labelText: t("Email para resposta (opcional)"),
                              helperText: t(
                                "Deixa um email se quiseres que te respondamos.",
                              ),
                              helperMaxLines: 2,
                              errorMaxLines: 3,
                            ),
                            keyboardType: TextInputType.emailAddress,
                            autocorrect: false,
                            maxLength: 254,
                            autofillHints: const [AutofillHints.email],
                            validator: validarEmailApoio,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            t(
                              "O envio requer conta e está sujeito a limites. Partilhas a mensagem, o identificador técnico da conta, o email que indicares e a versão e plataforma da app com a equipa de suporte.",
                            ),
                          ),
                          const SizedBox(height: 20),
                          if (_erro case final erro?) ...[
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                erro,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                          FilledButton.icon(
                            key: const ValueKey('enviarMensagemApoio'),
                            onPressed: _aEnviar ? null : _enviar,
                            icon: _aEnviar
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.send_outlined),
                            label: Text(
                              _aEnviar ? t("A enviar…") : t("Enviar mensagem"),
                            ),
                          ),
                          TextButton.icon(
                            key: const ValueKey('copiarMensagemApoio'),
                            onPressed: _aEnviar ? null : _copiarMensagem,
                            icon: const Icon(Icons.copy_outlined),
                            label: Text(t("Copiar mensagem")),
                          ),
                          const SizedBox(height: 12),
                          const SelectableText(
                            emailApoio,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}
