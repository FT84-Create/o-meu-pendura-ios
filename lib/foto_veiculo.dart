import 'idiomas_app.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import 'fotografias.dart';

class ImagemFotoVeiculo extends StatelessWidget {
  const ImagemFotoVeiculo({super.key, required this.bytes, this.fundo = false});
  final Uint8List bytes;
  final bool fundo;

  @override
  Widget build(BuildContext context) {
    final imagem = Image.memory(
      bytes,
      fit: fundo ? BoxFit.cover : BoxFit.contain,
      alignment: Alignment.center,
      semanticLabel: fundo ? null : t("Fotografia do veículo"),
      excludeFromSemantics: fundo,
      errorBuilder: (_, erro, stack) => fundo
          ? const ColoredBox(color: Color(0xFF18242B))
          : const _FotoIndisponivel(),
    );
    if (fundo) return SizedBox.expand(child: imagem);
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: AspectRatio(aspectRatio: 16 / 9, child: imagem),
    );
  }
}

class _FotoIndisponivel extends StatelessWidget {
  const _FotoIndisponivel();
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.hide_image_outlined,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(height: 8),
            Text(t("Fotografia indisponível"), textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

class FotoGuardadaVeiculo extends StatefulWidget {
  const FotoGuardadaVeiculo({
    super.key,
    required this.fotoId,
    required this.fotos,
    this.fundo = false,
  });
  final String fotoId;
  final ArmazenamentoFotos fotos;
  final bool fundo;
  @override
  State<FotoGuardadaVeiculo> createState() => _FotoGuardadaVeiculoState();
}

class _FotoGuardadaVeiculoState extends State<FotoGuardadaVeiculo> {
  late Future<Uint8List?> _foto;
  @override
  void initState() {
    super.initState();
    _foto = widget.fotos.ler(widget.fotoId);
  }

  @override
  void didUpdateWidget(covariant FotoGuardadaVeiculo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.fotoId != widget.fotoId || oldWidget.fotos != widget.fotos) {
      _foto = widget.fotos.ler(widget.fotoId);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _foto,
    builder: (context, snapshot) {
      if (snapshot.data case final foto?) {
        return ImagemFotoVeiculo(bytes: foto, fundo: widget.fundo);
      }
      if (widget.fundo) {
        return const ColoredBox(color: Color(0xFF18242B));
      }
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surfaceContainer,
          child: snapshot.connectionState == ConnectionState.waiting
              ? const Center(child: CircularProgressIndicator())
              : const _FotoIndisponivel(),
        ),
      );
    },
  );
}

class EdicaoFotografia {
  const EdicaoFotografia({this.bytes, this.usouRecuperada = false});
  final Uint8List? bytes;
  final bool usouRecuperada;
}

class EditorFotografiaVeiculo extends StatefulWidget {
  const EditorFotografiaVeiculo({
    super.key,
    required this.fotoIdInicial,
    required this.fotos,
    required this.escolherFoto,
    required this.onChanged,
    required this.onOcupado,
    this.enabled = true,
  });
  final String fotoIdInicial;
  final ArmazenamentoFotos fotos;
  final EscolherFotografia escolherFoto;
  final ValueChanged<EdicaoFotografia> onChanged;
  final ValueChanged<bool> onOcupado;
  final bool enabled;

  @override
  State<EditorFotografiaVeiculo> createState() =>
      _EditorFotografiaVeiculoState();
}

class _EditorFotografiaVeiculoState extends State<EditorFotografiaVeiculo> {
  late Future<Uint8List?> _recuperada;
  Uint8List? _nova;
  bool _alterada = false;
  bool _aEscolher = false;
  String? _erro;
  bool get _temFoto =>
      _nova != null || (!_alterada && widget.fotoIdInicial.isNotEmpty);

  @override
  void initState() {
    super.initState();
    _recuperada = widget.fotos.lerRecuperada().catchError((_) => null);
  }

  Future<void> _escolher() async {
    if (_aEscolher || !widget.enabled) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _aEscolher = true;
      _erro = null;
    });
    widget.onOcupado(true);
    try {
      final foto = await widget.escolherFoto();
      if (mounted && foto != null) {
        setState(() {
          _nova = foto;
          _alterada = true;
        });
        widget.onChanged(EdicaoFotografia(bytes: foto));
      }
    } catch (erro) {
      if (mounted) {
        setState(() {
          _erro = erro is FalhaFotografia
              ? erro.mensagem
              : t(
                  "Não foi possível escolher a fotografia. Verifica o acesso às fotografias e tenta novamente.",
                );
        });
      }
    } finally {
      if (mounted) {
        setState(() => _aEscolher = false);
        widget.onOcupado(false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final podeAlterar = widget.enabled && !_aEscolher;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t("Fotografia (opcional)"),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: _nova != null
              ? ImagemFotoVeiculo(bytes: _nova!)
              : !_alterada && widget.fotoIdInicial.isNotEmpty
              ? FotoGuardadaVeiculo(
                  fotoId: widget.fotoIdInicial,
                  fotos: widget.fotos,
                )
              : Container(
                  padding: const EdgeInsets.all(20),
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  child: Icon(
                    Icons.add_photo_alternate_outlined,
                    size: 40,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            OutlinedButton.icon(
              key: const ValueKey('escolherFotoVeiculo'),
              onPressed: podeAlterar ? _escolher : null,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(
                _temFoto
                    ? t("Substituir fotografia")
                    : t("Adicionar fotografia"),
              ),
            ),
            if (_temFoto)
              TextButton.icon(
                key: const ValueKey('removerFotoVeiculo'),
                onPressed: !podeAlterar
                    ? null
                    : () {
                        setState(() {
                          _nova = null;
                          _alterada = true;
                          _erro = null;
                        });
                        widget.onChanged(const EdicaoFotografia());
                      },
                icon: const Icon(Icons.delete_outline),
                label: Text(t("Remover fotografia")),
              ),
          ],
        ),
        FutureBuilder<Uint8List?>(
          future: _recuperada,
          builder: (context, snapshot) {
            final foto = snapshot.data;
            if (foto == null) return const SizedBox.shrink();
            return TextButton.icon(
              key: const ValueKey('usarFotoRecuperada'),
              onPressed: !podeAlterar
                  ? null
                  : () {
                      setState(() {
                        _nova = foto;
                        _alterada = true;
                        _erro = null;
                      });
                      widget.onChanged(
                        EdicaoFotografia(bytes: foto, usouRecuperada: true),
                      );
                    },
              icon: const Icon(Icons.restore),
              label: Text(t("Usar fotografia recuperada da seleção anterior")),
            );
          },
        ),
        if (_aEscolher) const LinearProgressIndicator(),
        if (_erro != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _erro!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
      ],
    );
  }
}
