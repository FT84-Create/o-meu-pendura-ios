import 'idiomas_app.dart';
import 'regiao_app.dart';
import 'utilizacao_veiculo.dart' show horasUtilizacaoValidas;

// Dados de manutenção. Os valores monetários são guardados em cêntimos.
enum TipoDocumentoRevisao { pdf, jpeg, png }

const limiteDocumentoRevisao = 10 * 1024 * 1024;

class AnexoRevisao {
  const AnexoRevisao({
    required this.id,
    required this.nome,
    required this.tipo,
    required this.tamanho,
  });

  final String id;
  final String nome;
  final TipoDocumentoRevisao tipo;
  final int tamanho;

  factory AnexoRevisao.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic>) {
      throw FormatException(t("Documento de revisão inválido."));
    }
    final id = valor['id'];
    final nome = valor['nome'];
    final tamanho = valor['tamanho'];
    if (id is! String ||
        id.isEmpty ||
        nome is! String ||
        nome.isEmpty ||
        tamanho is! int ||
        tamanho <= 0 ||
        tamanho > limiteDocumentoRevisao) {
      throw FormatException(t("Documento de revisão inválido."));
    }
    return AnexoRevisao(
      id: id,
      nome: nome,
      tamanho: tamanho,
      tipo: TipoDocumentoRevisao.values.firstWhere(
        (tipo) => tipo.name == valor['tipo'],
        orElse: () => throw FormatException(t("Tipo de documento inválido.")),
      ),
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'nome': nome,
    'tipo': tipo.name,
    'tamanho': tamanho,
  };
}

class Revisao {
  const Revisao({
    required this.id,
    required this.titulo,
    required this.data,
    this.quilometros,
    this.horas,
    this.oficina = '',
    this.trabalhos = '',
    this.materiais = '',
    this.valorCentimos,
    this.numeroFatura = '',
    this.observacoes = '',
    this.textoDocumento = '',
    this.anexo,
  });

  final String id;
  final String titulo;
  final DateTime data;
  final num? quilometros;
  final double? horas;
  final String oficina;
  final String trabalhos;
  final String materiais;
  final int? valorCentimos;
  final String numeroFatura;
  final String observacoes;
  final String textoDocumento;
  final AnexoRevisao? anexo;

  factory Revisao.fromJson(Object? valor) {
    if (valor is! Map<String, dynamic>) {
      throw FormatException(t("Revisão inválida."));
    }
    String texto(String chave, {bool obrigatorio = false}) {
      final v = valor[chave] ?? '';
      if (v is! String || (obrigatorio && v.trim().isEmpty)) {
        throw FormatException(t("Dados de revisão inválidos."));
      }
      return v;
    }

    int? inteiro(String chave) {
      final v = valor[chave];
      if (v == null) {
        return null;
      }
      if (v is! int || v < 0) {
        throw FormatException(t("Valor de revisão inválido."));
      }
      return v;
    }

    final data = DateTime.tryParse(texto('data', obrigatorio: true));
    final horas = valor['horas'];
    if (horas != null && !horasUtilizacaoValidas(horas)) {
      throw FormatException(t("Horas de utilização inválidas."));
    }
    if (data == null ||
        data.year < 1 ||
        data.year > 9999 ||
        dataIsoRevisao(data) != valor['data']) {
      throw FormatException(t("Data de revisão inválida."));
    }
    return Revisao(
      id: texto('id', obrigatorio: true),
      titulo: texto('titulo', obrigatorio: true),
      data: data,
      quilometros: valor['quilometros'] == null
          ? null
          : distanciaQuilometrosValida(valor['quilometros'])
          ? valor['quilometros'] as num
          : throw FormatException(t("Leitura de distância inválida.")),
      horas: (horas as num?)?.toDouble(),
      oficina: texto('oficina'),
      trabalhos: texto('trabalhos'),
      materiais: texto('materiais'),
      valorCentimos: inteiro('valorCentimos'),
      numeroFatura: texto('numeroFatura'),
      observacoes: texto('observacoes'),
      textoDocumento: texto('textoDocumento'),
      anexo: valor['anexo'] == null
          ? null
          : AnexoRevisao.fromJson(valor['anexo']),
    );
  }

