import 'regiao_app.dart';
import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'foto_veiculo.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'inspecao.dart';
import 'manutencao_planeada.dart';
import 'resumo_ficha_veiculo.dart';
import 'revisao.dart';
import 'tipo_veiculo.dart';
import 'utilizacao_veiculo.dart';
import 'icone_app.dart';

enum AcaoFichaVeiculo {
  editar,
  fotografia,
  leitura,
  manutencoes,
  historico,
  despesas,
  abastecimentos,
  documentos,
  relatorio,
  calendario,
  recalls,
  centros,
}

class FichaVeiculoPage extends StatefulWidget {
  const FichaVeiculoPage({
    super.key,
    required this.veiculo,
    required this.onAcao,
    this.fotos = const FotosLocais(),
    this.agora,
    this.diasAvisoManutencao = 7,
  });

  final Veiculo veiculo;
  final Future<Veiculo> Function(AcaoFichaVeiculo) onAcao;
  final ArmazenamentoFotos fotos;
  final DateTime Function()? agora;
  final int diasAvisoManutencao;

  @override
  State<FichaVeiculoPage> createState() => _FichaVeiculoPageState();
}

class _FichaVeiculoPageState extends State<FichaVeiculoPage>
    with WidgetsBindingObserver {
  late Veiculo _veiculo;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    _veiculo = widget.veiculo;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
    }
  }

  Future<void> _executar(AcaoFichaVeiculo acao) async {
    if (_ocupado) {
      return;
    }
    setState(() => _ocupado = true);
    try {
      final atualizado = await widget.onAcao(acao);
      if (mounted) {
        setState(() => _veiculo = atualizado);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t("Não foi possível abrir esta opção. Tenta novamente."),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  Widget _cabecalho(BuildContext context) {
    final tema = Theme.of(context);
    final cores = ColorScheme.fromSeed(
      seedColor: tema.colorScheme.primary,
      brightness: Brightness.dark,
    );
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Stack(
        children: [
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    cores.primaryContainer,
                    cores.surfaceContainerLowest,
                  ],
                ),
              ),
            ),
          ),
          if (_veiculo.fotoId.isNotEmpty) ...[
            Positioned.fill(
              child: IgnorePointer(
                child: FotoGuardadaVeiculo(
                  fotoId: _veiculo.fotoId,
                  fotos: widget.fotos,
                  fundo: true,
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x55050D15), Color(0xE6050D15)],
                    ),
                  ),
                ),
              ),
            ),
          ],
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 240),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _veiculo.tipo == null
                      ? const IconeApp(color: Colors.white, size: 36)
                      : Icon(
                          _veiculo.tipo!.icone,
                          color: Colors.white,
                          size: 36,
                        ),
                  const SizedBox(height: 24),
                  Text(
                    _veiculo.nome,
                    key: const ValueKey('fichaNome'),
                    style: tema.textTheme.headlineMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      if (_veiculo.matricula.isNotEmpty)
                        Text(
                          _veiculo.matricula,
                          style: tema.textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            letterSpacing: 1,
                          ),
                        ),
                      Text(
                        _veiculo.tipo?.rotulo ?? t("Tipo por definir"),
                        style: tema.textTheme.bodyMedium?.copyWith(
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    key: const ValueKey('fichaFotografia'),
                    onPressed: _ocupado
                        ? null
                        : () => _executar(AcaoFichaVeiculo.fotografia),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: const Color(0xB3050D15),
                      side: const BorderSide(color: Colors.white54),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined),
                    label: Text(
                      _veiculo.fotoId.isEmpty
                          ? t("Adicionar fotografia")
                          : t("Alterar fotografia"),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _secao(String titulo, List<Widget> conteudo) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titulo, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          ...conteudo,
        ],
      ),
    ),
  );

  Widget _utilizacao() {
    final leitura = _veiculo.utilizacao;
    final km = leitura.quilometros, horas = leitura.horas;
    return _secao(t("Utilização"), [
      if (km == null && horas == null)
        Text(t("Ainda não há uma leitura registada.")),
      if (km != null) ...[
        Text(
          '${formatarKmUtilizacao(km)} $simboloDistanciaApp',
          key: const ValueKey('fichaQuilometros'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (leitura.quilometrosEm != null)
          Text(t("Registados em {p0}", [formatarData(leitura.quilometrosEm!)])),
      ],
      if (km != null && horas != null) const SizedBox(height: 12),
      if (horas != null) ...[
        Text(
          '${formatarHorasUtilizacao(horas)} h',
          key: const ValueKey('fichaHoras'),
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        if (leitura.horasEm != null)
          Text(t("Registadas em {p0}", [formatarData(leitura.horasEm!)])),
      ],
      const SizedBox(height: 12),
      OutlinedButton.icon(
        key: const ValueKey('fichaAtualizarLeitura'),
        onPressed: _ocupado ? null : () => _executar(AcaoFichaVeiculo.leitura),
        icon: const Icon(Icons.speed_outlined),
        label: Text(t("Atualizar leitura")),
      ),
    ]);
  }

  Widget _grelha(List<Widget> itens) => LayoutBuilder(
    builder: (context, limites) {
      final duasColunas =
          limites.maxWidth >= 620 &&
          MediaQuery.textScalerOf(context).scale(14) < 21;
      final largura = duasColunas
          ? (limites.maxWidth - 16) / 2
          : limites.maxWidth;
      return Wrap(
        spacing: 16,
        runSpacing: 16,
        children: [
          for (final item in itens) SizedBox(width: largura, child: item),
        ],
      );
    },
  );

  Widget _prazo(PrazoFichaVeiculo prazo) {
    final seguro = prazo.tipo == TipoPrazoFicha.seguro;
    final dias = prazo.dias;
    final cores = Theme.of(context).colorScheme;
    final descricao = dias == null
        ? t("Define a data nos dados do veículo.")
        : dias < 0
        ? t("Prazo ultrapassado há {p0} {p1}", [
            -dias,
            dias == -1 ? 'dia' : 'dias',
          ])
        : dias == 0
        ? t("Hoje")
        : dias == 1
        ? t("Amanhã")
        : t("Faltam {p0} dias", [dias]);
    return Card(
      key: ValueKey('fichaPrazo-${prazo.tipo.name}'),
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _ocupado ? null : () => _executar(AcaoFichaVeiculo.editar),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                seguro ? Icons.shield_outlined : Icons.event_outlined,
                color: dias != null && dias <= 0 ? cores.error : cores.primary,
              ),
              const SizedBox(height: 10),
              Text(
                seguro ? t("Seguro") : t("Inspeção"),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                prazo.data == null
                    ? t("Por definir")
                    : formatarData(prazo.data!),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 6),
              Text(
                descricao,
                style: dias != null && dias < 0
                    ? TextStyle(color: cores.error)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _atalho({
    required AcaoFichaVeiculo acao,
    required String chave,
    required IconData icone,
    required String titulo,
    required String valor,
    required String detalhe,
    Key? chaveValor,
  }) => Card(
    margin: EdgeInsets.zero,
    child: InkWell(
      key: ValueKey(chave),
      onTap: _ocupado ? null : () => _executar(acao),
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icone, color: Theme.of(context).colorScheme.primary),
                const Spacer(),
                const Icon(Icons.chevron_right),
              ],
            ),
            const SizedBox(height: 12),
            Text(titulo, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              valor,
              key: chaveValor,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 6),
            Text(detalhe),
          ],
        ),
      ),
    ),
  );

  Widget _manutencoes(ResumoFichaVeiculo resumo) => _secao(
    t("Manutenções em destaque"),
    [
      for (final manutencao in resumo.manutencoes.take(2))
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                manutencao.plano.titulo,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                manutencao.avaliacao.rotulo,
                style: TextStyle(
                  color: manutencao.avaliacao.estado == EstadoManutencao.vencida
                      ? Theme.of(context).colorScheme.error
                      : Theme.of(context).colorScheme.primary,
                ),
              ),
              if (manutencao.plano.data != null)
                Text(t("Data · {p0}", [formatarData(manutencao.plano.data!)])),
              if (manutencao.plano.quilometros case final km?)
                Text(
                  t("Limite · {p0} {p1}", [
                    formatarKmUtilizacao(km),
                    simboloDistanciaApp,
                  ]),
                ),
              if (manutencao.plano.horas case final horas?)
                Text(t("Limite · {p0} h", [formatarHorasUtilizacao(horas)])),
              if (manutencao.avaliacao.leituraEmFalta)
                Text(t("Atualiza a leitura para avaliar a utilização.")),
            ],
          ),
        ),
      TextButton.icon(
        key: const ValueKey('fichaVerPlano'),
        onPressed: _ocupado
            ? null
            : () => _executar(AcaoFichaVeiculo.manutencoes),
        icon: const Icon(Icons.event_note_outlined),
        label: Text(t("Ver plano")),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final hoje = widget.agora?.call() ?? DateTime.now();
    final resumo = ResumoFichaVeiculo.calcular(
      _veiculo,
      hoje,
      diasAvisoManutencao: widget.diasAvisoManutencao,
    );
    final tema = Theme.of(context);
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(
          title: Text(t("Ficha do veículo")),
          actions: [
            IconButton(
              key: const ValueKey('fichaEditar'),
              tooltip: t("Editar veículo"),
              onPressed: _ocupado
                  ? null
                  : () => _executar(AcaoFichaVeiculo.editar),
              icon: const Icon(Icons.edit_outlined),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: ListView(
                key: const ValueKey('listaFichaVeiculo'),
                padding: const EdgeInsets.all(20),
                children: [
                  _cabecalho(context),
                  const SizedBox(height: 20),
                  if (_veiculo.numeroIdentificacao.isNotEmpty) ...[
                    _secao(
                      _veiculo.tipo?.rotuloIdentificacao ??
                          t(rotuloIdentificacaoPadrao),
                      [SelectableText(_veiculo.numeroIdentificacao)],
                    ),
                    const SizedBox(height: 20),
                  ],
                  _utilizacao(),
                  const SizedBox(height: 24),
                  Text(t("Próximos prazos"), style: tema.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _grelha([for (final prazo in resumo.prazos) _prazo(prazo)]),
                  const SizedBox(height: 24),
                  Text(
                    t("Tudo sobre o veículo"),
                    style: tema.textTheme.titleLarge,
                  ),
                  const SizedBox(height: 12),
                  _grelha([
                    _atalho(
                      acao: AcaoFichaVeiculo.manutencoes,
                      chave: 'fichaManutencoes',
                      icone: Icons.build_circle_outlined,
                      titulo: t("Plano de manutenção"),
                      valor:
                          '${_veiculo.manutencoes.length} ${_veiculo.manutencoes.length == 1 ? 'planeada' : 'planeadas'}',
                      detalhe: t(
                        "Próximas intervenções por data, distância ou horas.",
                      ),
                    ),
                    _atalho(
                      acao: AcaoFichaVeiculo.historico,
                      chave: 'fichaHistorico',
                      icone: Icons.history,
                      titulo: t("Histórico de intervenções"),
                      valor:
                          '${_veiculo.revisoes.length} ${_veiculo.revisoes.length == 1 ? t("intervenção") : t("intervenções")}',
                      detalhe: t("Trabalhos realizados, materiais e faturas."),
                    ),
                    _atalho(
                      acao: AcaoFichaVeiculo.despesas,
                      chave: 'fichaDespesas',
                      icone: Icons.receipt_long_outlined,
                      titulo: t("Despesas de {p0}", [resumo.ano]),
                      valor: formatarValorRevisao(
                        resumo.despesas.totalCentimos,
                      ),
                      chaveValor: const ValueKey('fichaTotalDespesas'),
                      detalhe: resumo.intervencoesSemValor == 0
                          ? t(
                              "Intervenções, energia e despesas adicionais com valor registado.",
                            )
                          : '${resumo.intervencoesSemValor} ${resumo.intervencoesSemValor == 1 ? t("intervenção sem valor neste ano") : t("intervenções sem valor neste ano")}.',
                    ),
                    _atalho(
                      acao: AcaoFichaVeiculo.abastecimentos,
                      chave: 'fichaAbastecimentos',
                      icone: Icons.local_gas_station_outlined,
                      titulo: t("Abastecimentos e carregamentos"),
                      valor: t("{p0} registos", [
                        _veiculo.abastecimentos.length +
                            _veiculo.despesasEnergiaPendentes.length,
                      ]),
                      detalhe: t(
                        "Litros, kWh, custos e consumos por distância ou horas.",
                      ),
                    ),
                    _atalho(
                      acao: AcaoFichaVeiculo.documentos,
                      chave: 'fichaDocumentos',
                      icone: Icons.folder_outlined,
                      titulo: t("Pasta de documentos"),
                      valor:
                          '${_veiculo.documentos.length} ${_veiculo.documentos.length == 1 ? 'documento' : 'documentos'}',
                      detalhe: t("Apólices, comprovativos e outros ficheiros."),
                    ),
                  ]),
                  if (resumo.manutencoes.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    _manutencoes(resumo),
                  ],
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    key: const ValueKey('fichaRelatorio'),
                    onPressed: _ocupado
                        ? null
                        : () => _executar(AcaoFichaVeiculo.relatorio),
                    icon: const Icon(Icons.picture_as_pdf_outlined),
                    label: Text(t("Relatório PDF")),
                  ),
                  const SizedBox(height: 20),
                  _secao(t("Serviços e lembretes"), [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey('fichaCalendario'),
                          onPressed: _ocupado
                              ? null
                              : () => _executar(AcaoFichaVeiculo.calendario),
                          icon: const Icon(Icons.calendar_month_outlined),
                          label: Text(t("Calendário")),
                        ),
                        OutlinedButton.icon(
                          key: const ValueKey('fichaRecalls'),
                          onPressed: _ocupado
                              ? null
                              : () => _executar(AcaoFichaVeiculo.recalls),
                          icon: const Icon(Icons.manage_search),
                          label: Text(t("Consultar recalls")),
                        ),
                        if (permitePesquisaCentros(_veiculo.tipo))
                          OutlinedButton.icon(
                            key: const ValueKey('fichaCentros'),
                            onPressed: _ocupado
                                ? null
                                : () => _executar(AcaoFichaVeiculo.centros),
                            icon: const Icon(Icons.location_on_outlined),
                            label: Text(t("Centros de inspeção")),
                          ),
                      ],
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
