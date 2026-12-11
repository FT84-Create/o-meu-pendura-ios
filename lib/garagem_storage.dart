import 'idiomas_app.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'revisao.dart';
import 'manutencao_planeada.dart';
import 'tipo_veiculo.dart';
import 'utilizacao_veiculo.dart';
import 'despesa.dart';
import 'documento_veiculo.dart';
import 'abastecimento.dart';
import 'perfil_local.dart';

class Veiculo {
  const Veiculo({
    required this.nome,
    required this.matricula,
    this.tipo,
    this.numeroIdentificacao = '',
    this.seguroAte,
    this.proximaInspecao,
    this.fotoId = '',
    this.revisoes = const [],
    this.manutencoes = const [],
    this.utilizacao = const UtilizacaoVeiculo(),
    this.despesas = const [],
    this.documentos = const [],
    this.abastecimentos = const [],
  });

  factory Veiculo.fromJson(Object? dados) {
    if (dados is! Map<String, dynamic>) {
      throw FormatException(t("Registo de veículo inválido."));
    }

    final nome = dados['nome'];
    final matricula = dados['matricula'] ?? '';
    final numeroIdentificacao = dados['numeroIdentificacao'] ?? '';
    final fotoId = dados['fotoId'] ?? '';
    final revisoes = dados['revisoes'] ?? const [];
    final manutencoes = dados['manutencoes'] ?? const [];
    final despesas = dados['despesas'] ?? const [];
    final documentos = dados['documentos'] ?? const [];
    final abastecimentos = dados['abastecimentos'] ?? const [];

    if (nome is! String ||
        nome.trim().isEmpty ||
        matricula is! String ||
        numeroIdentificacao is! String ||
        fotoId is! String ||
        revisoes is! List ||
        manutencoes is! List ||
        manutencoes.length > 200 ||
        despesas is! List ||
        despesas.length > limiteDespesasPorVeiculo ||
        documentos is! List ||
        documentos.length > limiteDocumentosPorVeiculo ||
        abastecimentos is! List ||
        abastecimentos.length > limiteAbastecimentosPorVeiculo) {
      throw FormatException(t("Dados do veículo inválidos."));
    }

    final planeadas = manutencoes.map(ManutencaoPlaneada.fromJson).toList();
    if (planeadas.map((m) => m.id).toSet().length != planeadas.length) {
      throw FormatException(t("Manutenções planeadas repetidas."));
    }
    final gastos = despesas.map(Despesa.fromJson).toList();
    if (gastos.map((d) => d.id).toSet().length != gastos.length) {
      throw FormatException(t("Despesas repetidas."));
    }
    final pasta = documentos.map(DocumentoVeiculo.fromJson).toList();
    if (pasta.map((d) => d.id).toSet().length != pasta.length) {
      throw FormatException(t("Documentos repetidos."));
    }
    final energia = abastecimentos.map(Abastecimento.fromJson).toList();
    if (energia.map((a) => a.id).toSet().length != energia.length) {
      throw FormatException(t("Abastecimentos/carregamentos repetidos."));
    }
    return Veiculo(
      nome: nome.trim(),
      matricula: matricula.trim().toUpperCase(),
      tipo: _lerTipo(dados['tipo']),
      numeroIdentificacao: numeroIdentificacao.trim(),
      seguroAte: _lerData(dados['seguroAte']),
      proximaInspecao: _lerData(dados['proximaInspecao']),
      fotoId: fotoId.trim(),
      revisoes: List.unmodifiable(revisoes.map(Revisao.fromJson)),
      manutencoes: List.unmodifiable(planeadas),
      despesas: List.unmodifiable(gastos),
      documentos: List.unmodifiable(pasta),
      abastecimentos: List.unmodifiable(energia),
      utilizacao: dados['utilizacao'] == null
          ? const UtilizacaoVeiculo()
          : UtilizacaoVeiculo.fromJson(dados['utilizacao']),
    );
  }

