import 'idiomas_app.dart';

import 'package:material_ui/material_ui.dart';

import 'contas.dart';
import 'limpeza_dados_conta.dart';

class EliminarContaPage extends StatefulWidget {
  const EliminarContaPage({
    super.key,
    required this.contas,
    required this.perfil,
    required this.limpeza,
  });

  final GestorContas contas;
  final PerfilUtilizador perfil;
  final LimpezaDadosConta limpeza;

  @override
  State<EliminarContaPage> createState() => _EliminarContaPageState();
}

class _EliminarContaPageState extends State<EliminarContaPage> {
  final _formulario = GlobalKey<FormState>();
  final _palavraPasse = TextEditingController();
  bool _confirmou = false;
  bool _mostrarPalavraPasse = false;

  bool get _ocupado => widget.contas.ocupado;

  @override
  void initState() {
    super.initState();
    widget.contas.addListener(_atualizar);
  }

  void _atualizar() {
    if (mounted) setState(() {});
  }

  Future<void> _eliminar() async {
    if (_ocupado ||
        !_confirmou ||
        !(_formulario.currentState?.validate() ?? false)) {
      return;
    }
    FocusScope.of(context).unfocus();
    final palavraPasse = _palavraPasse.text;
    _palavraPasse.clear();
    await widget.contas.eliminar(
      utilizadorId: widget.perfil.id,
      palavraPasse: palavraPasse,
      prepararDados: widget.limpeza.preparar,
      limparDados: widget.limpeza.limpar,
    );
    // A mudança de sessão no MyApp fecha as páginas da conta eliminada.
  }

  @override
  void dispose() {
    widget.contas.removeListener(_atualizar);
    _palavraPasse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    return PopScope(
      canPop: !_ocupado,
      child: Scaffold(
        appBar: AppBar(title: Text(t("Eliminar conta"))),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: Form(
                  key: _formulario,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        t("Esta ação é definitiva"),
                        style: tema.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        t("Vais eliminar a conta {p0}.", [widget.perfil.email]),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t(
                          "Serão apagados o acesso à conta e a garagem desta conta neste aparelho: veículos, registos, fotografias, documentos e preferências de avisos.",
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t(
                          "A garagem de convidado e as outras contas são independentes. Os ficheiros originais da galeria, as cópias de segurança, os ficheiros exportados e os dados locais noutros aparelhos continuam nesses locais.",
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t(
                          "Antes de continuar, podes voltar à garagem e exportar uma cópia de segurança.",
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        t(
                          "Os registos de apoio e de ativação desta edição ligados à conta são apagados antes de eliminar o acesso. O total histórico e os registos temporários de prevenção de abuso seguem a Política de Privacidade. Para mensagens antigas sem ligação à conta, contacta o.meu.pendura@gmail.com.",
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (widget.contas.erro case final erro?) ...[
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            erro,
                            key: const ValueKey('erroEliminarConta'),
                            style: TextStyle(color: cores.error),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        key: const ValueKey('palavraPasseEliminarConta'),
                        controller: _palavraPasse,
                        enabled: !_ocupado,
                        obscureText: !_mostrarPalavraPasse,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: t("Palavra-passe atual"),
                          suffixIcon: IconButton(
                            tooltip: _mostrarPalavraPasse
                                ? t("Ocultar palavra-passe")
                                : t("Mostrar palavra-passe"),
                            onPressed: _ocupado
                                ? null
                                : () => setState(
                                    () => _mostrarPalavraPasse =
                                        !_mostrarPalavraPasse,
                                  ),
                            icon: Icon(
                              _mostrarPalavraPasse
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                            ),
                          ),
                        ),
                        validator: (valor) => valor == null || valor.isEmpty
                            ? t("Indica a tua palavra-passe para confirmar.")
                            : null,
                      ),
                      const SizedBox(height: 16),
                      CheckboxListTile(
                        key: const ValueKey('aceitarEliminacaoConta'),
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: Text(
                          t("Compreendo que a eliminação é definitiva."),
                        ),
                        value: _confirmou,
                        onChanged: _ocupado
                            ? null
                            : (valor) =>
                                  setState(() => _confirmou = valor ?? false),
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        key: const ValueKey('confirmarEliminacaoConta'),
                        style: FilledButton.styleFrom(
                          backgroundColor: cores.error,
                          foregroundColor: cores.onError,
                        ),
                        onPressed:
                            _ocupado ||
                                !_confirmou ||
                                widget.contas.perfil?.id != widget.perfil.id
                            ? null
                            : _eliminar,
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: Text(
                          _ocupado
                              ? t("A eliminar…")
                              : t("Eliminar definitivamente"),
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton(
                        key: const ValueKey('cancelarEliminacaoConta'),
                        onPressed: _ocupado
                            ? null
                            : () => Navigator.of(context).maybePop(),
                        child: Text(t("Cancelar")),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
