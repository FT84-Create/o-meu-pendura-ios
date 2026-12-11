import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'documentos_legais.dart';
import 'privacidade_storage.dart';

void abrirDocumentoLegal(BuildContext context, DocumentoLegal documento) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => DocumentoLegalPage(documento: documento)),
  );
}

class DocumentoLegalPage extends StatelessWidget {
  const DocumentoLegalPage({super.key, required this.documento});
  final DocumentoLegal documento;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(documento.titulo)),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(tituloVersaoBeta, style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 8),
          SelectableText(
            t("Atualizado em 01/12/2026 · betatester-v1-2026-12-01"),
          ),
          for (final secao in documento.secoes) ...[
            const SizedBox(height: 24),
            Text(secao.titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            SelectableText(secao.texto),
          ],
          const SizedBox(height: 24),
          const SelectableText(contactoPrivacidade),
        ],
      ),
    ),
  );
}

class BotoesDocumentosLegais extends StatelessWidget {
  const BotoesDocumentosLegais({super.key});
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    alignment: WrapAlignment.center,
    children: [
      TextButton(
        key: const ValueKey('lerTermosBeta'),
        onPressed: () => abrirDocumentoLegal(context, termosBeta),
        child: Text(t("Termos da BETA")),
      ),
      TextButton(
        key: const ValueKey('lerPoliticaPrivacidade'),
        onPressed: () => abrirDocumentoLegal(context, politicaPrivacidade),
        child: Text(t("Política de Privacidade")),
      ),
    ],
  );
}

class PrimeiraUtilizacaoPage extends StatefulWidget {
  const PrimeiraUtilizacaoPage({
    super.key,
    required this.onAceitar,
    this.onConsultar,
    this.onConta,
    this.mostrarContagem = true,
    this.erroInicial,
    this.seletorIdioma,
  });
  final Future<void> Function(bool contagem) onAceitar;
  final VoidCallback? onConsultar;
  final VoidCallback? onConta;
  final bool mostrarContagem;
  final String? erroInicial;
  final Widget? seletorIdioma;
  @override
  State<PrimeiraUtilizacaoPage> createState() => _PrimeiraUtilizacaoPageState();
}

class _PrimeiraUtilizacaoPageState extends State<PrimeiraUtilizacaoPage> {
  bool _aceita = false, _contagem = false, _ocupado = false;
  String? _erro;
  Future<void> _continuar() async {
    if (!_aceita || _ocupado) return;
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await widget.onAceitar(widget.mostrarContagem && _contagem);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _erro = t("Não foi possível guardar a escolha. Tenta novamente."),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(t("Bem-vindo à BETA TESTER V1")),
      actions: [?widget.seletorIdioma],
    ),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            t("Antes de começar"),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 16),
          Text(
            t(
              "Esta edição gratuita permite uma viatura, requer conta e confirmação online e tem fecho previsto para 31 de janeiro de 2027. Pode conter falhas. Confirma os prazos oficiais e exporta cópias dos teus dados. Após o fecho mantém a consulta, exportação e gestão da conta.",
            ),
          ),
          const SizedBox(height: 16),
          const BotoesDocumentosLegais(),
          CheckboxListTile(
            key: const ValueKey('aceitarTermosBeta'),
            contentPadding: EdgeInsets.zero,
            value: _aceita,
            onChanged: _ocupado
                ? null
                : (v) => setState(() => _aceita = v ?? false),
            title: Text(t("Li e aceito os Termos da BETA")),
            subtitle: Text(
              t("A Política de Privacidade explica o tratamento dos dados."),
            ),
          ),
          if (widget.mostrarContagem)
            SwitchListTile(
              key: const ValueKey('consentirContagemBeta'),
              contentPadding: EdgeInsets.zero,
              value: _contagem,
              onChanged: _ocupado ? null : (v) => setState(() => _contagem = v),
              title: Text(t("Ajudar a medir as ativações Android")),
              subtitle: Text(
                t(
                  "Opcional. Envia um ID aleatório de instalação e dados técnicos ligados à conta. Podes retirar esta opção em Privacidade e preferências.",
                ),
              ),
            ),
          if (_erro ?? widget.erroInicial case final erro?) ...[
            const SizedBox(height: 12),
            Semantics(
              liveRegion: true,
              child: Text(
                erro,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            key: const ValueKey('continuarAposTermos'),
            onPressed: _aceita && !_ocupado ? _continuar : null,
            child: Text(_ocupado ? t("A guardar…") : t("Continuar")),
          ),
          if (widget.onConsultar != null)
            TextButton(
              key: const ValueKey('consultarSemAceitarTermos'),
              onPressed: _ocupado ? null : widget.onConsultar,
              child: Text(t("Consultar ou exportar dados anteriores")),
            ),
          if (widget.onConta != null)
            TextButton(
              key: const ValueKey('gerirContaSemAceitarTermos'),
              onPressed: _ocupado ? null : widget.onConta,
              child: Text(t("Gerir ou eliminar conta existente")),
            ),
          const SizedBox(height: 12),
          Text(
            t("O Meu Pendura · TriniSat Solutions"),
            textAlign: TextAlign.center,
          ),
          const SelectableText(
            contactoPrivacidade,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    ),
  );
}