  final String nome;
  final String matricula;
  final TipoVeiculo? tipo;
  final String numeroIdentificacao;
  final DateTime? seguroAte;
  final DateTime? proximaInspecao;
  final String fotoId;
  final List<Revisao> revisoes;
  final List<ManutencaoPlaneada> manutencoes;
  final UtilizacaoVeiculo utilizacao;
  final List<Despesa> despesas;
  final List<DocumentoVeiculo> documentos;
  final List<Abastecimento> abastecimentos;

  Iterable<Despesa> get despesasEnergiaPendentes =>
      despesas.where((d) => d.categoria == CategoriaDespesa.combustivel);

  Iterable<AnexoRevisao> get ficheirosDocumentos sync* {
    for (final revisao in revisoes) {
      final anexo = revisao.anexo;
      if (anexo != null) {
        yield anexo;
      }
    }
    for (final documento in documentos) {
      yield documento.ficheiro;
    }
  }

  Veiculo comManutencoes(List<ManutencaoPlaneada> atualizadas) => Veiculo(
    nome: nome,
    matricula: matricula,
    tipo: tipo,
    numeroIdentificacao: numeroIdentificacao,
    seguroAte: seguroAte,
    proximaInspecao: proximaInspecao,
    fotoId: fotoId,
    revisoes: revisoes,
    manutencoes: List.unmodifiable(atualizadas),
    utilizacao: utilizacao,
    despesas: despesas,
    documentos: documentos,
    abastecimentos: abastecimentos,
  );

  Veiculo comRevisoes(List<Revisao> atualizadas) => Veiculo(
    nome: nome,
    matricula: matricula,
    tipo: tipo,
    numeroIdentificacao: numeroIdentificacao,
    seguroAte: seguroAte,
    proximaInspecao: proximaInspecao,
    fotoId: fotoId,
    revisoes: List.unmodifiable(atualizadas),
    manutencoes: manutencoes,
    utilizacao: utilizacao,
    despesas: despesas,
    documentos: documentos,
    abastecimentos: abastecimentos,
  );

  Veiculo comUtilizacao(UtilizacaoVeiculo atualizada) => Veiculo(
    nome: nome,
    matricula: matricula,
    tipo: tipo,
    numeroIdentificacao: numeroIdentificacao,
    seguroAte: seguroAte,
    proximaInspecao: proximaInspecao,
    fotoId: fotoId,
    revisoes: revisoes,
    manutencoes: manutencoes,
    utilizacao: UtilizacaoVeiculo.fromJson(atualizada.toJson()),
    despesas: despesas,
    documentos: documentos,
    abastecimentos: abastecimentos,
  );

  Veiculo comDespesas(List<Despesa> atualizadas) => Veiculo.fromJson({
    ...toJson(),
    'despesas': atualizadas.map((d) => d.toJson()).toList(),
  });

  Veiculo comAbastecimentos(List<Abastecimento> atualizados) =>
      Veiculo.fromJson({
        ...toJson(),
        'abastecimentos': atualizados.map((a) => a.toJson()).toList(),
      });

  /// Troca a despesa antiga pelo registo de energia numa única gravação.
  /// Associar a um registo existente exige que sejam do mesmo dia e valor.
  Veiculo converterDespesaEmAbastecimento(
    Despesa origem,
    Abastecimento destino,
  ) {
    final anteriores = despesas.where((d) => d.id == origem.id).toList();
    if (anteriores.length != 1 ||
        origem.categoria != CategoriaDespesa.combustivel ||
        jsonEncode(anteriores.single.toJson()) != jsonEncode(origem.toJson())) {
      throw FormatException(
        t("Esta despesa já foi alterada. Volta a abrir os registos."),
      );
    }
    final novo = Abastecimento.fromJson(destino.toJson());
    final existentes = abastecimentos.where((a) => a.id == novo.id).toList();
    if (existentes.isNotEmpty &&
        (jsonEncode(existentes.single.toJson()) != jsonEncode(novo.toJson()) ||
            !correspondeADespesaEnergia(origem, existentes.single))) {
      throw FormatException(t("Não é possível associar estes registos."));
    }
    return Veiculo.fromJson({
      ...toJson(),
      'despesas': despesas
          .where((d) => d.id != origem.id)
          .map((d) => d.toJson())
          .toList(),
      'abastecimentos': [
        ...abastecimentos.map((a) => a.toJson()),
        if (existentes.isEmpty) novo.toJson(),
      ],
    });
  }

