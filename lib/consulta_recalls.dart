import 'idiomas_app.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'garagem_storage.dart';
import 'tipo_veiculo.dart';

const enderecoRecallsAcap = 'https://recall.motordata.pt/index';

Future<bool> abrirPaginaRecalls(Uri endereco) {
  return launchUrl(
    endereco,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}

class ConsultaRecallsDialog extends StatefulWidget {
  const ConsultaRecallsDialog({
    super.key,
    required this.veiculo,
    this.abrirPagina = abrirPaginaRecalls,
  });

  final Veiculo veiculo;
  final Future<bool> Function(Uri) abrirPagina;

  @override
  State<ConsultaRecallsDialog> createState() => _ConsultaRecallsDialogState();
}

class _ConsultaRecallsDialogState extends State<ConsultaRecallsDialog> {
  bool _aExecutar = false;
  String? _mensagem;
  String? _erro;

  bool get _consultaRodoviaria => switch (widget.veiculo.tipo) {
    TipoVeiculo.automovel ||
    TipoVeiculo.moto ||
    TipoVeiculo.atrelado ||
    TipoVeiculo.autocaravana ||
    TipoVeiculo.comercial => true,
    _ => false,
  };

  bool get _temIdentificacao =>
      widget.veiculo.numeroIdentificacao.trim().isNotEmpty ||
      widget.veiculo.matricula.trim().isNotEmpty;

  Future<void> _copiar(String valor, String mensagem) async {
    if (_aExecutar) {
      return;
    }

    setState(() {
      _aExecutar = true;
      _mensagem = null;
      _erro = null;
    });

    try {
      await Clipboard.setData(ClipboardData(text: valor.trim()));
      if (mounted) {
        setState(() {
          _mensagem = mensagem;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível copiar. Seleciona o texto e copia manualmente.",
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _aExecutar = false;
        });
      }
    }
  }

  Future<void> _abrirPortal() async {
    if (_aExecutar || !_consultaRodoviaria || !_temIdentificacao) {
      return;
    }

    setState(() {
      _aExecutar = true;
      _mensagem = null;
      _erro = null;
    });

    try {
      // A abertura é iniciada pelo clique, antes de qualquer outra espera.
      // O portal recebe o identificador quando o utilizador o cola no formulário.
      final abriu = await widget.abrirPagina(Uri.parse(enderecoRecallsAcap));
      if (!abriu) {
        throw StateError(t("Não foi possível abrir o portal."));
      }
      if (mounted) {
        setState(() {
          _mensagem = t(
            "Consulta o resultado no site da ACAP. Se o separador não abriu, permite a abertura no navegador ou copia o endereço abaixo.",
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível abrir o portal. Tenta novamente ou copia o endereço abaixo para o navegador.",
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _aExecutar = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final veiculo = widget.veiculo;
    final identificacao = veiculo.numeroIdentificacao.trim();
    final matricula = veiculo.matricula.trim();
    final rotuloIdentificacao =
        veiculo.tipo?.rotuloIdentificacao ?? t(rotuloIdentificacaoPadrao);
    final rotuloRegisto = veiculo.tipo?.rotuloRegisto ?? t("Matrícula");
    final podeConsultar = _consultaRodoviaria && _temIdentificacao;

    return PopScope(
      canPop: !_aExecutar,
      child: AlertDialog(
        title: Text(t("Consultar recalls")),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                veiculo.nome,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (veiculo.tipo == null)
                Text(
                  t(
                    "Define o tipo de veículo em Editar para escolher uma consulta adequada.",
                  ),
                )
              else if (!_consultaRodoviaria)
                Text(
                  t(
                    "Para o tipo {p0}, consulta as campanhas de recolha diretamente no fabricante ou num representante oficial.",
                    [veiculo.tipo!.rotulo],
                  ),
                )
              else ...[
                Text(t("Portugal · RECALL da ACAP")),
                const SizedBox(height: 8),
                Text(
                  t(
                    "Consulta para veículos rodoviários em Portugal. A cobertura depende da marca e do tipo de veículo.",
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _temIdentificacao
                      ? t(
                          "Copia o VIN ou a matrícula, abre o portal e cola o valor no respetivo campo. A pesquisa e o resultado são apresentados no site da ACAP.",
                        )
                      : t(
                          "Adiciona o VIN ou a matrícula em Editar para preparar a consulta.",
                        ),
                ),
                const SizedBox(height: 8),
                Text(
                  t(
                    "Se o veículo não aparecer, confirma com a marca. A informação pode ainda não estar disponível no portal.",
                  ),
                ),
              ],
              if (identificacao.isNotEmpty) ...[
                const SizedBox(height: 16),
                SelectableText('$rotuloIdentificacao · $identificacao'),
                TextButton.icon(
                  key: const ValueKey('copiarIdentificacaoRecall'),
                  onPressed: _aExecutar
                      ? null
                      : () =>
                            _copiar(identificacao, t("Identificação copiada.")),
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(t("Copiar identificação")),
                ),
              ],
              if (matricula.isNotEmpty) ...[
                const SizedBox(height: 12),
                SelectableText('$rotuloRegisto · $matricula'),
                TextButton.icon(
                  key: const ValueKey('copiarMatriculaRecall'),
                  onPressed: _aExecutar
                      ? null
                      : () => _copiar(
                          matricula,
                          rotuloRegisto == 'Matrícula'
                              ? t("Matrícula copiada.")
                              : t("Registo copiado."),
                        ),
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(t("Copiar {p0}", [rotuloRegisto.toLowerCase()])),
                ),
              ],
              if (podeConsultar) ...[
                const SizedBox(height: 12),
                const SelectableText(enderecoRecallsAcap),
                TextButton.icon(
                  key: const ValueKey('copiarEnderecoRecall'),
                  onPressed: _aExecutar
                      ? null
                      : () => _copiar(
                          enderecoRecallsAcap,
                          t("Endereço copiado."),
                        ),
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(t("Copiar endereço")),
                ),
              ],
              if (_aExecutar) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_mensagem != null) ...[
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(_mensagem!)),
              ],
              if (_erro != null) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    _erro!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _aExecutar
                ? null
                : () => Navigator.of(context).pop(false),
            child: Text(t("Fechar")),
          ),
          TextButton(
            onPressed: _aExecutar
                ? null
                : () => Navigator.of(context).pop(true),
            child: Text(t("Editar veículo")),
          ),
          if (podeConsultar)
            FilledButton.icon(
              key: const ValueKey('abrirPortalRecall'),
              onPressed: _aExecutar ? null : _abrirPortal,
              icon: const Icon(Icons.open_in_new),
              label: Text(t("Abrir portal da ACAP")),
            ),
        ],
      ),
    );
  }
}