  Map<String, Object> toJson() => {
    'id': id,
    'titulo': titulo,
    'data': dataIsoRevisao(data),
    'quilometros': ?quilometros,
    'horas': ?horas,
    if (oficina.isNotEmpty) 'oficina': oficina,
    if (trabalhos.isNotEmpty) 'trabalhos': trabalhos,
    if (materiais.isNotEmpty) 'materiais': materiais,
    'valorCentimos': ?valorCentimos,
    if (numeroFatura.isNotEmpty) 'numeroFatura': numeroFatura,
    if (observacoes.isNotEmpty) 'observacoes': observacoes,
    if (textoDocumento.isNotEmpty) 'textoDocumento': textoDocumento,
    if (anexo != null) 'anexo': anexo!.toJson(),
  };
}

String dataIsoRevisao(DateTime data) =>
    '${data.year.toString().padLeft(4, '0')}-'
    '${data.month.toString().padLeft(2, '0')}-'
    '${data.day.toString().padLeft(2, '0')}';

DateTime? lerDataRevisao(String valor) {
  final m = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4})$')
      .firstMatch(valor.trim());
  if (m == null) {
    return null;
  }
  final dia = int.parse(m[1]!);
  final mes = int.parse(m[2]!);
  final ano = int.parse(m[3]!);
  final data = DateTime(ano, mes, dia);
  return ano >= 1 &&
          ano <= 9999 &&
          data.year == ano &&
          data.month == mes &&
          data.day == dia
      ? data
      : null;
}

int? lerQuilometros(String valor) {
  final texto = valor.trim();
  if (!RegExp(r'^(?:\d{1,9}|\d{1,3}(?:[. ]\d{3})+)$').hasMatch(texto)) {
    return null;
  }
  final km = int.tryParse(texto.replaceAll(RegExp(r'[. ]'), ''));
  return km != null && km <= 999999999 ? km : null;
}

int? lerValorCentimos(String valor) {
  var texto = valor.replaceAll('€', '').replaceAll(RegExp(r'\s'), '').trim();
  if (RegExp(r'^\d{1,3}(?:\.\d{3})+,\d{2}$').hasMatch(texto)) {
    texto = texto.replaceAll('.', '');
  }
  if (!RegExp(r'^\d{1,9}(?:[,.]\d{1,2})?$').hasMatch(texto)) {
    return null;
  }
  final partes = texto.split(RegExp(r'[,.]'));
  final euros = int.tryParse(partes.first);
  if (euros == null) {
    return null;
  }
  final centimos = partes.length == 1
      ? 0
      : int.parse(partes.last.padRight(2, '0'));
  return euros * 100 + centimos;
}

String formatarValorRevisao(int centimos) =>
    '${centimos ~/ 100}${regiaoApp.decimal}${(centimos % 100).toString().padLeft(2, '0')} €';

class SugestoesRevisao {
  const SugestoesRevisao({
    this.data,
    this.quilometros,
    this.valorCentimos,
    this.oficina = '',
    this.numeroFatura = '',
    this.trabalhos = '',
    this.materiais = '',
  });
  final DateTime? data;
  final num? quilometros;
  final int? valorCentimos;
  final String oficina;
  final String numeroFatura;
  final String trabalhos;
  final String materiais;
}