class PreferenciasPrivacidadePage extends StatefulWidget {
  const PreferenciasPrivacidadePage({super.key, this.armazenamento});
  final PrivacidadeStorage? armazenamento;
  @override
  State<PreferenciasPrivacidadePage> createState() =>
      _PreferenciasPrivacidadePageState();
}

class _PreferenciasPrivacidadePageState
    extends State<PreferenciasPrivacidadePage> {
  late final PrivacidadeStorage _storage;
  PreferenciasPrivacidade? _preferencias;
  bool _ocupado = false;
  String? _mensagem;
  @override
  void initState() {
    super.initState();
    _storage = widget.armazenamento ?? PrivacidadeStorage();
    _ler();
  }

  Future<void> _ler() async {
    try {
      final p = await _storage.carregar();
      if (mounted) setState(() => _preferencias = p);
    } catch (_) {
      if (mounted) {
        setState(
          () => _mensagem = t(
            "Não foi possível ler a preferência. A contagem fica desativada.",
          ),
        );
      }
    }
  }

  Future<void> _alterar(bool valor) async {
    if (_ocupado) return;
    setState(() => _ocupado = true);
    try {
      await _storage.alterarContagem(valor);
      if (!mounted) return;
      setState(
        () => _mensagem = valor
            ? t("Opção guardada.")
            : t(
                "Contagem desativada. Não serão enviados novos registos. Para apagar registos anteriores, elimina a conta ou contacta o suporte.",
              ),
      );
      await _ler();
    } catch (_) {
      if (mounted) {
        setState(
          () => _mensagem = t(
            "Não foi possível guardar a preferência. Tenta novamente.",
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(t("Privacidade e preferências"))),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const BotoesDocumentosLegais(),
          const SizedBox(height: 16),
          if (_preferencias case final p?)
            SwitchListTile(
              key: const ValueKey('preferenciaContagemBeta'),
              contentPadding: EdgeInsets.zero,
              value: p.permiteContagem,
              onChanged: _ocupado || !p.termosAceites ? null : _alterar,
              title: Text(t("Ajudar a medir as ativações Android")),
              subtitle: Text(
                t(
                  "Opcional, apenas no APK Android de distribuição. A opção não interfere com a utilização da garagem.",
                ),
              ),
            )
          else if (_mensagem == null)
            const Center(child: CircularProgressIndicator()),
          if (_mensagem case final mensagem?)
            Semantics(liveRegion: true, child: Text(mensagem)),
          const SizedBox(height: 24),
          Text(
            t(
              "Os registos de apoio e ativação associados à conta são removidos no processo de eliminação da conta. O total histórico e os registos temporários de prevenção de abuso são tratados como explicado na política. Pedidos de acesso ou apagamento:",
            ),
          ),
          const SizedBox(height: 8),
          const SelectableText(contactoPrivacidade),
        ],
      ),
    ),
  );
}