  Veiculo comDocumentos(List<DocumentoVeiculo> atualizados) => Veiculo.fromJson(
    {...toJson(), 'documentos': atualizados.map((d) => d.toJson()).toList()},
  );

  static TipoVeiculo? _lerTipo(Object? valor) {
    if (valor == null) {
      return null;
    }

    return TipoVeiculo.values.firstWhere(
      (tipo) => tipo.name == valor,
      orElse: () => throw FormatException(t("Tipo de veículo inválido.")),
    );
  }

  static String _dataIso(DateTime data) {
    final ano = data.year.toString().padLeft(4, '0');
    final mes = data.month.toString().padLeft(2, '0');
    final dia = data.day.toString().padLeft(2, '0');
    return '$ano-$mes-$dia';
  }

  static DateTime? _lerData(Object? valor) {
    if (valor == null) {
      return null;
    }

    if (valor is! String) {
      throw FormatException(t("Data inválida."));
    }

    final data = DateTime.tryParse(valor);

    if (data == null ||
        data.year < 1 ||
        data.year > 9999 ||
        _dataIso(data) != valor) {
      throw FormatException(t("Data inválida."));
    }

    return data;
  }

  Map<String, Object> toJson() {
    return {
      'nome': nome,
      'matricula': matricula,
      if (tipo != null) 'tipo': tipo!.name,
      if (numeroIdentificacao.trim().isNotEmpty)
        'numeroIdentificacao': numeroIdentificacao.trim(),
      if (seguroAte != null) 'seguroAte': _dataIso(seguroAte!),
      if (proximaInspecao != null)
        'proximaInspecao': _dataIso(proximaInspecao!),
      if (fotoId.isNotEmpty) 'fotoId': fotoId,
      if (revisoes.isNotEmpty)
        'revisoes': revisoes.map((r) => r.toJson()).toList(),
      if (manutencoes.isNotEmpty)
        'manutencoes': manutencoes.map((m) => m.toJson()).toList(),
      if (utilizacao.temLeituras) 'utilizacao': utilizacao.toJson(),
      if (despesas.isNotEmpty)
        'despesas': despesas.map((d) => d.toJson()).toList(),
      if (documentos.isNotEmpty)
        'documentos': documentos.map((d) => d.toJson()).toList(),
      if (abastecimentos.isNotEmpty)
        'abastecimentos': abastecimentos.map((a) => a.toJson()).toList(),
    };
  }
}

class GaragemStorage {
  GaragemStorage({String? utilizadorId, this.antesDeGuardar})
    : chaveLocal = chaveLocalDoPerfil(chave, utilizadorId);

  static const chave = 'o_meu_pendura.garagem.v1';
  final String chaveLocal;
  final Future<void> Function()? antesDeGuardar;

  final _preferencias = SharedPreferencesAsync();

  Future<List<Veiculo>> carregar() async {
    final conteudo = await _preferencias.getString(chaveLocal);

    if (conteudo == null) {
      return [];
    }

    final dados = jsonDecode(conteudo);

    if (dados is! List) {
      throw FormatException(t("Formato de garagem inválido."));
    }

    return dados.map((item) => Veiculo.fromJson(item)).toList();
  }

  Future<void> guardar(List<Veiculo> veiculos) async {
    await antesDeGuardar?.call();
    final dados = veiculos.map((veiculo) => veiculo.toJson()).toList();
    await _preferencias.setString(chaveLocal, jsonEncode(dados));
  }
}
