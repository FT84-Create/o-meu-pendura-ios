import 'idiomas_app.dart';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'centros_proximos.dart';
import 'dados_centros_inspecao.dart';
import 'garagem_storage.dart';
import 'inspecao.dart';

Future<bool> abrirPaginaInspecao(Uri endereco) {
  return launchUrl(
    endereco,
    mode: LaunchMode.externalApplication,
    webOnlyWindowName: '_blank',
  );
}

class SugestaoInspecao extends StatelessWidget {
  const SugestaoInspecao({
    super.key,
    required this.veiculo,
    required this.aviso,
    this.onProcurar,
    this.onEditar,
  });

  final Veiculo veiculo;
  final AvisoInspecao aviso;
  final VoidCallback? onProcurar;
  final VoidCallback? onEditar;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    final corFundo = aviso.dias < 0
        ? cores.errorContainer
        : cores.primaryContainer;
    final corTexto = aviso.dias < 0
        ? cores.onErrorContainer
        : cores.onPrimaryContainer;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: corFundo,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.event_available_outlined, color: corTexto),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  aviso.mensagem,
                  style: TextStyle(
                    color: corTexto,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          if (permitePesquisaCentros(veiculo.tipo)) ...[
            const SizedBox(height: 8),
            Text(
              t("Queres marcar a inspeção num centro próximo?"),
              style: TextStyle(color: corTexto),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: onProcurar,
              icon: const Icon(Icons.location_on_outlined),
              label: Text(t("Procurar centros próximos")),
            ),
          ] else if (veiculo.tipo == null) ...[
            const SizedBox(height: 8),
            Text(
              t("Define o tipo de veículo para procurar um centro adequado."),
              style: TextStyle(color: corTexto),
            ),
            TextButton(
              onPressed: onEditar,
              child: Text(t("Definir tipo de veículo")),
            ),
          ],
        ],
      ),
    );
  }
}

class CentrosInspecaoDialog extends StatefulWidget {
  const CentrosInspecaoDialog({
    super.key,
    required this.nomeVeiculo,
    this.abrirPagina = abrirPaginaInspecao,
    this.pesquisarCodigoPostal = pesquisarCentrosPorCodigoPostal,
  });

  final String nomeVeiculo;
  final Future<bool> Function(Uri) abrirPagina;
  final Future<ResultadoCentrosProximos> Function(String) pesquisarCodigoPostal;

  @override
  State<CentrosInspecaoDialog> createState() => _CentrosInspecaoDialogState();
}

class _CentrosInspecaoDialogState extends State<CentrosInspecaoDialog> {
  final _localidade = TextEditingController();
  final _resultadoKey = GlobalKey();
  bool _aExecutar = false;
  bool _aPesquisar = false;
  ResultadoCentrosProximos? _resultado;
  String? _erro;
  String? _mensagem;
  Uri? _ultimoEndereco;

  bool get _ocupado => _aExecutar || _aPesquisar;

  @override
  void dispose() {
    _localidade.dispose();
    super.dispose();
  }

