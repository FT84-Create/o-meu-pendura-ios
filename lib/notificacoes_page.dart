import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'gestor_notificacoes.dart';
import 'planeador_avisos.dart';

class NotificacoesPage extends StatefulWidget {
  const NotificacoesPage({super.key, required this.gestor});
  final GestorNotificacoes gestor;
  @override
  State<NotificacoesPage> createState() => _NotificacoesPageState();
}

class _NotificacoesPageState extends State<NotificacoesPage> {
  late bool _ativas, _noDia;
  late int? _inspecao, _seguro, _manutencao;
  late TimeOfDay _hora;
  bool _ocupado = false;

  @override
  void initState() {
    super.initState();
    final p = widget.gestor.preferencias;
    _ativas = p.ativas;
    _noDia = p.noDia;
    _inspecao = p.diasInspecao;
    _seguro = p.diasSeguro;
    _manutencao = p.diasManutencao;
    _hora = TimeOfDay(hour: p.hora, minute: p.minuto);
    widget.gestor.addListener(_atualizar);
  }

  void _atualizar() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    widget.gestor.removeListener(_atualizar);
    super.dispose();
  }

  Future<void> _executar(Future<void> Function() acao, String mensagem) async {
    setState(() => _ocupado = true);
    try {
      await acao();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(mensagem)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                "Não foi possível concluir. Verifica as permissões e tenta novamente.",
              ),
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

  Widget _antecedencia(String titulo, int? atual, ValueChanged<int?> alterar) {
    final opcoes = {-1, 0, 1, 3, 7, 15, 30, 60, 90, ?atual}.toList()..sort();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<int>(
        key: ValueKey('antecedencia-$titulo-$atual'),
        initialValue: atual ?? -1,
        isExpanded: true,
        decoration: InputDecoration(labelText: titulo),
        items: [
          for (final dias in opcoes)
            DropdownMenuItem(
              value: dias,
              child: Text(
                dias == -1
                    ? t("Não avisar")
                    : dias == 0
                    ? t("No próprio dia")
                    : t("{p0} {p1} antes", [dias, dias == 1 ? 'dia' : 'dias']),
              ),
            ),
        ],
        onChanged: _ocupado
            ? null
            : (n) => setState(() => alterar(n == -1 ? null : n)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gestor;
    final servico = g.servico;
    final nativo = servico.backend.suportado;
    final texto = Theme.of(context).textTheme;
    final estado = nativo && g.erro != null
        ? t("Avisos por atualizar")
        : !nativo
        ? t("Configuração neste navegador")
        : !g.preferencias.ativas
        ? t("Notificações desativadas")
        : !servico.permitido
        ? t("Permissão necessária no telemóvel")
        : t("{p0} avisos agendados", [servico.agenda.avisos.length]);
    return Scaffold(
      appBar: AppBar(title: Text(t("Notificações"))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(estado, style: texto.titleLarge),
            const SizedBox(height: 10),
            Text(
              nativo
                  ? t(
                      "Recebe avisos mesmo sem abrir a app. O horário segue o fuso do telemóvel e pode variar ligeiramente consoante o sistema.",
                    )
                  : t(
                      "No Chrome podes configurar e consultar a agenda. Para receber avisos, ativa-os também na app instalada em Android ou iOS.",
                    ),
            ),
            if (g.erro != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  g.erro!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            const SizedBox(height: 16),
            SwitchListTile(
              key: const ValueKey('ativarNotificacoes'),
              contentPadding: EdgeInsets.zero,
              title: Text(t("Ativar notificações")),
              value: _ativas,
              onChanged: _ocupado || !g.carregadas
                  ? null
                  : (v) => setState(() => _ativas = v),
            ),
            const SizedBox(height: 16),
            _antecedencia(t("Inspeções"), _inspecao, (n) => _inspecao = n),
            _antecedencia(t("Seguros"), _seguro, (n) => _seguro = n),
            _antecedencia(
              t("Manutenções"),
              _manutencao,
              (n) => _manutencao = n,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(t("Avisar também no próprio dia")),
              value: _noDia,
              subtitle: Text(t("Apenas nas categorias com avisos ativados.")),
              onChanged: _ocupado ? null : (v) => setState(() => _noDia = v),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.schedule),
              label: Text(t("Hora dos avisos · {p0}", [_hora.format(context)])),
              onPressed: _ocupado
                  ? null
                  : () async {
                      final hora = await showTimePicker(
                        context: context,
                        initialTime: _hora,
                      );
                      if (mounted && hora != null) {
                        setState(() => _hora = hora);
                      }
                    },
            ),
            const SizedBox(height: 12),
            Text(
              t(
                "Os prazos de inspeção e seguro são os que guardaste em cada veículo. Define as próximas manutenções em “Manutenções a realizar”. Avisos cuja data e hora já passaram não são enviados.",
              ),
            ),
            const SizedBox(height: 22),
            Text(
              t(
                "Os avisos por distância/horas aparecem na app quando registas leituras. Para receber uma notificação agendada, define também uma data no plano de manutenção.",
              ),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('guardarNotificacoes'),
              icon: const Icon(Icons.save_outlined),
              label: Text(
                _ocupado
                    ? t("A guardar…")
                    : _ativas && nativo
                    ? t("Guardar e ativar")
                    : t("Guardar preferências"),
              ),
              onPressed: _ocupado || !g.carregadas
                  ? null
                  : () => _executar(
                      () => g.guardar(
                        PreferenciasAvisos(
                          ativas: _ativas,
                          noDia: _noDia,
                          diasInspecao: _inspecao,
                          diasSeguro: _seguro,
                          diasManutencao: _manutencao,
                          hora: _hora.hour,
                          minuto: _hora.minute,
                        ),
                      ),
                      t(
                        "Preferências guardadas. Consulta o estado dos avisos acima.",
                      ),
                    ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh),
              label: Text(t("Atualizar avisos")),
              onPressed: _ocupado
                  ? null
                  : () => _executar(
                      g.tentarNovamente,
                      t("Estado dos avisos atualizado."),
                    ),
            ),
            if (nativo)
              OutlinedButton.icon(
                icon: const Icon(Icons.notifications_active_outlined),
                label: Text(t("Testar aviso em 1 minuto")),
                onPressed:
                    _ocupado || !g.preferencias.ativas || !servico.permitido
                    ? null
                    : () => _executar(
                        () => servico.testar(),
                        t(
                          "Teste agendado. Podes fechar a app e aguardar. O sistema pode atrasar o aviso.",
                        ),
                      ),
              ),
            if (nativo && g.preferencias.ativas && !servico.permitido)
              Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  t(
                    "Se recusaste a permissão, permite notificações nas definições do telemóvel para O Meu Pendura e toca em “Atualizar avisos”.",
                  ),
                ),
              ),
            if (servico.agenda.adiados > 0)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  t(
                    "São agendados os próximos 60 avisos. Há {p0} avisos posteriores que serão atualizados na próxima abertura da app.",
                    [servico.agenda.adiados],
                  ),
                ),
              ),
            if (servico.agenda.avisos.isNotEmpty) ...[
              const SizedBox(height: 22),
              Text(
                nativo && servico.permitido && g.erro == null
                    ? t("Próximos avisos agendados")
                    : t("Pré-visualização da agenda"),
                style: texto.titleMedium,
              ),
              for (final a in servico.agenda.avisos.take(10))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(a.titulo),
                  subtitle: Text(
                    '${formatarData(a.instante)} · '
                    '${TimeOfDay.fromDateTime(a.instante).format(context)}',
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
