import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

String formatarData(DateTime data) {
  final dia = data.day.toString().padLeft(2, '0');
  final mes = data.month.toString().padLeft(2, '0');
  final ano = data.year.toString().padLeft(4, '0');
  return '$dia/$mes/$ano';
}

class CampoData extends StatelessWidget {
  const CampoData({
    super.key,
    required this.titulo,
    required this.valor,
    required this.onChanged,
    this.enabled = true,
  });

  final String titulo;
  final DateTime? valor;
  final ValueChanged<DateTime?> onChanged;
  final bool enabled;

  Future<void> _escolherData(BuildContext context) async {
    final escolhida = await showDatePicker(
      context: context,
      initialDate: valor ?? DateUtils.dateOnly(DateTime.now()),
      firstDate: DateTime(1),
      lastDate: DateTime(9999, 12, 31),
      helpText: titulo,
      cancelText: t("Cancelar"),
      confirmText: t("Confirmar"),
      switchToInputEntryModeIcon: const Icon(Icons.edit_outlined),
    );

    if (context.mounted && escolhida != null) {
      onChanged(escolhida);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            key: ValueKey(titulo),
            onPressed: enabled ? () => _escolherData(context) : null,
            icon: const Icon(Icons.event_outlined),
            label: Text(
              valor == null
                  ? t("{p0} (opcional)", [titulo])
                  : '$titulo · ${formatarData(valor!)}',
            ),
          ),
        ),
        if (valor != null)
          IconButton(
            tooltip: t("Remover data · {p0}", [titulo]),
            onPressed: enabled ? () => onChanged(null) : null,
            icon: const Icon(Icons.clear),
          ),
      ],
    );
  }
}
