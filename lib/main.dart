import 'seletor_idioma.dart';
import 'idiomas_app.dart';

import 'dart:async';

import 'acesso_beta.dart';
import 'acesso_beta_firebase.dart';
import 'consulta_beta_page.dart';

import 'package:material_ui/material_ui.dart';

import 'aparencia.dart';
import 'boas_vindas.dart';
import 'campo_data.dart';
import 'calendario.dart';
import 'calendario_veiculo.dart';
import 'evento_calendario.dart';
import 'centros_inspecao.dart';
import 'consulta_recalls.dart';
import 'copia_seguranca.dart';
import 'copias_seguranca_page.dart';
import 'documentos_revisao.dart';
import 'ficheiros_copia.dart';
import 'fonte_app.dart';
import 'foto_veiculo.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'garagem_visual.dart';
import 'historico_revisoes.dart';
import 'inspecao.dart';
import 'leitura_revisao.dart';
import 'personalizar_aspeto.dart';
import 'pesquisa_garagem.dart';
import 'tipo_veiculo.dart';
import 'gestor_notificacoes.dart';
import 'manutencoes_page.dart';
import 'notificacoes_local.dart';
import 'notificacoes_page.dart';
import 'revisao.dart';
import 'utilizacao_veiculo.dart';
import 'despesas_page.dart';
import 'despesa.dart';
import 'abastecimento.dart';
import 'abastecimentos_page.dart';
import 'pasta_documentos_page.dart';
import 'ficha_veiculo_page.dart';
import 'editar_utilizacao.dart';
import 'relatorio_veiculo_page.dart';
import 'contas.dart';
import 'contas_firebase.dart';
import 'conta_page.dart';
import 'apoio.dart';
import 'apoio_firebase.dart';
import 'ajuda_page.dart';
import 'enquadramento_app.dart';
import 'icone_app.dart';
import 'guia_utilizacao_page.dart';
import 'limpeza_dados_conta.dart';
import 'limites_beta.dart';
import 'identidade_app.dart';
import 'legais_page.dart';
import 'privacidade_storage.dart';
import 'regiao_app.dart';

