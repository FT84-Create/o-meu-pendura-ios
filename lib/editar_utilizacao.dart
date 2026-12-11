import 'idiomas_app.dart';
import 'regiao_app.dart';

import 'package:material_ui/material_ui.dart';

import 'utilizacao_veiculo.dart';

class EditarUtilizacaoDialog extends StatefulWidget {
  const EditarUtilizacaoDialog({
    super.key,
    required this.utilizacao,
    required this.unidadeInicial,
    required this.onGuardar,
    this.agora,
  });
  final UtilizacaoVeiculo utilizacao;
  final UnidadeUtilizacao unidadeInicial;
  final Future<void> Function(UtilizacaoVeiculo) onGuardar;
  final DateTime Function()? agora;

  @override
  State<EditarUtilizacaoDialog> createState() => _EditarUtilizacaoDialogState();
}

class _EditarUtilizacaoDialogState extends State<EditarUtilizacaoDialog> {
  final _form = GlobalKey<FormState>();
  final _valor = TextEditingController();
  late UnidadeUtilizacao _unidade;
  bool _ocupado = false, _confirmarCorrecao = false;
  String? _erro;

  @override
  void initState() {
    super.initState();
    _unidade = widget.unidadeInicial;
    _preencher();
  }

  void _preencher() {
    final u = widget.utilizacao;
    _valor.text = _unidade == UnidadeUtilizacao.quilometros
        ? u.quilometros == null
              ? ''
              : textoDistanciaApp(u.quilometros!)
        : u.horas == null
        ? ''
        : formatarHorasUtilizacao(u.horas!);
    _confirmarCorrecao = false;
  }

  num? get _leitura => _unidade == UnidadeUtilizacao.quilometros
      ? lerDistanciaApp(_valor.text, anterior: widget.utilizacao.quilometros)
      : lerHorasUtilizacao(_valor.text);
  num? get _anterior => _unidade == UnidadeUtilizacao.quilometros
      ? widget.utilizacao.quilometros
      : widget.utilizacao.horas;
  bool get _inferior =>
      _leitura != null && _anterior != null && _leitura! < _anterior!;

  @override
  void dispose() {
    _valor.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    if (_ocupado || !_form.currentState!.validate()) {
      return;
    }
    if (_inferior && !_confirmarCorrecao) {
      setState(() => _erro = t("Confirma a correção da leitura anterior."));
      return;
    }
    setState(() {
      _ocupado = true;
      _erro = null;
    });
    try {
      await widget.onGuardar(
        widget.utilizacao.atualizar(
          unidade: _unidade,
          valor: _leitura!,
          agora: widget.agora?.call() ?? DateTime.now(),
        ),
      );
      if (mounted) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _erro = t(
            "Não foi possível guardar. A leitura anterior foi mantida.",
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _ocupado = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_ocupado,
    child: AlertDialog(
      scrollable: true,
      title: Text(t("Atualizar leitura")),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t(
                  "Introduz o valor total indicado no odómetro ou no contador de horas.",
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<UnidadeUtilizacao>(
                key: const ValueKey('unidadeLeitura'),
                initialValue: _unidade,
                isExpanded: true,
                decoration: InputDecoration(labelText: t("Unidade")),
                items: [
                  for (final u in UnidadeUtilizacao.values)
                    DropdownMenuItem(value: u, child: Text(u.rotulo)),
                ],
                onChanged: _ocupado
                    ? null
                    : (u) {
                        if (u == null) {
                          return;
                        }
                        setState(() {
                          _unidade = u;
                          _preencher();
                          _erro = null;
                        });
                      },
              ),
              const SizedBox(height: 16),
              TextFormField(
                key: const ValueKey('valorLeitura'),
                controller: _valor,
                enabled: !_ocupado,
                maxLength: 16,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  labelText: t("Leitura atual ({p0})", [_unidade.simbolo]),
                  helperText: _unidade == UnidadeUtilizacao.quilometros
                      ? t("Ex.: 170000 ou 170 000")
                      : t("Ex.: 1250,5 · até uma casa decimal"),
                ),
                onChanged: (_) => setState(() {
                  _confirmarCorrecao = false;
                  _erro = null;
                }),
                validator: (_) => _leitura == null
                    ? t("Introduz uma leitura válida, igual ou superior a zero.")
                    : null,
              ),
              if (_inferior)
                CheckboxListTile(
                  key: const ValueKey('confirmarCorrecaoLeitura'),
                  contentPadding: EdgeInsets.zero,
                  value: _confirmarCorrecao,
                  title: Text(
                    t(
                      "Confirmo que estou a corrigir uma leitura anterior superior.",
                    ),
                  ),
                  onChanged: _ocupado
                      ? null
                      : (v) => setState(() => _confirmarCorrecao = v == true),
                ),
              if (_erro != null)
                Text(
                  _erro!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _ocupado ? null : () => Navigator.pop(context),
          child: Text(t("Cancelar")),
        ),
        FilledButton(
          key: const ValueKey('guardarLeitura'),
          onPressed: _ocupado ? null : _guardar,
          child: Text(_ocupado ? t("A guardar…") : t("Guardar leitura")),
        ),
      ],
    ),
  );
}
