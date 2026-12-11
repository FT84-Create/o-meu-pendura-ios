import 'idiomas_app.dart';
import 'revisao.dart';

enum CategoriaDocumentoVeiculo {
  seguro('Seguro'),
  inspecao('Inspeção'),
  identificacao('Documento do veículo'),
  outros('Outros');

  const CategoriaDocumentoVeiculo(this._rotulo);
  final String _rotulo;
  String get rotulo => t(_rotulo);
}

const limiteDocumentosPorVeiculo = 200;

class DocumentoVeiculo {
  const DocumentoVeiculo({
    required this.id,
    required this.titulo,
    required this.categoria,
    required this.ficheiro,
    this.validade,
    this.observacoes = '',
  });

  final String id;
  final String titulo;
  final CategoriaDocumentoVeiculo categoria;
  final AnexoRevisao ficheiro;
  final DateTime? validade;
  final String observacoes;

  factory DocumentoVeiculo.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic> ||
        valor.keys.any(
          (k) => !const {
            'id',
            'titulo',
            'categoria',
            'ficheiro',
            'validade',
            'observacoes',
          }.contains(k),
        )) {
      throw FormatException(t("Documento do veículo inválido."));
    }
    final id = valor['id'];
    final titulo = valor['titulo'];
    final observacoes = valor['observacoes'] ?? '';
    final categoria = CategoriaDocumentoVeiculo.values
        .where((c) => c.name == valor['categoria'])
        .firstOrNull;
    if (id is! String ||
        id.trim().isEmpty ||
        id.length > 256 ||
        titulo is! String ||
        titulo.trim().isEmpty ||
        titulo.length > 160 ||
        observacoes is! String ||
        observacoes.length > 4000 ||
        categoria == null) {
      throw FormatException(t("Documento do veículo inválido."));
    }
    final dadosFicheiro = valor['ficheiro'];
    if (dadosFicheiro is! Map<String, dynamic> ||
        dadosFicheiro.keys.any(
          (k) => !const {'id', 'nome', 'tipo', 'tamanho'}.contains(k),
        )) {
      throw FormatException(t("Ficheiro do documento inválido."));
    }
    final ficheiro = AnexoRevisao.fromJson(dadosFicheiro);
    if (ficheiro.id.trim().isEmpty ||
        ficheiro.id.length > 256 ||
        ficheiro.nome.trim().isEmpty ||
        ficheiro.nome.length > 255) {
      throw FormatException(t("Ficheiro do documento inválido."));
    }
    final dataTexto = valor['validade'];
    final data = dataTexto is String ? DateTime.tryParse(dataTexto) : null;
    if (dataTexto != null &&
        (data == null ||
            data.year < 1 ||
            data.year > 9999 ||
            dataIsoRevisao(data) != dataTexto)) {
      throw FormatException(t("Validade do documento inválida."));
    }
    return DocumentoVeiculo(
      id: id.trim(),
      titulo: titulo.trim(),
      categoria: categoria,
      ficheiro: ficheiro,
      validade: data,
      observacoes: observacoes.trim(),
    );
  }

  bool expiradoEm(DateTime hoje) {
    final data = validade;
    return data != null &&
        DateTime.utc(
          data.year,
          data.month,
          data.day,
        ).isBefore(DateTime.utc(hoje.year, hoje.month, hoje.day));
  }

  DocumentoVeiculo comFicheiro(AnexoRevisao novo) =>
      DocumentoVeiculo.fromJson({...toJson(), 'ficheiro': novo.toJson()});

  Map<String, Object> toJson() => {
    'id': id,
    'titulo': titulo,
    'categoria': categoria.name,
    'ficheiro': ficheiro.toJson(),
    'validade': ?validade == null ? null : dataIsoRevisao(validade!),
    if (observacoes.isNotEmpty) 'observacoes': observacoes,
  };
}