import 'package:flutter/foundation.dart' show kIsWeb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    definirRegiaoApp((await AparenciaStorage().carregar()).regiao);
  } catch (_) {
    // O carregamento normal do aspeto apresenta o diagnóstico e permite recuperar.
  }
  registarLicencaFonteApp();
  iniciarRecuperacaoFotografias();
  final privacidade = PrivacidadeStorage();
  final contas = await iniciarContas();
  final acessoBeta = GestorAcessoBeta(
    consultar: AcessoBetaFirebase().consultar,
  );
  late final GestorNotificacoes notificacoes;
  notificacoes = GestorNotificacoes(
    NotificacoesLocal(),
    utilizadorId: contas.perfil?.id,
    podeAgendar: () =>
        acessoBeta.podeEditar &&
        acessoBeta.utilizadorId == notificacoes.utilizadorId,
    limiteAgendamento: () => acessoBeta.fimExclusivo,
    autorizarAlteracoes: acessoBeta.exigirEdicao,
  );
  await notificacoes.sincronizar();
  runApp(
    MyApp(
      notificacoes: notificacoes,
      contas: contas,
      acessoBeta: acessoBeta,
      privacidade: privacidade,
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({
    super.key,
    this.agora,
    this.iniciarNaGaragem = false,
    this.limiteVeiculos = limiteVeiculosTestePublico,
    this.notificacoes,
    this.contas,
    this.acessoBeta,
    this.privacidade,
    this.envioApoio = const EnvioApoioFirebase(),
    this.lerInformacoesApp = lerInformacoesApoio,
    this.abrirCalendario = abrirEventoNoCalendario,
    this.fotos = const FotosLocais(),
    this.escolherFoto = escolherFotografiaDaGaleria,
    this.documentos = const DocumentosRevisaoLocais(),
    this.escolherDocumento = escolherDocumentoRevisao,
    this.lerDocumento = extrairTextoRevisao,
    this.escolherCopia = escolherFicheiroCopia,
    this.guardarCopia = guardarFicheiroCopia,
    this.lerCopia = verificarFicheiroCopia,
    this.prepararCopia = prepararCopiaEmSegundoPlano,
  });

  final DateTime Function()? agora;
  final bool iniciarNaGaragem;
  final int? limiteVeiculos;
  final GestorNotificacoes? notificacoes;
  final GestorContas? contas;
  final GestorAcessoBeta? acessoBeta;
  final PrivacidadeStorage? privacidade;
  final EnvioApoio envioApoio;
  final LerInformacoesApoio lerInformacoesApp;
  final AbrirEventoCalendario abrirCalendario;
  final ArmazenamentoFotos fotos;
  final EscolherFotografia escolherFoto;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final LerDocumentoRevisao lerDocumento;
  final EscolherCopiaSeguranca escolherCopia;
  final GuardarFicheiroCopia guardarCopia;
  final LerCopiaSeguranca lerCopia;
  final PrepararCopiaSeguranca prepararCopia;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _storage = AparenciaStorage();
  PreferenciasVisuais _preferencias = const PreferenciasVisuais();
  bool _aCarregarAspeto = true;
  bool _falhouCarregamento = false;
  bool _aGuardarIdioma = false;
  late bool _entrouNaGaragem;
  String? _utilizadorId;
  int _versaoGaragem = 0;
  late final LimpezaDadosConta _limpezaContas;
  bool _limpezaPorConcluir = false;
  bool _aLimparDados = false;
  String? _avisoLimpeza;
  StreamSubscription<void>? _alteracoesBeta;
  bool _ultimoAcessoBeta = false;
  DateTime? _ultimoFimBeta;
  bool _aCarregarLegais = false;
  bool _termosAceites = true;
  String? _erroLegais;

  void _sincronizarAcessoBeta() {
    widget.acessoBeta?.definirUtilizador(_termosAceites ? _utilizadorId : null);
  }

  Future<void> _carregarLegais() async {
    final storage = widget.privacidade;
    if (storage == null) return;
    try {
      final p = await storage.carregar();
      if (!mounted) return;
      setState(() {
        _termosAceites = p.termosAceites;
        _erroLegais = null;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _termosAceites = false;
          _erroLegais = t(
            "Não foi possível ler a aceitação anterior. Confirma novamente para continuar.",
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() => _aCarregarLegais = false);
        _sincronizarAcessoBeta();
      }
    }
  }

  Future<void> _aceitarLegais(bool contagem) async {
    await widget.privacidade!.aceitar(contagem: contagem);
    if (!mounted) return;
    setState(() {
      _termosAceites = true;
      _erroLegais = null;
    });
    _sincronizarAcessoBeta();
  }

  void _alterouAcessoBeta() {
    if (!mounted) return;
    final acesso = widget.acessoBeta;
    final mudou =
        _ultimoAcessoBeta != acesso?.podeEditar ||
        _ultimoFimBeta != acesso?.fimExclusivo;
    _ultimoAcessoBeta = acesso?.podeEditar ?? false;
    _ultimoFimBeta = acesso?.fimExclusivo;
    setState(() {});
    if (mudou && widget.notificacoes != null) {
      unawaited(widget.notificacoes!.sincronizar());
    }
  }

  Future<void> Function()? _autorizacao(String? uid) {
    final acesso = widget.acessoBeta;
    if (acesso == null && widget.privacidade == null) return null;
    return () async {
      if (!_termosAceites) {
        throw FalhaAcessoBeta(
          t("Lê e aceita os termos desta edição antes de alterar dados."),
        );
      }
      await acesso?.exigirEdicao(uid);
    };
  }

  Widget _consultaBeta(BuildContext context, {bool convidado = false}) {
    final uid = convidado ? null : _utilizadorId;
    return ConsultaBetaPage(
      key: ValueKey(('consultaBeta', uid)),
      armazenamento: GaragemStorage(utilizadorId: uid),
      mensagem: convidado
          ? t("Consulta dos dados anteriores guardados como convidado.")
          : !_termosAceites
          ? t(
              "Consulta dos dados guardados nesta conta. Lê os termos para participar na nova edição.",
            )
          : widget.acessoBeta?.mensagem ??
                t("Consulta dos dados guardados nesta conta."),
      verificando: !convidado && (widget.acessoBeta?.verificando ?? false),
      convidado: convidado,
      onVerificar: convidado || !_termosAceites
          ? null
          : widget.acessoBeta?.verificar,
      onConta: widget.contas == null ? null : () => _abrirConta(context),
      botaoApoio: BotaoApoio(
        envio: widget.envioApoio,
        lerInformacoes: widget.lerInformacoesApp,
      ),
      relatorio: (v) => RelatorioVeiculoPage(
        veiculo: v,
        fotos: widget.fotos,
        agora: widget.agora,
      ),
      copias: (veiculos) => CopiasSegurancaPage(
        veiculos: veiculos,
        somenteExportar: true,
        servico: ServicoCopiasSeguranca(
          fotos: widget.fotos,
          documentos: widget.documentos,
          prepararCopia: widget.prepararCopia,
          antesDeRestaurar: () async =>
              throw FalhaAcessoBeta(t("Apenas consulta e exportação.")),
        ),
        onGuardar: (_) async =>
            throw FalhaAcessoBeta(t("Apenas consulta e exportação.")),
        guardarFicheiro: widget.guardarCopia,
        lerCopia: widget.lerCopia,
        agora: widget.agora,
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _limpezaContas = LimpezaDadosConta(
      fotos: widget.fotos,
      documentos: widget.documentos,
    );
    _utilizadorId = widget.contas?.perfil?.id;
    widget.contas?.addListener(_alterouConta);
    _termosAceites = widget.privacidade == null;
    _aCarregarLegais = widget.privacidade != null;
    _sincronizarAcessoBeta();
    _alteracoesBeta = widget.acessoBeta?.alteracoes.listen(
      (_) => _alterouAcessoBeta(),
    );
    _entrouNaGaragem =
        widget.iniciarNaGaragem || widget.notificacoes?.abriuPorAviso == true;
    WidgetsBinding.instance.addObserver(this);
    widget.notificacoes?.addListener(_abrirPorAviso);
    _carregarAspeto();
    if (widget.privacidade != null) unawaited(_carregarLegais());
    unawaited(_concluirLimpeza());
  }

  void _alterouConta() {
    if (!mounted) return;
    final id = widget.contas?.perfil?.id;
    widget.acessoBeta?.definirUtilizador(_termosAceites ? id : null);
    setState(() {
      if (id != _utilizadorId) {
        _limpezaPorConcluir = _limpezaContas.temPendentes;
        _avisoLimpeza = null;
        _utilizadorId = id;
        _versaoGaragem++;
        _entrouNaGaragem = id != null;
        final notificacoes = widget.notificacoes;
        if (notificacoes != null) unawaited(notificacoes.alterarPerfil(id));
      }
    });
  }

  Future<void> _abrirConta(BuildContext context) async {
    final contas = widget.contas;
    if (contas == null) return;
    final uidAoAbrir = _utilizadorId;
    final entrar = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ContaPage(
          contas: contas,
          contaObrigatoria: widget.acessoBeta != null,
          podeAlterarGaragem:
              _termosAceites && (widget.acessoBeta?.podeEditar ?? true),
          limpeza: _limpezaContas,
          copias: ServicoCopiasSeguranca(
            antesDeRestaurar: _autorizacao(uidAoAbrir),
            limiteVeiculos: widget.limiteVeiculos,
            fotos: widget.fotos,
            documentos: widget.documentos,
            prepararCopia: widget.prepararCopia,
          ),
          onGaragemAlterada: () {
            if (mounted) setState(() => _versaoGaragem++);
            final notificacoes = widget.notificacoes;
            if (notificacoes != null) unawaited(notificacoes.sincronizar());
          },
        ),
      ),
    );
    if (mounted && entrar == true) {
      setState(() => _entrouNaGaragem = true);
    }
  }

  void _abrirPorAviso() {
    if (mounted &&
        !_entrouNaGaragem &&
        widget.notificacoes?.abriuPorAviso == true) {
      setState(() => _entrouNaGaragem = true);
    }
  }

  Future<void> _concluirLimpeza({bool mostrarSucesso = false}) async {
    if (_aLimparDados) return;
    final tinhaPendencia = _limpezaPorConcluir;
    setState(() => _aLimparDados = true);
    try {
      final concluiu = await _limpezaContas.concluirPendentes();
      if (!mounted) return;
      setState(() {
        _limpezaPorConcluir = !concluiu;
        if (!concluiu) {
          _avisoLimpeza = t(
            "A limpeza de dados neste aparelho ficou pendente. Tenta novamente.",
          );
          _entrouNaGaragem = false;
        } else if (mostrarSucesso || tinhaPendencia) {
          _avisoLimpeza = t("Limpeza local concluída.");
        }
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          // Uma falha geral de armazenamento não prova que exista uma
          // eliminação pendente e não deve substituir o erro da garagem.
          _limpezaPorConcluir = _limpezaContas.temPendentes;
          if (_limpezaPorConcluir) {
            _avisoLimpeza = t(
              "Não foi possível concluir a limpeza de dados neste aparelho. Tenta novamente.",
            );
            _entrouNaGaragem = false;
          }
        });
      }
    } finally {
      if (mounted) setState(() => _aLimparDados = false);
    }
  }

  void _voltarAoInicio() {
    // Uma abertura anterior por notificação não deve contrariar este toque.
    widget.notificacoes?.abriuPorAviso = false;
    setState(() => _entrouNaGaragem = false);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    widget.acessoBeta?.definirPrimeiroPlano(state == AppLifecycleState.resumed);
    if (state == AppLifecycleState.resumed) {
      unawaited(_concluirLimpeza());
      if (widget.notificacoes != null) {
        unawaited(widget.notificacoes!.sincronizar());
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.notificacoes?.removeListener(_abrirPorAviso);
    widget.contas?.removeListener(_alterouConta);
    unawaited(_alteracoesBeta?.cancel());
    super.dispose();
  }

  Future<void> _carregarAspeto() async {
    try {
      final preferencias = await _storage.carregar();
      if (mounted) {
        setState(() {
          _preferencias = preferencias;
          definirRegiaoApp(preferencias.regiao);
          if (!preferencias.mostrarInicio && !_limpezaPorConcluir) {
            _entrouNaGaragem = true;
          }
        });
      }
    } catch (_) {
      if (mounted) setState(() => _falhouCarregamento = true);
    } finally {
      if (mounted) setState(() => _aCarregarAspeto = false);
    }
  }

  Future<void> _personalizar(BuildContext context) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PersonalizarAspetoDialog(
        preferencias: _preferencias,
        falhouCarregamento: _falhouCarregamento,
        onGuardar: (preferencias) async {
          await _storage.guardar(preferencias);
          definirRegiaoApp(preferencias.regiao);
          await widget.notificacoes?.sincronizar();
          if (mounted) {
            setState(() {
              _preferencias = preferencias;
              definirRegiaoApp(preferencias.regiao);
              if (!preferencias.mostrarInicio) _entrouNaGaragem = true;
              _falhouCarregamento = false;
            });
          }
        },
      ),
    );
  }

  Widget _seletorIdioma(BuildContext context, {bool fundoEscuro = false}) =>
      SeletorIdiomaApp(
        idioma: _preferencias.idioma,
        fundoEscuro: fundoEscuro,
        onSelecionar: _aGuardarIdioma || _aCarregarAspeto
            ? null
            : (idioma) => unawaited(_mudarIdioma(context, idioma)),
      );

  Future<void> _mudarIdioma(BuildContext context, IdiomaApp idioma) async {
    if (_aGuardarIdioma || idioma == _preferencias.idioma) return;
    setState(() => _aGuardarIdioma = true);
    try {
      final novas = _preferencias.copyWith(idioma: idioma);
      await _storage.guardar(novas);
      if (!mounted) return;
      setState(() {
        _preferencias = novas;
        definirRegiaoApp(novas.regiao);
      });
      await widget.notificacoes?.sincronizar();
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              t('Não foi possível guardar a preferência. Tenta novamente.'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _aGuardarIdioma = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Cada navegação pertence a uma sessão: trocar de conta fecha também
      // as fichas e os formulários que estavam abertos na sessão anterior.
      key: widget.acessoBeta == null
          ? ValueKey(('sessao', _utilizadorId))
          : ValueKey((
              'sessao',
              _utilizadorId,
              widget.acessoBeta!.podeEditar,
              _termosAceites,
            )),
      title: 'O Meu Pendura',
      locale: Locale(_preferencias.idioma.lingua, _preferencias.idioma.pais),
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      supportedLocales: const [
        Locale('pt', 'PT'),
        Locale('en', 'GB'),
        Locale('es', 'ES'),
      ],
      theme: criarTema(_preferencias, Brightness.light),
      darkTheme: criarTema(_preferencias, Brightness.dark),
      themeMode: _preferencias.modo,
      debugShowCheckedModeBanner: false,
      builder: (_, child) =>
          EnquadramentoApp(child: child ?? const SizedBox.shrink()),
      home: Builder(
        builder: (context) {
          if (_aCarregarLegais) {
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: t("A preparar os documentos da BETA"),
                ),
              ),
            );
          }
          if (!_termosAceites) {
            return PrimeiraUtilizacaoPage(
              seletorIdioma: _seletorIdioma(context),
              onAceitar: _aceitarLegais,
              mostrarContagem: !kIsWeb,
              erroInicial: _erroLegais,
              onConsultar: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (paginaContext) => _consultaBeta(
                    paginaContext,
                    convidado: _utilizadorId == null,
                  ),
                ),
              ),
              onConta: _utilizadorId == null || widget.contas == null
                  ? null
                  : () => _abrirConta(context),
            );
          }
          if (_aCarregarAspeto && !widget.iniciarNaGaragem) {
            return Scaffold(
              body: Center(
                child: CircularProgressIndicator(
                  semanticsLabel: t("A preparar a tua garagem"),
                ),
              ),
            );
          }
          if (widget.acessoBeta != null &&
              _utilizadorId != null &&
              !widget.acessoBeta!.podeEditar &&
              !_limpezaPorConcluir) {
            return _consultaBeta(context);
          }
          if (!_entrouNaGaragem ||
              (widget.acessoBeta != null && _utilizadorId == null)) {
            return BoasVindasPage(
              seletorIdioma: _seletorIdioma(context, fundoEscuro: true),
              contaObrigatoria: widget.acessoBeta != null,
              onRecuperarDados: widget.acessoBeta == null
                  ? null
                  : () => Navigator.of(context).push<void>(
                      MaterialPageRoute(
                        builder: (paginaContext) =>
                            _consultaBeta(paginaContext, convidado: true),
                      ),
                    ),
              cenario: _preferencias.cenarioInicio,
              avisoConta:
                  _avisoLimpeza ??
                  (widget.contas?.convidado == true
                      ? widget.contas?.mensagem
                      : null),
              onConcluirLimpeza: _limpezaPorConcluir
                  ? () => _concluirLimpeza(mostrarSucesso: true)
                  : null,
              limpezaEmCurso: _aLimparDados,
              onEntrar: () => setState(() => _entrouNaGaragem = true),
              onConta: widget.contas == null
                  ? null
                  : () => _abrirConta(context),
              nomeConta: widget.contas?.perfil?.nomeApresentacao,
              botaoApoio: BotaoApoio(
                envio: widget.envioApoio,
                lerInformacoes: widget.lerInformacoesApp,
              ),
              onGuia: () => Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const GuiaUtilizacaoPage()),
              ),
            );
          }
          return GaragemPage(
            key: ValueKey(('garagem', _utilizadorId, _versaoGaragem)),
            armazenamento: GaragemStorage(
              utilizadorId: _utilizadorId,
              antesDeGuardar: _autorizacao(_utilizadorId),
            ),
            autorizarAlteracoes: _autorizacao(_utilizadorId),
            limiteVeiculos: widget.limiteVeiculos,
            onConta: widget.contas == null ? null : () => _abrirConta(context),
            perfilConta: widget.contas?.perfil,
            envioApoio: widget.envioApoio,
            lerInformacoesApp: widget.lerInformacoesApp,
            abrirCalendario: widget.abrirCalendario,
            notificacoes: widget.notificacoes,
            agora: widget.agora,
            fotos: widget.fotos,
            escolherFoto: widget.escolherFoto,
            documentos: widget.documentos,
            escolherDocumento: widget.escolherDocumento,
            lerDocumento: widget.lerDocumento,
            escolherCopia: widget.escolherCopia,
            guardarCopia: widget.guardarCopia,
            lerCopia: widget.lerCopia,
            prepararCopia: widget.prepararCopia,
            nomeGaragem: _preferencias.nomeGaragem,
            onVoltarInicio: _aCarregarAspeto ? null : _voltarAoInicio,
            onPersonalizar: _aCarregarAspeto
                ? null
                : () => _personalizar(context),
          );
        },
      ),
    );
  }
}