// Regras conservadoras: sugestões ambíguas ficam por preencher.
SugestoesRevisao sugerirDadosRevisao(String texto) {
  final linhas = texto
      .replaceAll('\r', '')
      .split('\n')
      .map((linha) => linha.trim())
      .where((linha) => linha.isNotEmpty)
      .toList();
  final datas = <String, DateTime>{};
  final kms = <num>{};
  final totais = <int>{};
  final trabalhos = <String>{};
  final materiais = <String>{};
  var oficina = '';
  var fatura = '';
  final numeroKm = r'(\d{1,3}(?:[. ]\d{3})+|\d{1,9})(?![\d.,])';
  for (final linha in linhas) {
    final data = RegExp(
      r'\b(?:data|date|fecha)(?:\s+(?:da\s+|de\s+)?(?:fatura|factura|emiss[aã]o|revis[aã]o|servi[cç]o))?\s*[:\-]?\s*(\d{1,2}[/.\-]\d{1,2}[/.\-]\d{4})',
      caseSensitive: false,
    ).firstMatch(linha);
    if (data != null) {
      final valor = lerDataRevisao(data[1]!);
      if (valor != null) {
        datas[dataIsoRevisao(valor)] = valor;
      }
    }
    if (!RegExp(
      r'pr[oó]xim|previst|intervalo|garantia|next|due|warranty|interval',
      caseSensitive: false,
    ).hasMatch(linha)) {
      final prefixo = RegExp(
        '\\b(?:km|kms|quil[oó]metros|quilometragem|kilometraje|od[oó]metro)\\b\\s*[:\\-]?\\s*$numeroKm',
        caseSensitive: false,
      );
      final sufixo = RegExp('$numeroKm\\s*(?:km|kms)\\b', caseSensitive: false);
      for (final match in [
        ...prefixo.allMatches(linha),
        ...sufixo.allMatches(linha),
      ]) {
        final km = lerQuilometros(match[1]!);
        if (km != null) {
          kms.add(km);
        }
      }
      // Only an explicit unit can identify miles. Never infer it from the
      // selected language or reinterpret an unlabelled odometer value.
      final numeroMilhas = r'(\d{1,3}(?:[, ]\d{3})+|\d{1,9})(?![\d.,])';
      for (final match in [
        ...RegExp(
          '\\b(?:mi|miles?|millas?)\\b\\s*[:\\-]?\\s*$numeroMilhas',
          caseSensitive: false,
        ).allMatches(linha),
        ...RegExp(
          '$numeroMilhas\\s*(?:mi|miles?|millas?)\\b',
          caseSensitive: false,
        ).allMatches(linha),
      ]) {
        final milhas = int.tryParse(match[1]!.replaceAll(RegExp(r'[, ]'), ''));
        if (milhas != null) {
          final km = normalizarQuilometros(milhas * quilometrosPorMilha);
          if (km <= 999999999) kms.add(km);
        }
      }
    }
    if (!RegExp(
      r'sub\s*total|total\s+(?:do\s+)?iva|sem\s+iva|base\s+tribut',
      caseSensitive: false,
    ).hasMatch(linha)) {
      final total = RegExp(
        r'^(?:valor\s+total|total(?:\s+(?:a\s+pagar|da\s+fatura|com\s+iva|c/\s*iva))?|a\s+pagar)\s*[:\-]?\s*(?:EUR\s*|€\s*)?(\d[\d .]*(?:,\d{2}|\.\d{2}))\s*(?:€|EUR)?\s*$',
        caseSensitive: false,
      ).firstMatch(linha);
      if (total != null) {
        final valor = lerValorCentimos(total[1]!);
        if (valor != null) {
          totais.add(valor);
        }
      }
    }
    final empresa = RegExp(
      r'^(?:oficina|reparador|prestador|fornecedor)\s*:\s*(.+)$',
      caseSensitive: false,
    ).firstMatch(linha);
    if (empresa != null && oficina.isEmpty) {
      oficina = empresa[1]!.trim();
    }
    final referencia = RegExp(
      r'^(?:fatura(?:[ -]recibo)?|factura)\s*(?:n[.º°o]*\s*[:\-]?\s*|:\s*|\s+)([A-Z0-9][A-Z0-9 /_.\-]{1,70})$',
      caseSensitive: false,
    ).firstMatch(linha);
    if (referencia != null && fatura.isEmpty) {
      fatura = referencia[1]!.trim();
    }
    if (RegExp(
          r'trabalhos?|servi[cç]os?|m[aã]o\s+de\s+obra|substitui|revis[aã]o|diagn[oó]stico|alinhamento|equilibragem|repara[cç]|montagem',
          caseSensitive: false,
        ).hasMatch(linha) &&
        linha.length <= 600) {
      trabalhos.add(linha);
    }
    if (RegExp(
          r'\b(?:[óo]leo|filtro|filtros|pastilhas|discos|correia|bateria|pneus?|velas?|lubrificante|anticongelante|amortecedores?)\b',
          caseSensitive: false,
        ).hasMatch(linha) &&
        linha.length <= 600) {
      materiais.add(linha);
    }
  }
  return SugestoesRevisao(
    data: datas.length == 1 ? datas.values.single : null,
    quilometros: kms.length == 1 ? kms.single : null,
    valorCentimos: totais.length == 1 ? totais.single : null,
    oficina: oficina,
    numeroFatura: fatura,
    trabalhos: trabalhos.take(20).join('\n'),
    materiais: materiais.take(20).join('\n'),
  );
}
