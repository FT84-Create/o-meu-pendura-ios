import 'idiomas_app.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'documentos_revisao.dart';
import 'revisao.dart';

class DocumentoGuardadoPage extends StatefulWidget {
  const DocumentoGuardadoPage({
    super.key,
    required this.anexo,
    required this.documentos,
  });
  final AnexoRevisao anexo;
  final ArmazenamentoDocumentosRevisao documentos;
  @override
  State<DocumentoGuardadoPage> createState() => _DocumentoGuardadoPageState();
}

class _DocumentoGuardadoPageState extends State<DocumentoGuardadoPage> {
  late Future<Uint8List?> _dados;
  @override
  void initState() {
    super.initState();
    _dados = widget.documentos.ler(widget.anexo.id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.anexo.nome)),
    body: FutureBuilder<Uint8List?>(
      future: _dados,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final bytes = snapshot.data;
        if (snapshot.hasError || bytes == null || bytes.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(t("Não foi possível abrir o documento.")),
                TextButton(
                  onPressed: () => setState(() {
                    _dados = widget.documentos.ler(widget.anexo.id);
                  }),
                  child: Text(t("Tentar novamente")),
                ),
              ],
            ),
          );
        }
        if (widget.anexo.tipo == TipoDocumentoRevisao.pdf) {
          return PdfViewer.data(bytes, sourceName: widget.anexo.id);
        }
        return Center(
          child: InteractiveViewer(
            maxScale: 6,
            child: Image.memory(
              bytes,
              fit: BoxFit.contain,
              semanticLabel: widget.anexo.nome,
              errorBuilder: (_, error, stack) =>
                  Text(t("Imagem indisponível.")),
            ),
          ),
        );
      },
    ),
  );
}