class GaragemPage extends StatefulWidget {
  const GaragemPage({
    super.key,
    this.agora,
    this.nomeGaragem = PreferenciasVisuais.nomeInicial,
    this.onPersonalizar,
    this.onVoltarInicio,
    this.onConta,
    this.perfilConta,
    this.armazenamento,
    this.autorizarAlteracoes,
    this.limiteVeiculos = limiteVeiculosTestePublico,
    this.envioApoio = const EnvioApoioFirebase(),
    this.lerInformacoesApp = lerInformacoesApoio,
    this.notificacoes,
    this.abrirCalendario = abrirEventoNoCalendario,
    this.fotos = const FotosLocais(),
    this.escolherFoto = escolherFotografiaDaGaleria,
    this.documentos = const DocumentosRevisaoLocais(),
    this.escolherDocumento = escolherDocumentoRevisao,
    this.lerDocumento = extrairTextoRevisao,
    this.escolherCopia = escolherFicheiroCopia,
    this.guardarCopia = guardarFicheiroCopia,
    this.lerCopia = verificarFicheiroCopia,
    this.prepararCopia = prepararCopiaEmSegundoPlano,
  });

  final DateTime Function()? agora;
  final String nomeGaragem;
  final Future<void> Function()? onPersonalizar;
  final VoidCallback? onVoltarInicio;
  final VoidCallback? onConta;
  final PerfilUtilizador? perfilConta;
  final GaragemStorage? armazenamento;
  final Future<void> Function()? autorizarAlteracoes;
  final int? limiteVeiculos;
  final EnvioApoio envioApoio;
  final LerInformacoesApoio lerInformacoesApp;
  final AbrirEventoCalendario abrirCalendario;
  final GestorNotificacoes? notificacoes;
  final ArmazenamentoFotos fotos;
  final EscolherFotografia escolherFoto;
  final ArmazenamentoDocumentosRevisao documentos;
  final EscolherDocumentoRevisao escolherDocumento;
  final LerDocumentoRevisao lerDocumento;
  final EscolherCopiaSeguranca escolherCopia;
  final GuardarFicheiroCopia guardarCopia;
  final LerCopiaSeguranca lerCopia;
  final PrepararCopiaSeguranca prepararCopia;