  Future<void> _abrir(Uri endereco) async {
    if (_ocupado) {
      return;
    }

    setState(() {
      _aExecutar = true;
      _erro = null;
      _mensagem = null;
      _ultimoEndereco = endereco;
    });

    try {
      // Mantém a abertura ligada diretamente ao clique, também no Chrome.
      final abriu = await widget.abrirPagina(endereco);
      if (!abriu) {
        throw StateError(t("Não foi possível abrir a pesquisa."));
      }
      if (mounted) {
        setState(() {
          _mensagem = t(
            "Na página aberta, escolhe um centro e contacta-o para combinar a marcação. Se a página não abriu, permite a abertura no navegador ou copia o endereço abaixo.",
          );
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível abrir a página. Tenta novamente ou copia o endereço abaixo para o navegador.",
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

  Future<void> _procurar() async {
    if (_ocupado) {
      return;
    }
    FocusScope.of(context).unfocus();

    final zona = _localidade.text.trim();
    if (!pareceCodigoPostal(zona)) {
      setState(() {
        _resultado = null;
      });
      await _abrir(criarPesquisaCentros(zona));
      return;
    }

    final codigo = normalizarCodigoPostal(zona);
    if (codigo == null) {
      setState(() {
        _erro = t("Introduz o código postal completo, por exemplo 1000-001.");
        _resultado = null;
        _mensagem = null;
      });
      return;
    }

    setState(() {
      _aPesquisar = true;
      _resultado = null;
      _erro = null;
      _mensagem = null;
      _ultimoEndereco = null;
    });
    try {
      final resultado = await widget.pesquisarCodigoPostal(codigo);
      if (mounted) {
        setState(() {
          _resultado = resultado;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final contexto = _resultadoKey.currentContext;
          if (mounted && contexto != null) {
            Scrollable.ensureVisible(
              contexto,
              duration: const Duration(milliseconds: 200),
            );
          }
        });
      }
    } on FalhaPesquisaCentros catch (erro) {
      if (mounted) {
        setState(() {
          _erro = erro.mensagem;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível procurar centros nesta zona. Tenta novamente ou usa a pesquisa no Google Maps.",
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _aPesquisar = false;
        });
      }
    }
  }

  Future<void> _copiarEndereco() async {
    final endereco = _ultimoEndereco;
    if (_ocupado || endereco == null) {
      return;
    }

    setState(() {
      _aExecutar = true;
      _erro = null;
      _mensagem = null;
    });

    try {
      await Clipboard.setData(ClipboardData(text: endereco.toString()));
      if (mounted) {
        setState(() {
          _mensagem = t("Endereço copiado.");
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _erro = t(
            "Não foi possível copiar. Seleciona o endereço e copia manualmente.",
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

  Widget _centroEncontrado(
    CentroProximo centro,
    ResultadoCentrosProximos resultado,
  ) {
    return Card(
      key: ValueKey('centro_${centro.id}'),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              centro.nome,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            Text(t("{p0} em linha reta", [centro.distanciaFormatada])),
            if (centro.morada.isNotEmpty) Text(centro.morada),
            if (centro.telefone.isNotEmpty) SelectableText(centro.telefone),
            Wrap(
              children: [
                TextButton.icon(
                  key: ValueKey('percurso_${centro.id}'),
                  onPressed: _ocupado
                      ? null
                      : () => _abrir(resultado.percursoPara(centro)),
                  icon: const Icon(Icons.directions_outlined),
                  label: Text(t("Ver percurso")),
                ),
                TextButton(
                  onPressed: _ocupado ? null : () => _abrir(centro.fichaNoMapa),
                  child: Text(t("Ver ficha no mapa")),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_aExecutar,
      child: AlertDialog(
        title: Text(t("Marcar inspeção")),
        scrollable: true,
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.nomeVeiculo,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Text(
                t(
                  "Serviço de Portugal. Com um código postal completo, consulta os centros desta lista por distância à zona indicada. Usa o contacto ou a ficha do centro para pedir a marcação. O centro confirma o dia e a hora.",
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const ValueKey('localidadeInspecao'),
                controller: _localidade,
                enabled: !_ocupado,
                maxLength: 120,
                decoration: InputDecoration(
                  labelText: t("Localidade ou código postal (opcional)"),
                  hintText: t("Ex.: 1000-001 ou Lisboa"),
                ),
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.search,
                onChanged: (_) {
                  setState(() {
                    _resultado = null;
                    _erro = null;
                    _mensagem = null;
                    _ultimoEndereco = null;
                  });
                },
                onSubmitted: (_) => _procurar(),
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  "O código postal usa um ponto aproximado da respetiva zona. As distâncias são em linha reta. Se indicares uma localidade ou deixares em branco, abre a pesquisa no Google Maps, que utiliza a localização disponível.",
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t(
                  "Confirma com o centro a disponibilidade para o teu veículo. Também podes consultar os centros na página do IMT.",
                ),
              ),
              TextButton.icon(
                key: const ValueKey('consultarCentrosImt'),
                onPressed: _ocupado
                    ? null
                    : () => _abrir(Uri.parse(enderecoCentrosImt)),
                icon: const Icon(Icons.open_in_new),
                label: Text(t("Consultar centros no IMT")),
              ),
              if (_aPesquisar) ...[
                const SizedBox(height: 12),
                Text(t("A localizar o código postal…")),
              ],
              if (_ocupado) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(),
              ],
              if (_resultado != null) ...[
                const Divider(),
                Text(
                  t("Referência · {p0} {p1}", [
                    _resultado!.codigoPostal,
                    _resultado!.localidade,
                  ]),
                  key: _resultadoKey,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  t(
                    "Até 10 centros desta lista, ordenados por distância em linha reta, num raio de 50 km. A distância por estrada pode ser diferente. A lista pode não incluir todos os centros. Confirma os dados e a disponibilidade com o centro.",
                  ),
                ),
                if (_resultado!.centros.isEmpty)
                  Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      t(
                        "Não existem centros nesta lista até 50 km dessa referência. Consulta o IMT ou pesquisa no Google Maps.",
                      ),
                    ),
                  ),
                for (final centro in _resultado!.centros)
                  _centroEncontrado(centro, _resultado!),
                Text(t("Lista atualizada em {p0}.", [dataAtualizacaoCentros])),
                TextButton(
                  onPressed: _ocupado
                      ? null
                      : () => _abrir(
                          Uri.parse('https://www.openstreetmap.org/copyright'),
                        ),
                  child: Text(t("© OpenStreetMap contributors · ODbL")),
                ),
                TextButton(
                  onPressed: _ocupado
                      ? null
                      : () => _abrir(Uri.parse('https://geoapi.pt/')),
                  child: Text(t("Localização postal · GEO API PT")),
                ),
              ],
              if (_mensagem != null) ...[
                const SizedBox(height: 12),
                Semantics(liveRegion: true, child: Text(_mensagem!)),
              ],
              if (_resultado != null || _erro != null)
                TextButton.icon(
                  key: const ValueKey('alternativaMapsInspecao'),
                  onPressed: _ocupado
                      ? null
                      : () => _abrir(criarPesquisaCentros(_localidade.text)),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(t("Pesquisar esta zona no Google Maps")),
                ),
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
              if (_ultimoEndereco != null) ...[
                const SizedBox(height: 12),
                SelectableText(_ultimoEndereco.toString()),
                TextButton.icon(
                  key: const ValueKey('copiarPesquisaInspecao'),
                  onPressed: _ocupado ? null : _copiarEndereco,
                  icon: const Icon(Icons.copy_outlined),
                  label: Text(t("Copiar endereço")),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: _aExecutar ? null : () => Navigator.of(context).pop(),
            child: Text(t("Fechar")),
          ),
          FilledButton.icon(
            key: const ValueKey('procurarCentrosInspecao'),
            onPressed: _ocupado ? null : _procurar,
            icon: const Icon(Icons.search),
            label: Text(t("Procurar centros")),
          ),
        ],
      ),
    );
  }
}
