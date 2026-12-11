import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'regiao_app.dart';

/// Os nomes dos idiomas permanecem nos próprios idiomas, antes do início de sessão.
class SeletorIdiomaApp extends StatelessWidget {
  const SeletorIdiomaApp({
    super.key,
    required this.idioma,
    required this.onSelecionar,
    this.fundoEscuro = false,
  });
  final IdiomaApp idioma;
  final ValueChanged<IdiomaApp>? onSelecionar;
  final bool fundoEscuro;

  @override
  Widget build(BuildContext context) => PopupMenuButton<IdiomaApp>(
    key: const ValueKey('idiomaInicio'),
    tooltip: t("Idioma / Language"),
    enabled: onSelecionar != null,
    initialValue: idioma,
    onSelected: onSelecionar,
    icon: Icon(Icons.language, color: fundoEscuro ? Colors.white : null),
    itemBuilder: (_) => [
      for (final opcao in IdiomaApp.values)
        PopupMenuItem(value: opcao, child: Text(opcao.nome)),
    ],
  );
}