  @override
  State<GaragemPage> createState() => _GaragemPageState();
}

class _GaragemPageState extends State<GaragemPage> with WidgetsBindingObserver {
  late final GaragemStorage _storage;
  List<Veiculo> _veiculos = [];
  final _pesquisaGaragem = TextEditingController();
  TipoVeiculo? _tipoGaragem;
  OrdemGaragem _ordemGaragem = OrdemGaragem.registo;
  bool _aCarregar = false;
  bool _operacaoEmCurso = false;
  String? _erroCarregamento;

  bool get _controlosGaragemDisponiveis => _veiculos.length >= 3;

  @override
  void initState() {
    super.initState();
    _storage = widget.armazenamento ?? GaragemStorage();
    WidgetsBinding.instance.addObserver(this);
    _carregarVeiculos();
  }

  @override
  void dispose() {
    _pesquisaGaragem.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  void _definirVeiculos(List<Veiculo> veiculos) {
    _veiculos = veiculos;
    if (!_controlosGaragemDisponiveis) {
      _pesquisaGaragem.clear();
      _tipoGaragem = null;
      _ordemGaragem = OrdemGaragem.registo;
    }
  }

  Future<void> _carregarVeiculos() async {
    if (_aCarregar) {
      return;
    }

    setState(() {
      _aCarregar = true;
      _erroCarregamento = null;
    });

    try {
      final veiculos = await _storage.carregar();

      if (!mounted) {
        return;
      }

      setState(() {
        _definirVeiculos(veiculos);
        _aCarregar = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _aCarregar = false;
        _erroCarregamento = t("Não foi possível carregar a garagem.");
      });
    }
  }

  Future<void> _abrirFormulario({int? indice, bool fotografia = false}) async {
    if (_operacaoEmCurso) {
      return;
    }
    setState(() => _operacaoEmCurso = true);
    try {
      if (indice == null &&
          !podeAdicionarVeiculo(_veiculos.length, widget.limiteVeiculos)) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(t("Limite desta BETA")),
            content: Text(t(mensagemLimiteTestePublico)),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(t("Entendi")),
              ),
            ],
          ),
        );
        return;
      }
      await _mostrarFormulario(indice: indice, fotografia: fotografia);
    } finally {
      if (mounted) {
        setState(() => _operacaoEmCurso = false);
      }
    }
  }

  Future<void> _mostrarFormulario({int? indice, bool fotografia = false}) =>
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => _VeiculoDialog(
          veiculoInicial: indice == null ? null : _veiculos[indice],
          fotos: widget.fotos,
          escolherFoto: widget.escolherFoto,
          destacarFoto: fotografia,
          onGuardar: (veiculo) async {
            final atualizados = [..._veiculos];

            if (indice == null) {
              atualizados.add(veiculo);
            } else {
              atualizados[indice] = veiculo;
            }

            await _guardarLista(atualizados);
          },
        ),
      );

  Future<void> _personalizarAspeto() async {
    if (_operacaoEmCurso || widget.onPersonalizar == null) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await widget.onPersonalizar!();
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Future<void> _abrirCopiasSeguranca() async {
    if (_operacaoEmCurso || _aCarregar) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => CopiasSegurancaPage(
            veiculos: List.unmodifiable(_veiculos),
            garagemDisponivel: _erroCarregamento == null,
            servico: ServicoCopiasSeguranca(
              antesDeRestaurar: widget.autorizarAlteracoes,
              limiteVeiculos: widget.limiteVeiculos,
              fotos: widget.fotos,
              documentos: widget.documentos,
              prepararCopia: widget.prepararCopia,
            ),
            agora: widget.agora,
            escolherCopia: widget.escolherCopia,
            guardarFicheiro: widget.guardarCopia,
            lerCopia: widget.lerCopia,
            onGuardar: _guardarLista,
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Widget _menuVeiculo(Veiculo veiculo, int index) {
    return MenuAnchor(
      builder: (context, controller, child) {
        return IconButton(
          tooltip: t("Opções de {p0}", [veiculo.nome]),
          icon: const Icon(Icons.more_vert),
          onPressed: _operacaoEmCurso
              ? null
              : () {
                  if (controller.isOpen) {
                    controller.close();
                  } else {
                    controller.open();
                  }
                },
        );
      },
      menuChildren: [
        MenuItemButton(
          onPressed: _operacaoEmCurso
              ? null
              : () => _abrirFormulario(indice: index),
          child: Text(t("Editar")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso
              ? null
              : () => _abrirFormulario(indice: index, fotografia: true),
          child: Text(t("Fotografia")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _abrirHistorico(index),
          leadingIcon: const Icon(Icons.history),
          child: Text(t("Histórico de intervenções")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso
              ? null
              : () => _abrirDespesas(indice: index),
          leadingIcon: const Icon(Icons.receipt_long_outlined),
          child: Text(t("Despesas")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _abrirDocumentos(index),
          leadingIcon: const Icon(Icons.folder_outlined),
          child: Text(t("Pasta de documentos")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _abrirManutencoes(index),
          leadingIcon: const Icon(Icons.event_note_outlined),
          child: Text(t("Manutenções a realizar")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _abrirCalendario(index),
          leadingIcon: const Icon(Icons.calendar_month_outlined),
          child: Text(t("Adicionar ao calendário")),
        ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _consultarRecalls(index),
          child: Text(t("Consultar recalls")),
        ),
        if (permitePesquisaCentros(veiculo.tipo))
          MenuItemButton(
            onPressed: _operacaoEmCurso ? null : () => _procurarCentros(index),
            child: Text(t("Procurar centros de inspeção")),
          ),
        MenuItemButton(
          onPressed: _operacaoEmCurso ? null : () => _eliminarVeiculo(index),
          child: Text(t("Eliminar")),
        ),
      ],
    );
  }

  Widget _cartaoVeiculo(int index, DateTime hoje) {
    final veiculo = _veiculos[index];
    return CartaoVeiculo(
      key: ValueKey('cartaoVeiculo-$index'),
      veiculo: veiculo,
      fotos: widget.fotos,
      onAbrir: () => _abrirFicha(index),
      menu: _menuVeiculo(veiculo, index),
      avisoInspecao: AvisoInspecao.paraData(
        veiculo.proximaInspecao,
        hoje: hoje,
      ),
      onProcurar: _operacaoEmCurso ? null : () => _procurarCentros(index),
      onEditar: _operacaoEmCurso ? null : () => _abrirFormulario(indice: index),
      onManutencoes: _operacaoEmCurso ? null : () => _abrirManutencoes(index),
      hoje: hoje,
      diasAvisoManutencao:
          widget.notificacoes?.preferencias.diasManutencao ?? 7,
    );
  }

  Future<void> _abrirFicha(int indice) async {
    if (_operacaoEmCurso || _aCarregar || _erroCarregamento != null) {
      return;
    }
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => FichaVeiculoPage(
            veiculo: _veiculos[indice],
            fotos: widget.fotos,
            agora: widget.agora,
            diasAvisoManutencao:
                widget.notificacoes?.preferencias.diasManutencao ?? 7,
            onAcao: (acao) => _executarAcaoFicha(indice, acao),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _operacaoEmCurso = false);
      }
    }
  }

  Future<Veiculo> _executarAcaoFicha(int indice, AcaoFichaVeiculo acao) async {
    final pagina = switch (acao) {
      AcaoFichaVeiculo.historico => _paginaHistorico(indice),
      AcaoFichaVeiculo.manutencoes => _paginaManutencoes(indice),
      AcaoFichaVeiculo.despesas => _paginaDespesas(indice),
      AcaoFichaVeiculo.abastecimentos => _paginaAbastecimentos(indice),
      AcaoFichaVeiculo.documentos => _paginaDocumentos(indice),
      AcaoFichaVeiculo.relatorio => RelatorioVeiculoPage(
        veiculo: _veiculos[indice],
        fotos: widget.fotos,
        agora: widget.agora,
      ),
      AcaoFichaVeiculo.calendario => _paginaCalendario(indice),
      _ => null,
    };
    if (pagina != null) {
      await Navigator.of(context)
          .push<void>(MaterialPageRoute(builder: (_) => pagina));
    } else {
      switch (acao) {
        case AcaoFichaVeiculo.editar:
        case AcaoFichaVeiculo.fotografia:
          await _mostrarFormulario(
            indice: indice,
            fotografia: acao == AcaoFichaVeiculo.fotografia,
          );
        case AcaoFichaVeiculo.leitura:
          final veiculo = _veiculos[indice];
          await showDialog<void>(
            context: context,
            barrierDismissible: false,
            builder: (_) => EditarUtilizacaoDialog(
              utilizacao: veiculo.utilizacao,
              unidadeInicial:
                  {
                    TipoVeiculo.barco,
                    TipoVeiculo.motoAgua,
                  }.contains(veiculo.tipo)
                  ? UnidadeUtilizacao.horas
                  : UnidadeUtilizacao.quilometros,
              agora: widget.agora,
              onGuardar: (utilizacao) async {
                final atualizados = [..._veiculos];
                atualizados[indice] = atualizados[indice].comUtilizacao(
                  utilizacao,
                );
                await _guardarLista(atualizados);
              },
            ),
          );
        case AcaoFichaVeiculo.recalls:
          await _mostrarRecalls(indice);
        case AcaoFichaVeiculo.centros:
          if (permitePesquisaCentros(_veiculos[indice].tipo)) {
            await showDialog<void>(
              context: context,
              builder: (_) =>
                  CentrosInspecaoDialog(nomeVeiculo: _veiculos[indice].nome),
            );
          }
        default:
          throw StateError(t("Ação indisponível."));
      }
    }
    return _veiculos[indice];
  }

  Widget _paginaHistorico(int indice) => HistoricoRevisoesPage(
    veiculo: _veiculos[indice],
    documentos: widget.documentos,
    escolherDocumento: widget.escolherDocumento,
    lerDocumento: widget.lerDocumento,
    onGuardar: (revisoes) async {
      final atualizados = [..._veiculos];
      atualizados[indice] = atualizados[indice].comRevisoes(revisoes);
      await _guardarLista(atualizados);
    },
  );

  Widget _paginaDocumentos(int indice) => PastaDocumentosPage(
    veiculo: _veiculos[indice],
    documentos: widget.documentos,
    escolherDocumento: widget.escolherDocumento,
    agora: widget.agora,
    onGuardar: (documentos) async {
      final atualizados = [..._veiculos];
      atualizados[indice] = atualizados[indice].comDocumentos(documentos);
      await _guardarLista(atualizados);
    },
  );

  Widget _paginaDespesas(int? indice) => DespesasPage(
    veiculos: List.unmodifiable(_veiculos),
    indiceInicial: indice,
    agora: widget.agora,
    onGuardar: (i, despesas) async {
      final atualizados = [..._veiculos];
      atualizados[i] = atualizados[i].comDespesas(despesas);
      await _guardarLista(atualizados);
    },
    onGuardarEnergia: (i, registo, atualizar, origem) =>
        _guardarRegistoEnergia(i, registo, atualizar, origem: origem),
  );

  Widget _paginaAbastecimentos(int indice) => AbastecimentosPage(
    veiculo: _veiculos[indice],
    agora: widget.agora,
    onGuardar: (registos, leitura) => _gravarVeiculoEnergia(
      indice,
      _veiculos[indice].comAbastecimentos(registos),
      leitura,
    ),
    onConverterDespesa: (origem, destino, atualizar) =>
        _guardarRegistoEnergia(indice, destino, atualizar, origem: origem),
  );

  Future<Veiculo> _guardarRegistoEnergia(
    int indice,
    Abastecimento registo,
    bool atualizar, {
    Despesa? origem,
  }) {
    final atual = _veiculos[indice];
    final proximo = origem == null
        ? atual.comAbastecimentos([
            ...atual.abastecimentos.where((a) => a.id != registo.id),
            registo,
          ])
        : atual.converterDespesaEmAbastecimento(origem, registo);
    return _gravarVeiculoEnergia(indice, proximo, atualizar ? registo : null);
  }

  Future<Veiculo> _gravarVeiculoEnergia(
    int indice,
    Veiculo veiculo,
    Abastecimento? leitura,
  ) async {
    final atualizados = [..._veiculos];
    if (leitura != null) {
      final registo = veiculo.abastecimentos.firstWhere(
        (r) => r.id == leitura.id,
      );
      veiculo = veiculo.comUtilizacao(
        atualizarLeituraAbastecimento(
          veiculo.utilizacao,
          registo,
          widget.agora?.call() ?? DateTime.now(),
        ),
      );
    }
    atualizados[indice] = veiculo;
    await _guardarLista(atualizados);
    return _veiculos[indice];
  }

  Widget _paginaCalendario(int indice) => CalendarioVeiculoPage(
    veiculo: _veiculos[indice],
    abrir: widget.abrirCalendario,
  );

  Widget _paginaManutencoes(int indice) => ManutencoesPage(
    nomeVeiculo: _veiculos[indice].nome,
    manutencoes: _veiculos[indice].manutencoes,
    utilizacao: _veiculos[indice].utilizacao,
    agora: widget.agora,
    diasAntecedencia: widget.notificacoes?.preferencias.diasManutencao ?? 7,
    unidadeInicial:
        {
          TipoVeiculo.barco,
          TipoVeiculo.motoAgua,
        }.contains(_veiculos[indice].tipo)
        ? UnidadeUtilizacao.horas
        : UnidadeUtilizacao.quilometros,
    onAtualizarUtilizacao: (nova) async {
      final atualizados = [..._veiculos];
      atualizados[indice] = atualizados[indice].comUtilizacao(nova);
      await _guardarLista(atualizados);
    },
    onGuardar: (planeadas, concluida) async {
      final atualizados = [..._veiculos];
      var veiculo = atualizados[indice].comManutencoes(planeadas);
      if (concluida != null) {
        veiculo = veiculo.comRevisoes([
          ...veiculo.revisoes,
          Revisao(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            titulo: concluida.titulo,
            quilometros: veiculo.utilizacao.quilometros,
            horas: veiculo.utilizacao.horas,
            data: DateUtils.dateOnly(widget.agora?.call() ?? DateTime.now()),
            observacoes: concluida.observacoes,
          ),
        ]);
      }
      atualizados[indice] = veiculo;
      await _guardarLista(atualizados);
    },
  );

  Future<void> _abrirHistorico(int indice) async {
    if (_operacaoEmCurso) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => _paginaHistorico(indice)));
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Future<void> _abrirDocumentos(int indice) async {
    if (_operacaoEmCurso) {
      return;
    }
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _paginaDocumentos(indice)),
      );
    } finally {
      if (mounted) {
        setState(() => _operacaoEmCurso = false);
      }
    }
  }

  Future<void> _abrirNotificacoes() async {
    final gestor = widget.notificacoes;
    if (_operacaoEmCurso || gestor == null) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await gestor.sincronizar();
      if (!mounted) return;
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => NotificacoesPage(gestor: gestor)),
      );
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Future<void> _abrirDespesas({int? indice}) async {
    if (_operacaoEmCurso || _aCarregar || _erroCarregamento != null) {
      return;
    }
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: (_) => _paginaDespesas(indice)));
    } finally {
      if (mounted) {
        setState(() => _operacaoEmCurso = false);
      }
    }
  }

  Future<void> _abrirCalendario(int indice) async {
    if (_operacaoEmCurso) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _paginaCalendario(indice)),
      );
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Future<void> _abrirManutencoes(int indice) async {
    if (_operacaoEmCurso) return;
    setState(() => _operacaoEmCurso = true);
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute(builder: (_) => _paginaManutencoes(indice)),
      );
    } finally {
      if (mounted) setState(() => _operacaoEmCurso = false);
    }
  }

  Future<void> _consultarRecalls(int indice) async {
    if (_operacaoEmCurso) {
      return;
    }
    setState(() => _operacaoEmCurso = true);
    try {
      await _mostrarRecalls(indice);
    } finally {
      if (mounted) {
        setState(() => _operacaoEmCurso = false);
      }
    }
  }

  Future<void> _mostrarRecalls(int indice) async {
    final editar = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ConsultaRecallsDialog(veiculo: _veiculos[indice]),
    );
    if (mounted && editar == true) {
      await _mostrarFormulario(indice: indice);
    }
  }

  Future<void> _procurarCentros(int indice) async {
    if (_operacaoEmCurso || !permitePesquisaCentros(_veiculos[indice].tipo)) {
      return;
    }

    setState(() {
      _operacaoEmCurso = true;
    });

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) =>
            CentrosInspecaoDialog(nomeVeiculo: _veiculos[indice].nome),
      );
    } finally {
      if (mounted) {
        setState(() {
          _operacaoEmCurso = false;
        });
      }
    }
  }

  Future<void> _eliminarVeiculo(int indice) async {
    if (_operacaoEmCurso) {
      return;
    }

    final veiculo = _veiculos[indice];
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    setState(() {
      _operacaoEmCurso = true;
    });

    try {
      final confirmado = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(t("Eliminar veículo?")),
          scrollable: true,
          content: Text(t("Queres eliminar {p0} da garagem?", [veiculo.nome])),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(t("Cancelar")),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogContext).colorScheme.error,
                foregroundColor: Theme.of(dialogContext).colorScheme.onError,
              ),
              child: Text(t("Eliminar")),
            ),
          ],
        ),
      );

      if (!mounted || confirmado != true) {
        return;
      }

      final atualizados = [..._veiculos]..removeAt(indice);
      await _guardarLista(atualizados);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível eliminar o veículo. Tenta novamente."),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _operacaoEmCurso = false;
        });
      }
    }
  }

  Future<void> _guardarLista(List<Veiculo> veiculos) async {
    validarCrescimentoGaragem(
      _veiculos.length,
      veiculos.length,
      widget.limiteVeiculos,
    );
    final anteriores = _veiculos;
    await _storage.guardar(veiculos);
    await widget.notificacoes?.sincronizar();

    if (mounted) {
      setState(() {
        _definirVeiculos(veiculos);
        _erroCarregamento = null;
      });
    }
    final usados = veiculos.map((veiculo) => veiculo.fotoId).toSet();
    final removidos = anteriores
        .map((veiculo) => veiculo.fotoId)
        .where((id) => id.isNotEmpty && !usados.contains(id))
        .toSet();
    for (final id in removidos) {
      await eliminarFotoSemInterromper(widget.fotos, id);
    }
    final documentosUsados = veiculos
        .expand((v) => v.ficheirosDocumentos)
        .map((a) => a.id)
        .toSet();
    final documentosRemovidos = anteriores
        .expand((v) => v.ficheirosDocumentos)
        .map((a) => a.id)
        .where((id) => !documentosUsados.contains(id))
        .toSet();
    for (final id in documentosRemovidos) {
      await eliminarDocumentoSemInterromper(widget.documentos, id);
    }
  }

  Widget _controlosGaragem() {
    final corAtiva = Theme.of(context).colorScheme.primary;
    return Row(
      children: [
        Expanded(
          child: TextField(
            key: const ValueKey('pesquisaGaragem'),
            controller: _pesquisaGaragem,
            onChanged: (_) => setState(() {}),
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              labelText: t("Nome ou matrícula"),
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _pesquisaGaragem.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: t("Limpar pesquisa"),
                      onPressed: () => setState(_pesquisaGaragem.clear),
                      icon: const Icon(Icons.clear),
                    ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        PopupMenuButton<(TipoVeiculo?,)>(
          key: const ValueKey('filtroTipoGaragem'),
          tooltip: t("Filtrar por tipo: {p0}", [
            _tipoGaragem?.rotulo ?? t("Todos os tipos"),
          ]),
          icon: Icon(
            Icons.filter_list,
            color: _tipoGaragem == null ? null : corAtiva,
          ),
          onSelected: (opcao) => setState(() => _tipoGaragem = opcao.$1),
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
              value: (null,),
              checked: _tipoGaragem == null,
              child: Text(t("Todos os tipos")),
            ),
            for (final tipo in TipoVeiculo.values)
              CheckedPopupMenuItem(
                value: (tipo,),
                checked: _tipoGaragem == tipo,
                child: Text(tipo.rotulo),
              ),
          ],
        ),
        PopupMenuButton<OrdemGaragem>(
          key: const ValueKey('ordemGaragem'),
          tooltip: t("Ordenar veículos: {p0}", [_ordemGaragem.rotulo]),
          icon: Icon(
            Icons.sort,
            color: _ordemGaragem == OrdemGaragem.registo ? null : corAtiva,
          ),
          onSelected: (ordem) => setState(() => _ordemGaragem = ordem),
          itemBuilder: (_) => [
            for (final ordem in OrdemGaragem.values)
              CheckedPopupMenuItem(
                value: ordem,
                checked: _ordemGaragem == ordem,
                child: Text(ordem.rotulo),
              ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget conteudo;
    final hoje = widget.agora?.call() ?? DateTime.now();

    if (_aCarregar) {
      conteudo = Center(
        child: CircularProgressIndicator(
          semanticsLabel: t("A carregar a garagem"),
        ),
      );
    } else if (_erroCarregamento != null) {
      conteudo = Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 64),
              const SizedBox(height: 16),
              Text(_erroCarregamento!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _carregarVeiculos,
                child: Text(t("Tentar novamente")),
              ),
            ],
          ),
        ),
      );
    } else {
      final indicesVisiveis = indicesVisiveisGaragem(
        _veiculos,
        pesquisa: _pesquisaGaragem.text,
        tipo: _tipoGaragem,
        ordem: _ordemGaragem,
      );
      final inspecoes = _veiculos
          .where(
            (veiculo) =>
                AvisoInspecao.paraData(veiculo.proximaInspecao, hoje: hoje) !=
                null,
          )
          .length;
      conteudo = SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 88),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CabecalhoGaragem(
                  totalVeiculos: _veiculos.length,
                  inspecoesAcompanhar: inspecoes,
                ),
                const SizedBox(height: 12),
                const AvisoTestePublico(),
                if (widget.onConta != null) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      key: const ValueKey('estadoContaGaragem'),
                      onPressed: _operacaoEmCurso || _aCarregar
                          ? null
                          : widget.onConta,
                      icon: Icon(
                        widget.perfilConta == null
                            ? Icons.person_outline
                            : Icons.account_circle_outlined,
                      ),
                      label: Text(
                        widget.perfilConta == null
                            ? t("Convidado · Free")
                            : t("{p0} · Free", [
                                widget.perfilConta!.nomeApresentacao,
                              ]),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  if (widget.perfilConta case final perfil?)
                    if (!perfil.emailConfirmado)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _operacaoEmCurso || _aCarregar
                              ? null
                              : widget.onConta,
                          icon: const Icon(Icons.mark_email_unread_outlined),
                          label: Text(t("Confirmar email da conta")),
                        ),
                      ),
                ],
                const SizedBox(height: 28),
                Text(
                  widget.nomeGaragem == PreferenciasVisuais.nomeInicial
                      ? t(PreferenciasVisuais.nomeInicial)
                      : widget.nomeGaragem,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  key: const ValueKey('resumoDespesas'),
                  onPressed: _operacaoEmCurso ? null : () => _abrirDespesas(),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: Text(t("Resumo de despesas")),
                ),
                const SizedBox(height: 16),
                if (_veiculos.isEmpty)
                  const GaragemVazia()
                else ...[
                  if (_controlosGaragemDisponiveis) ...[
                    _controlosGaragem(),
                    const SizedBox(height: 16),
                  ],
                  if (indicesVisiveis.isEmpty)
                    Text(
                      t("Nenhum veículo corresponde à pesquisa ou ao filtro."),
                      textAlign: TextAlign.center,
                    )
                  else
                    LayoutBuilder(
                      builder: (context, limites) {
                        final duasColunas =
                            limites.maxWidth >= 900 &&
                            MediaQuery.textScalerOf(context).scale(14) < 20;
                        final largura = duasColunas
                            ? (limites.maxWidth - 20) / 2
                            : limites.maxWidth;
                        return Wrap(
                          spacing: 20,
                          runSpacing: 20,
                          children: [
                            for (final index in indicesVisiveis)
                              SizedBox(
                                key: ValueKey(index),
                                width: largura,
                                child: _cartaoVeiculo(index, hoje),
                              ),
                          ],
                        );
                      },
                    ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          key: const ValueKey('voltarAoInicio'),
          tooltip: t("Voltar ao início"),
          onPressed: _operacaoEmCurso || _aCarregar
              ? null
              : widget.onVoltarInicio,
          icon: IconeApp(
            color: Theme.of(context).colorScheme.primary,
            size: 30,
          ),
        ),
        title: const Text(
          'O Meu Pendura',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (widget.onConta != null)
            IconButton(
              key: const ValueKey('abrirContaGaragem'),
              tooltip: widget.perfilConta == null
                  ? t("Entrar ou criar conta")
                  : t("A minha conta"),
              onPressed: _operacaoEmCurso || _aCarregar ? null : widget.onConta,
              icon: const Icon(Icons.person_outline),
            ),
          IconButton(
            key: const ValueKey('notificacoes'),
            tooltip: t("Notificações"),
            onPressed:
                _operacaoEmCurso || _aCarregar || widget.notificacoes == null
                ? null
                : _abrirNotificacoes,
            icon: const Icon(Icons.notifications_outlined),
          ),
          IconButton(
            key: const ValueKey('abrirCopiasSeguranca'),
            tooltip: t("Cópia de segurança"),
            onPressed: _operacaoEmCurso || _aCarregar
                ? null
                : _abrirCopiasSeguranca,
            icon: const Icon(Icons.backup_outlined),
          ),
          IconButton(
            key: const ValueKey('personalizarAspeto'),
            tooltip: t("Personalizar aspeto"),
            onPressed: _operacaoEmCurso || widget.onPersonalizar == null
                ? null
                : _personalizarAspeto,
            icon: const Icon(Icons.palette_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(child: conteudo),
      floatingActionButton: BotaoApoio(
        envio: widget.envioApoio,
        lerInformacoes: widget.lerInformacoesApp,
        ativo: !_operacaoEmCurso && !_aCarregar,
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: Border(
            top: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
        ),
        child: SafeArea(
          minimum: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _aCarregar ||
                          _erroCarregamento != null ||
                          _operacaoEmCurso
                      ? null
                      : () => _abrirFormulario(),
                  icon: const Icon(Icons.add),
                  label: Text(t("Adicionar veículo")),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VeiculoDialog extends StatefulWidget {
  const _VeiculoDialog({
    required this.onGuardar,
    required this.fotos,
    required this.escolherFoto,
    this.veiculoInicial,
    this.destacarFoto = false,
  });

  final Veiculo? veiculoInicial;
  final Future<void> Function(Veiculo) onGuardar;
  final ArmazenamentoFotos fotos;
  final EscolherFotografia escolherFoto;
  final bool destacarFoto;

  @override
  State<_VeiculoDialog> createState() => _VeiculoDialogState();
}

class _VeiculoDialogState extends State<_VeiculoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _fotoKey = GlobalKey();
  String _nome = '';
  String _matricula = '';
  String _numeroIdentificacao = '';
  TipoVeiculo? _tipo;
  DateTime? _dataSeguro;
  DateTime? _dataInspecao;
  bool _aGuardar = false;
  bool _aEscolherFoto = false;
  EdicaoFotografia? _edicaoFoto;
  bool get _ocupado => _aGuardar || _aEscolherFoto;
  String? _erroGravacao;

  @override
  void initState() {
    super.initState();
    _tipo = widget.veiculoInicial?.tipo;
    _dataSeguro = widget.veiculoInicial?.seguroAte;
    _dataInspecao = widget.veiculoInicial?.proximaInspecao;
    if (widget.destacarFoto) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final contexto = _fotoKey.currentContext;
        if (mounted && contexto != null) Scrollable.ensureVisible(contexto);
      });
    }
  }

  Future<void> _guardar() async {
    if (_ocupado) {
      return;
    }

    final formulario = _formKey.currentState!;

    if (!formulario.validate()) {
      return;
    }

    formulario.save();
    setState(() {
      _aGuardar = true;
      _erroGravacao = null;
    });

    String? fotoCriada;
    var confirmado = false;
    try {
      final edicao = _edicaoFoto;
      if (edicao?.bytes case final bytes?) {
        fotoCriada = await widget.fotos.guardar(bytes);
      }
      await widget.onGuardar(
        Veiculo(
          nome: _nome,
          matricula: _matricula,
          tipo: _tipo,
          numeroIdentificacao: _numeroIdentificacao,
          seguroAte: _dataSeguro,
          proximaInspecao: _dataInspecao,
          fotoId: edicao == null
              ? widget.veiculoInicial?.fotoId ?? ''
              : fotoCriada ?? '',
          revisoes: widget.veiculoInicial?.revisoes ?? const [],
          manutencoes: widget.veiculoInicial?.manutencoes ?? const [],
          utilizacao:
              widget.veiculoInicial?.utilizacao ?? const UtilizacaoVeiculo(),
          despesas: widget.veiculoInicial?.despesas ?? const [],
          documentos: widget.veiculoInicial?.documentos ?? const [],
          abastecimentos: widget.veiculoInicial?.abastecimentos ?? const [],
        ),
      );
      confirmado = true;
      if (edicao?.usouRecuperada == true) {
        try {
          await widget.fotos.eliminarRecuperada();
        } catch (_) {}
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (_) {
      if (!confirmado && fotoCriada != null) {
        await eliminarFotoSemInterromper(widget.fotos, fotoCriada);
      }
      if (mounted) {
        setState(() {
          _erroGravacao = t(
            "Não foi possível guardar o veículo. Tenta novamente.",
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _aGuardar = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final rotuloIdentificacao =
        _tipo?.rotuloIdentificacao ?? t(rotuloIdentificacaoPadrao);
    final rotuloRegisto = _tipo?.rotuloRegisto ?? t("Matrícula");

    return PopScope(
      canPop: !_ocupado,
      child: AlertDialog(
        title: Text(
          widget.veiculoInicial == null
              ? t("Adicionar veículo")
              : t("Editar veículo"),
        ),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                EditorFotografiaVeiculo(
                  key: _fotoKey,
                  fotoIdInicial: widget.veiculoInicial?.fotoId ?? '',
                  fotos: widget.fotos,
                  escolherFoto: widget.escolherFoto,
                  enabled: !_ocupado,
                  onChanged: (edicao) => setState(() => _edicaoFoto = edicao),
                  onOcupado: (ocupado) {
                    if (mounted) setState(() => _aEscolherFoto = ocupado);
                  },
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<TipoVeiculo>(
                  key: const ValueKey('tipoVeiculo'),
                  initialValue: _tipo,
                  isExpanded: true,
                  itemHeight: null,
                  decoration: InputDecoration(
                    labelText: t("Tipo de veículo (opcional)"),
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  hint: Text(t("Por definir")),
                  selectedItemBuilder: (_) => [
                    Text(
                      t("Por definir"),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    for (final tipo in TipoVeiculo.values)
                      Text(
                        tipo.rotulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                  items: [
                    DropdownMenuItem<TipoVeiculo>(
                      value: null,
                      child: Text(t("Por definir")),
                    ),
                    for (final tipo in TipoVeiculo.values)
                      DropdownMenuItem(value: tipo, child: Text(tipo.rotulo)),
                  ],
                  onChanged: _ocupado
                      ? null
                      : (tipo) {
                          setState(() {
                            _tipo = tipo;
                          });
                        },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: widget.veiculoInicial?.nome ?? '',
                  enabled: !_ocupado,
                  autofocus: !widget.destacarFoto,
                  decoration: InputDecoration(
                    labelText: t("Marca e modelo"),
                    hintText: t("Ex.: BMW 318d"),
                    prefixIcon: IconeApp(),
                  ),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  validator: (valor) {
                    if (valor == null || valor.trim().isEmpty) {
                      return t("Preenche a marca e o modelo.");
                    }
                    return null;
                  },
                  onSaved: (valor) {
                    _nome = (valor ?? '').trim();
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  initialValue: widget.veiculoInicial?.matricula ?? '',
                  enabled: !_ocupado,
                  decoration: InputDecoration(
                    labelText: t("{p0} (opcional)", [rotuloRegisto]),
                    hintText: rotuloRegisto == 'Matrícula'
                        ? t("Ex.: AA-00-BB")
                        : null,
                    prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  ),
                  autocorrect: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.next,
                  onSaved: (valor) {
                    _matricula = (valor ?? '').trim().toUpperCase();
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const ValueKey('numeroIdentificacao'),
                  initialValue:
                      widget.veiculoInicial?.numeroIdentificacao ?? '',
                  enabled: !_ocupado,
                  decoration: InputDecoration(
                    labelText: t("{p0} (opcional)", [rotuloIdentificacao]),
                    prefixIcon: const Icon(Icons.fingerprint_outlined),
                  ),
                  autocorrect: false,
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  onSaved: (valor) {
                    _numeroIdentificacao = (valor ?? '').trim();
                  },
                  onFieldSubmitted: (_) => _guardar(),
                ),
                const SizedBox(height: 16),
                CampoData(
                  titulo: t("Validade do seguro"),
                  valor: _dataSeguro,
                  enabled: !_ocupado,
                  onChanged: (data) {
                    setState(() {
                      _dataSeguro = data;
                    });
                  },
                ),
                const SizedBox(height: 12),
                CampoData(
                  titulo: t("Próxima inspeção"),
                  valor: _dataInspecao,
                  enabled: !_ocupado,
                  onChanged: (data) {
                    setState(() {
                      _dataInspecao = data;
                    });
                  },
                ),
                if (_erroGravacao != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _erroGravacao!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: _ocupado ? null : () => Navigator.of(context).pop(),
            child: Text(t("Cancelar")),
          ),
          FilledButton(
            onPressed: _ocupado ? null : _guardar,
            child: Text(_aGuardar ? t("A guardar…") : t("Guardar")),
          ),
        ],
      ),
    );
  }
}
