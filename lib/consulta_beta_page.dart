import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'acesso_beta.dart';
import 'campo_data.dart';
import 'garagem_storage.dart';

/// Via de recuperação: não constrói formulários nem disponibiliza restauros.
class ConsultaBetaPage extends StatefulWidget {
  const ConsultaBetaPage({
    super.key,
    required this.armazenamento,
    required this.mensagem,
    required this.relatorio,
    required this.copias,
    this.verificando = false,
    this.onVerificar,
    this.onConta,
    this.botaoApoio,
    this.convidado = false,
  });
  final GaragemStorage armazenamento;
  final String mensagem;
  final bool verificando;
  final Future<void> Function()? onVerificar;
  final VoidCallback? onConta;
  final Widget? botaoApoio;
  final bool convidado;
  final Widget Function(Veiculo) relatorio;
  final Widget Function(List<Veiculo>) copias;

  @override
  State<ConsultaBetaPage> createState() => _ConsultaBetaPageState();
}

class _ConsultaBetaPageState extends State<ConsultaBetaPage> {
  late Future<List<Veiculo>> _leitura;
  @override
  void initState() {
    super.initState();
    _leitura = widget.armazenamento.carregar();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.convidado
            ? t("Dados anteriores")
            : t("A tua garagem · Consulta"),
      ),
      actions: [
        if (widget.onConta != null)
          IconButton(
            tooltip: t("A minha conta"),
            onPressed: widget.onConta,
            icon: const Icon(Icons.person_outline),
          ),
        ?widget.botaoApoio,
      ],
    ),
    body: SafeArea(
      child: FutureBuilder<List<Veiculo>>(
        future: _leitura,
        builder: (context, resultado) => ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Semantics(liveRegion: true, child: Text(widget.mensagem)),
            const SizedBox(height: 12),
            Text(t(mensagemConsultaBeta)),
            if (widget.verificando) const LinearProgressIndicator(),
            if (widget.onVerificar != null)
              TextButton.icon(
                key: const ValueKey('verificarAcessoBeta'),
                onPressed: widget.verificando ? null : widget.onVerificar,
                icon: const Icon(Icons.refresh),
                label: Text(t("Verificar acesso online")),
              ),
            if (resultado.hasError) ...[
              Text(
                t(
                  "Não foi possível ler a garagem. Os dados não foram alterados.",
                ),
              ),
              TextButton(
                onPressed: () => setState(() {
                  _leitura = widget.armazenamento.carregar();
                }),
                child: Text(t("Tentar ler novamente")),
              ),
            ] else if (!resultado.hasData)
              const Center(child: CircularProgressIndicator())
            else ...[
              const SizedBox(height: 16),
              if (resultado.data!.isEmpty)
                Text(t("Não há veículos guardados neste perfil.")),
              for (final v in resultado.data!)
                Card(
                  child: ListTile(
                    title: Text(v.nome),
                    subtitle: Text(
                      [
                        if (v.matricula.isNotEmpty) v.matricula,
                        if (v.proximaInspecao != null)
                          'Inspeção: ${formatarData(v.proximaInspecao!)}',
                        if (v.seguroAte != null)
                          'Seguro: ${formatarData(v.seguroAte!)}',
                      ].join('\n'),
                    ),
                    trailing: const Icon(Icons.description_outlined),
                    onTap: () => Navigator.of(context).push<void>(
                      MaterialPageRoute(builder: (_) => widget.relatorio(v)),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const ValueKey('exportarDadosBeta'),
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => widget.copias(resultado.data!),
                  ),
                ),
                icon: const Icon(Icons.download_outlined),
                label: Text(t("Exportar dados e anexos")),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}
