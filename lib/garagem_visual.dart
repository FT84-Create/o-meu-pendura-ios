import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'package:material_ui/material_ui.dart';

import 'manutencao_planeada.dart';
import 'utilizacao_veiculo.dart';

import 'campo_data.dart';
import 'centros_inspecao.dart';
import 'foto_veiculo.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'inspecao.dart';
import 'realce_cartao.dart';
import 'tipo_veiculo.dart';
import 'icone_app.dart';

class CabecalhoGaragem extends StatelessWidget {
  const CabecalhoGaragem({
    super.key,
    required this.totalVeiculos,
    required this.inspecoesAcompanhar,
  });

  final int totalVeiculos;
  final int inspecoesAcompanhar;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = ColorScheme.fromSeed(
      seedColor: tema.colorScheme.primary,
      brightness: Brightness.dark,
    );

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [cores.surfaceContainerHigh, cores.primaryContainer],
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: LayoutBuilder(
        builder: (context, limites) {
          return Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t("MENOS PREOCUPAÇÕES NO TEU CAMINHO"),
                      style: tema.textTheme.labelSmall?.copyWith(
                        color: cores.onSurface,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      t("Tudo o que te move."),
                      style: tema.textTheme.headlineMedium?.copyWith(
                        color: cores.onSurface,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.6,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      t("Os teus veículos e datas, num só lugar."),
                      style: tema.textTheme.bodyMedium?.copyWith(
                        color: cores.onSurface,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Resumo(
                          icone: IconeApp(size: 18, color: cores.primary),
                          texto: totalVeiculos == 1
                              ? t("1 veículo")
                              : t("{p0} veículos", [totalVeiculos]),
                          cores: cores,
                        ),
                        _Resumo(
                          icone: Icon(
                            Icons.event_note_outlined,
                            size: 18,
                            color: cores.primary,
                          ),
                          texto: inspecoesAcompanhar == 1
                              ? t("1 inspeção a acompanhar")
                              : t("{p0} inspeções a acompanhar", [
                                  inspecoesAcompanhar,
                                ]),
                          cores: cores,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (limites.maxWidth >= 650) ...[
                const SizedBox(width: 32),
                ExcludeSemantics(
                  child: SizedBox(
                    width: 154,
                    height: 154,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 136,
                          height: 136,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: cores.onSurface.withValues(alpha: 0.18),
                            ),
                          ),
                        ),
                        IconeApp(size: 92, color: cores.primary),
                        Positioned(
                          right: 0,
                          bottom: 6,
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: cores.primaryContainer,
                              border: Border.all(color: cores.primary),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Icon(
                              Icons.route_outlined,
                              color: cores.onPrimaryContainer,
                              size: 28,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Resumo extends StatelessWidget {
  const _Resumo({
    required this.icone,
    required this.texto,
    required this.cores,
  });
  final Widget icone;
  final String texto;
  final ColorScheme cores;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cores.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icone,
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              texto,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: cores.onSurface),
            ),
          ),
        ],
      ),
    );
  }
}

class GaragemVazia extends StatelessWidget {
  const GaragemVazia({super.key});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: cores.primaryContainer,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: IconeApp(size: 52, color: cores.onPrimaryContainer),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              t("A tua garagem está vazia"),
              textAlign: TextAlign.center,
              style: tema.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t(
                "Um carro, uma moto, um barco ou uma trotinete. Há espaço para tudo o que te acompanha.",
              ),
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyMedium?.copyWith(
                color: cores.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            ExcludeSemantics(
              child: Wrap(
                spacing: 20,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: [
                  for (final icone in [
                    Icons.directions_car_outlined,
                    Icons.two_wheeler,
                    Icons.electric_scooter,
                    Icons.directions_boat_outlined,
                  ])
                    Icon(icone, color: cores.primary, size: 28),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class CartaoVeiculo extends StatelessWidget {
  const CartaoVeiculo({
    super.key,
    required this.veiculo,
    required this.menu,
    this.fotos = const FotosLocais(),
    this.avisoInspecao,
    this.onProcurar,
    this.onEditar,
    this.onAbrir,
    this.onManutencoes,
    this.hoje,
    this.diasAvisoManutencao = 7,
  });

  final Veiculo veiculo;
  final Widget menu;
  final ArmazenamentoFotos fotos;
  final AvisoInspecao? avisoInspecao;
  final VoidCallback? onProcurar;
  final VoidCallback? onEditar;
  final VoidCallback? onAbrir;
  final VoidCallback? onManutencoes;
  final DateTime? hoje;
  final int diasAvisoManutencao;

  Widget _resumoManutencao(BuildContext context) {
    final estados = veiculo.manutencoes
        .map(
          (m) => avaliarManutencao(
            m,
            veiculo.utilizacao,
            hoje ?? DateTime.now(),
            diasAntecedencia: diasAvisoManutencao,
          ),
        )
        .toList();
    final vencidas = estados
        .where((a) => a.estado == EstadoManutencao.vencida)
        .length;
    final proximas = estados
        .where((a) => a.estado == EstadoManutencao.proxima)
        .length;
    final semLeitura = estados.where((a) => a.leituraEmFalta).length;
    final cores = Theme.of(context).colorScheme;
    final descricao = vencidas > 0
        ? '$vencidas ${vencidas == 1 ? t("intervenção com prazo atingido") : t("intervenções com prazo atingido")}'
        : proximas > 0
        ? '$proximas ${proximas == 1 ? t("intervenção a aproximar-se") : t("intervenções a aproximar-se")}'
        : semLeitura > 0
        ? t("Atualiza a leitura para avaliar a manutenção")
        : '${estados.length} ${estados.length == 1 ? t("intervenção planeada") : t("intervenções planeadas")}';
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: TextButton.icon(
        onPressed: onManutencoes,
        style: TextButton.styleFrom(
          alignment: Alignment.centerLeft,
          backgroundColor: vencidas > 0
              ? cores.errorContainer
              : cores.surfaceContainerHighest,
          foregroundColor: vencidas > 0
              ? cores.onErrorContainer
              : cores.onSurface,
          padding: const EdgeInsets.all(12),
        ),
        icon: Icon(
          vencidas > 0
              ? Icons.build_circle_outlined
              : Icons.event_note_outlined,
        ),
        label: Text(descricao),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return RealceCartao(
      child: veiculo.fotoId.isEmpty
          ? _construirCartao(context)
          : _construirComFotografia(context),
    );
  }

  Widget _construirComFotografia(BuildContext context) {
    final base = Theme.of(context);
    final coresFoto = ColorScheme.fromSeed(
      seedColor: base.colorScheme.primary,
      brightness: Brightness.dark,
    ).copyWith(onSurface: Colors.white, onSurfaceVariant: Colors.white);
    return Theme(
      data: base.copyWith(
        colorScheme: coresFoto,
        iconButtonTheme: IconButtonThemeData(
          style: (base.iconButtonTheme.style ?? const ButtonStyle()).merge(
            IconButton.styleFrom(
              foregroundColor: Colors.white,
              backgroundColor: const Color(0xB3050D15),
              disabledForegroundColor: Colors.white54,
              disabledBackgroundColor: const Color(0x73050D15),
              side: const BorderSide(color: Colors.white24),
              shape: const CircleBorder(),
            ),
          ),
        ),
        textTheme: base.textTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
        primaryTextTheme: base.primaryTextTheme.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      child: Builder(builder: _construirCartao),
    );
  }

  Widget _construirCartao(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    final rotuloId =
        veiculo.tipo?.rotuloIdentificacao ?? t(rotuloIdentificacaoPadrao);

    final conteudo = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ExcludeSemantics(
                    child: Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        color: cores.primaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: veiculo.tipo == null
                          ? IconeApp(color: cores.onPrimaryContainer, size: 28)
                          : Icon(
                              veiculo.tipo!.icone,
                              color: cores.onPrimaryContainer,
                              size: 28,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          veiculo.nome,
                          style: tema.textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (veiculo.matricula.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: cores.surfaceContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              veiculo.matricula,
                              style: tema.textTheme.labelLarge?.copyWith(
                                letterSpacing: 1,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  menu,
                ],
              ),
              const SizedBox(height: 16),
              Text(
                veiculo.tipo == null
                    ? t("Tipo por definir")
                    : t("Tipo · {p0}", [veiculo.tipo!.rotulo]),
                style: tema.textTheme.labelLarge?.copyWith(
                  color: veiculo.fotoId.isEmpty ? cores.primary : Colors.white,
                ),
              ),
              const Divider(),
              LayoutBuilder(
                builder: (context, limites) {
                  final duasColunas =
                      limites.maxWidth >= 380 &&
                      MediaQuery.textScalerOf(context).scale(14) < 20;
                  final largura = duasColunas
                      ? (limites.maxWidth - 16) / 2
                      : limites.maxWidth;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 14,
                    children: [
                      SizedBox(
                        width: largura,
                        child: _InformacaoVeiculo(
                          icone: Icons.shield_outlined,
                          texto: veiculo.seguroAte == null
                              ? t("Seguro por definir")
                              : t("Seguro até {p0}", [
                                  formatarData(veiculo.seguroAte!),
                                ]),
                          definido: veiculo.seguroAte != null,
                        ),
                      ),
                      SizedBox(
                        width: largura,
                        child: _InformacaoVeiculo(
                          icone: Icons.event_outlined,
                          texto: veiculo.proximaInspecao == null
                              ? t("Inspeção por definir")
                              : t("Inspeção em {p0}", [
                                  formatarData(veiculo.proximaInspecao!),
                                ]),
                          definido: veiculo.proximaInspecao != null,
                        ),
                      ),
                    ],
                  );
                },
              ),
              if (veiculo.numeroIdentificacao.isNotEmpty) ...[
                const SizedBox(height: 16),
                SelectableText(
                  '$rotuloId · ${veiculo.numeroIdentificacao}',
                  style: tema.textTheme.bodySmall?.copyWith(
                    color: cores.onSurfaceVariant,
                  ),
                ),
              ],
              if (veiculo.utilizacao.quilometros case final km?) ...[
                const SizedBox(height: 8),
                Text(
                  t("Última leitura · {p0} {p1}", [
                    formatarKmUtilizacao(km),
                    simboloDistanciaApp,
                  ]),
                  style: tema.textTheme.bodySmall,
                ),
              ],
              if (veiculo.utilizacao.horas case final horas?) ...[
                const SizedBox(height: 8),
                Text(
                  t("Última leitura · {p0} h", [
                    formatarHorasUtilizacao(horas),
                  ]),
                  style: tema.textTheme.bodySmall,
                ),
              ],
              if (veiculo.manutencoes.isNotEmpty) _resumoManutencao(context),
            ],
          ),
        ),
        if (onAbrir != null)
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Flexible(child: Text(t("Ver ficha"), textAlign: TextAlign.end)),
                SizedBox(width: 8),
                Icon(Icons.arrow_forward, size: 18),
              ],
            ),
          ),
        if (avisoInspecao != null)
          SugestaoInspecao(
            veiculo: veiculo,
            aviso: avisoInspecao!,
            onProcurar: onProcurar,
            onEditar: onEditar,
          ),
      ],
    );
    return Card(
      clipBehavior: Clip.antiAlias,
      color: veiculo.fotoId.isEmpty ? null : cores.surface,
      child: InkWell(
        onTap: onAbrir,
        borderRadius: BorderRadius.circular(24),
        child: veiculo.fotoId.isEmpty
            ? conteudo
            : Stack(
                children: [
                  Positioned.fill(
                    child: IgnorePointer(
                      child: FotoGuardadaVeiculo(
                        fotoId: veiculo.fotoId,
                        fotos: fotos,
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
                            colors: [
                              Color(0xA3050D15),
                              Color(0xB8050D15),
                              Color(0xD9050D15),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  conteudo,
                ],
              ),
      ),
    );
  }
}

class _InformacaoVeiculo extends StatelessWidget {
  const _InformacaoVeiculo({
    required this.icone,
    required this.texto,
    required this.definido,
  });
  final IconData icone;
  final String texto;
  final bool definido;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icone, size: 20, color: cores.onSurfaceVariant),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            texto,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: definido ? cores.onSurface : cores.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }
}
