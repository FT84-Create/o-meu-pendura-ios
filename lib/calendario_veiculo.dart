import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'campo_data.dart';
import 'evento_calendario.dart';
import 'garagem_storage.dart';

List<EventoCalendario> eventosDoVeiculo(Veiculo veiculo) {
  final descricao = t(
    "Prazo guardado no O Meu Pendura para {p0}.{p1}\nConfirma os detalhes e os avisos no teu calendário.",
    [
      veiculo.nome,
      veiculo.matricula.isEmpty ? '' : '\nIdentificação: ${veiculo.matricula}.',
    ],
  );
  final eventos = <EventoCalendario>[
    if (veiculo.proximaInspecao case final data?)
      EventoCalendario(
        titulo: t("Inspeção · {p0}", [veiculo.nome]),
        data: data,
        descricao: t(
          "{p0}\nPrazo para realizar a inspeção indicado na garagem.",
          [descricao],
        ),
      ),
    if (veiculo.seguroAte case final data?)
      EventoCalendario(
        titulo: t("Seguro · {p0}", [veiculo.nome]),
        data: data,
        descricao: t("{p0}\nData de fim da validade do seguro.", [descricao]),
      ),
    for (final m in veiculo.manutencoes)
      if (m.data case final data?)
        EventoCalendario(
          titulo: '${m.titulo} · ${veiculo.nome}',
          data: data,
          descricao: t("{p0}\nManutenção planeada: {p1}.", [
            descricao,
            m.titulo,
          ]),
        ),
  ];
  eventos.sort((a, b) => a.data.compareTo(b.data));
  return eventos;
}

class CalendarioVeiculoPage extends StatefulWidget {
  const CalendarioVeiculoPage({
    super.key,
    required this.veiculo,
    required this.abrir,
  });
  final Veiculo veiculo;
  final AbrirEventoCalendario abrir;
  @override
  State<CalendarioVeiculoPage> createState() => _CalendarioVeiculoPageState();
}

class _CalendarioVeiculoPageState extends State<CalendarioVeiculoPage> {
  bool _ocupado = false;
  Future<void> _adicionar(
    EventoCalendario evento,
    DestinoCalendario destino,
  ) async {
    if (_ocupado) {
      return;
    }
    setState(() => _ocupado = true);
    String mensagem;
    try {
      final resultado = await widget.abrir(evento, destino);
      mensagem = switch (resultado) {
        ResultadoCalendario.aberto => t(
          "Calendário aberto. Escolhe o calendário e confirma o evento para o guardar.",
        ),
        ResultadoCalendario.guardado => t(
          "Evento guardado no calendário escolhido.",
        ),
        ResultadoCalendario.cancelado => t("Adição ao calendário cancelada."),
        ResultadoCalendario.indisponivel => t(
          "Não foi possível abrir um calendário. Experimenta a opção Google Calendário ou verifica as apps instaladas.",
        ),
      };
    } on FalhaCalendario catch (erro) {
      mensagem = erro.mensagem;
    } catch (_) {
      mensagem = t("Não foi possível abrir o calendário. Tenta novamente.");
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(mensagem)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final eventos = eventosDoVeiculo(widget.veiculo);
    return Scaffold(
      appBar: AppBar(title: Text(t("Adicionar ao calendário"))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.veiculo.nome,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(
              t(
                "Abre o evento, escolhe o calendário e confirma. No telemóvel podes usar os calendários das contas configuradas. A opção Google Calendário abre o site e pode pedir que inicies sessão.",
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(
                "Os prazos entram como eventos de dia inteiro. Confirma os avisos no calendário; as notificações da app continuam a seguir as definições do sino.",
              ),
            ),
            const SizedBox(height: 12),
            Text(
              t(
                "Se mudares a data na app, atualiza também o evento no calendário. Voltar a adicionar pode criar eventos repetidos.",
              ),
            ),
            const SizedBox(height: 20),
            if (widget.veiculo.manutencoes.any((m) => m.data == null))
              Padding(
                padding: EdgeInsets.only(bottom: 16),
                child: Text(
                  t(
                    "Os planos apenas por distância/horas são acompanhados na app. Acrescenta uma data ao plano para criar um evento no calendário.",
                  ),
                ),
              ),
            if (eventos.isEmpty)
              Text(
                t(
                  "Ainda não há prazos para adicionar. Define as datas de inspeção e seguro em Editar, ou planeia uma manutenção em Manutenções a realizar.",
                ),
              ),
            for (var i = 0; i < eventos.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          eventos[i].titulo,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          t("{p0} · Dia inteiro", [
                            formatarData(eventos[i].data),
                          ]),
                        ),
                        const SizedBox(height: 14),
                        FilledButton.icon(
                          key: ValueKey('calendario-evento-$i'),
                          onPressed: _ocupado
                              ? null
                              : () => _adicionar(
                                  eventos[i],
                                  DestinoCalendario.sistema,
                                ),
                          icon: const Icon(Icons.event_available_outlined),
                          label: Text(t("Adicionar ao calendário")),
                        ),
                        TextButton(
                          key: ValueKey('calendario-google-$i'),
                          onPressed: _ocupado
                              ? null
                              : () => _adicionar(
                                  eventos[i],
                                  DestinoCalendario.google,
                                ),
                          child: Text(t("Abrir no Google Calendário")),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
