import 'idiomas_app.dart';

import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

import 'documentos_revisao.dart';
import 'formato_copia.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'limites_beta.dart';

export 'formato_copia.dart' show FalhaCopiaSeguranca;

class CopiaSeguranca {
  CopiaSeguranca._({
    required this.criadoEm,
    required List<Veiculo> veiculos,
    required Map<String, Uint8List> fotografias,
    required Map<String, Uint8List> documentos,
  }) : veiculos = List.unmodifiable(veiculos),
       fotografias = Map.unmodifiable(
         fotografias.map(
           (id, bytes) => MapEntry(id, bytes.asUnmodifiableView()),
         ),
       ),
       documentos = Map.unmodifiable(
         documentos.map(
           (id, bytes) => MapEntry(id, bytes.asUnmodifiableView()),
         ),
       );

  final DateTime criadoEm;
  final List<Veiculo> veiculos;
  final Map<String, Uint8List> fotografias;
  final Map<String, Uint8List> documentos;

  int get numeroIntervencoes =>
      veiculos.fold(0, (total, v) => total + v.revisoes.length);
  int get numeroManutencoesPlaneadas =>
      veiculos.fold(0, (total, v) => total + v.manutencoes.length);
  int get numeroDocumentosNaPasta =>
      veiculos.fold(0, (total, v) => total + v.documentos.length);
  int get numeroDespesas =>
      veiculos.fold(0, (total, v) => total + v.despesas.length);
  int get numeroAbastecimentos =>
      veiculos.fold(0, (total, v) => total + v.abastecimentos.length);
}

/// Só devolve uma cópia depois de validar também todas as referências e bytes.
CopiaSeguranca lerCopiaSeguranca(Uint8List bytes) =>
    _validarConteudo(descodificarConteudoCopia(bytes));

typedef LerCopiaSeguranca = Future<CopiaSeguranca> Function(Uint8List bytes);

Future<CopiaSeguranca> verificarFicheiroCopia(Uint8List bytes) =>
    compute(lerCopiaSeguranca, bytes);

typedef PrepararCopiaSeguranca = Future<Uint8List> Function(
  Map<String, Object> dados,
);

Future<Uint8List> prepararCopiaEmSegundoPlano(Map<String, Object> dados) =>
    compute(codificarCopiaSeguranca, dados);

Uint8List codificarCopiaSeguranca(Map<String, Object> dados) {
  _validarConteudo(dados);
  return codificarConteudoCopia(dados);
}

CopiaSeguranca _validarConteudo(Map<String, dynamic> dados) {
  try {
    _chaves(dados, {'criadoEm', 'veiculos', 'fotografias', 'documentos'});
    final dataTexto = dados['criadoEm'];
    final data = dataTexto is String ? DateTime.tryParse(dataTexto) : null;
    final lista = dados['veiculos'];
    if (data == null ||
        !data.isUtc ||
        data.toIso8601String() != dataTexto ||
        lista is! List ||
        lista.length > 500) {
      throw FormatException(t("Dados inválidos."));
    }
    final veiculos = <Veiculo>[];
    final fotosUsadas = <String>{};
    final anexosUsados = <String>{};
    var intervencoes = 0,
        despesas = 0,
        documentosNaPasta = 0,
        abastecimentos = 0;
    for (final valor in lista) {
      if (valor is! Map<String, dynamic>) {
        throw FormatException(t("Veículo inválido."));
      }
      _chaves(valor, {
        'nome',
        'matricula',
        'tipo',
        'numeroIdentificacao',
        'seguroAte',
        'proximaInspecao',
        'fotoId',
        'revisoes',
        'manutencoes',
        'utilizacao',
        'despesas',
        'documentos',
        'abastecimentos',
      });
      final revisoes = valor['revisoes'] ?? const [];
      if (revisoes is! List) {
        throw FormatException(t("Intervenções inválidas."));
      }
      intervencoes += revisoes.length;
      if (intervencoes > 10000) {
        throw FormatException(t("Demasiadas intervenções."));
      }
      for (final revisao in revisoes) {
        if (revisao is! Map<String, dynamic>) {
          throw FormatException(t("Intervenção inválida."));
        }
        _chaves(revisao, {
          'id',
          'titulo',
          'data',
          'quilometros',
          'horas',
          'oficina',
          'trabalhos',
          'materiais',
          'valorCentimos',
          'numeroFatura',
          'observacoes',
          'textoDocumento',
          'anexo',
        });
        final anexo = revisao['anexo'];
        if (anexo != null) {
          if (anexo is! Map<String, dynamic>) {
            throw FormatException(t("Documento inválido."));
          }
          _chaves(anexo, {'id', 'nome', 'tipo', 'tamanho'});
        }
      }
      final veiculo = Veiculo.fromJson(valor);
      abastecimentos += veiculo.abastecimentos.length;
      if (abastecimentos > 20000) {
        throw FormatException(t("Demasiados abastecimentos/carregamentos."));
      }
      documentosNaPasta += veiculo.documentos.length;
      if (documentosNaPasta > 10000) {
        throw FormatException(t("Demasiados documentos."));
      }
      despesas += veiculo.despesas.length;
      if (despesas > 20000) {
        throw FormatException(t("Demasiadas despesas."));
      }
      final ids = veiculo.revisoes.map((r) => r.id).toSet();
      if (ids.length != veiculo.revisoes.length) {
        throw FormatException(t("Intervenções repetidas."));
      }
      if (veiculo.fotoId.isNotEmpty) fotosUsadas.add(veiculo.fotoId);
      anexosUsados.addAll(veiculo.ficheirosDocumentos.map((a) => a.id));
      veiculos.add(veiculo);
    }
    var totalBytes = 0;
    Map<String, Uint8List> ficheiros(
      Object? valor,
      Set<String> usados,
      int limite,
    ) {
      if (valor is! Map<String, dynamic> ||
          valor.length != usados.length ||
          !usados.every(valor.containsKey)) {
        throw FormatException(t("Faltam ficheiros na cópia."));
      }
      final resultado = <String, Uint8List>{};
      for (final entrada in valor.entries) {
        final texto = entrada.value;
        if (entrada.key.isEmpty ||
            entrada.key.length > 256 ||
            texto is! String ||
            texto.length > ((limite + 2) ~/ 3) * 4) {
          throw FormatException(t("Ficheiro inválido."));
        }
        final bytes = base64Decode(texto);
        totalBytes += bytes.length;
        if (bytes.isEmpty ||
            bytes.length > limite ||
            totalBytes > limiteDadosCopia ||
            base64Encode(bytes) != texto) {
          throw FormatException(t("Ficheiro inválido."));
        }
        resultado[entrada.key] = bytes;
      }
      return resultado;
    }

    final fotos = ficheiros(dados['fotografias'], fotosUsadas, 512 * 1024);
    final documentos = ficheiros(
      dados['documentos'],
      anexosUsados,
      10 * 1024 * 1024,
    );
    for (final bytes in fotos.values) {
      final decoder = img.findDecoderForData(bytes);
      final info = decoder?.startDecode(bytes);
      if (info == null ||
          info.width <= 0 ||
          info.height <= 0 ||
          info.width * info.height > 20000000) {
        throw FormatException(t("Fotografia inválida."));
      }
    }
    for (final veiculo in veiculos) {
      for (final anexo in veiculo.ficheirosDocumentos) {
        final bytes = documentos[anexo.id]!;
        if (bytes.length != anexo.tamanho ||
            identificarDocumento(bytes) != anexo.tipo) {
          throw FormatException(t("Documento inconsistente."));
        }
      }
    }
    return CopiaSeguranca._(
      criadoEm: data,
      veiculos: veiculos,
      fotografias: fotos,
      documentos: documentos,
    );
  } catch (_) {
    throw FalhaCopiaSeguranca(
      t(
        "A cópia contém dados ou ficheiros inválidos ou incompletos. A garagem atual foi mantida.",
      ),
    );
  }
}

void _chaves(Map<String, dynamic> mapa, Set<String> permitidas) {
  if (mapa.keys.any((chave) => !permitidas.contains(chave))) {
    throw FormatException(t("Campos não suportados."));
  }
}

class ServicoCopiasSeguranca {
  const ServicoCopiasSeguranca({
    required this.fotos,
    required this.documentos,
    this.prepararCopia = prepararCopiaEmSegundoPlano,
    this.limiteVeiculos,
    this.antesDeRestaurar,
  });
  final ArmazenamentoFotos fotos;
  final ArmazenamentoDocumentosRevisao documentos;
  final PrepararCopiaSeguranca prepararCopia;
  final int? limiteVeiculos;
  final Future<void> Function()? antesDeRestaurar;

  void validarQuantidadeVeiculos(int quantidade) {
    final limite = limiteVeiculos;
    if (limite != null && quantidade > limite) {
      throw FalhaCopiaSeguranca(t(mensagemLimiteTestePublico));
    }
  }

  Future<Uint8List> exportar(List<Veiculo> veiculos, {DateTime? agora}) async {
    final fotografias = <String, String>{};
    final anexos = <String, String>{};
    var tamanho = 0;
    Future<String> ler(
      Future<Uint8List?> Function(String) leitura,
      String id,
      String descricao,
    ) async {
      final bytes = await leitura(id);
      if (bytes == null || bytes.isEmpty) {
        throw FalhaCopiaSeguranca(
          t(
            "Não foi possível incluir {p0}. Verifica o ficheiro desse veículo antes de repetir a cópia.",
            [descricao],
          ),
        );
      }
      tamanho += bytes.length;
      if (tamanho > limiteDadosCopia) {
        throw FalhaCopiaSeguranca(
          t(
            "As fotografias e documentos ultrapassam o limite de 32 MB por cópia.",
          ),
        );
      }
      return base64Encode(bytes);
    }

    for (final veiculo in veiculos) {
      final id = veiculo.fotoId;
      if (id.isNotEmpty && !fotografias.containsKey(id)) {
        fotografias[id] = await ler(
          fotos.ler,
          id,
          t("a fotografia de {p0}", [veiculo.nome]),
        );
      }
      for (final anexo in veiculo.ficheirosDocumentos) {
        if (!anexos.containsKey(anexo.id)) {
          anexos[anexo.id] = await ler(
            documentos.ler,
            anexo.id,
            t("o documento \"{p0}\"", [anexo.nome]),
          );
        }
      }
    }
    return prepararCopia(<String, Object>{
      'criadoEm': (agora ?? DateTime.now()).toUtc().toIso8601String(),
      'veiculos': veiculos.map((v) => v.toJson()).toList(),
      'fotografias': fotografias,
      'documentos': anexos,
    });
  }

  Future<List<Veiculo>> restaurar(
    CopiaSeguranca copia, {
    required Future<void> Function(List<Veiculo>) guardar,
  }) async {
    await antesDeRestaurar?.call();
    validarQuantidadeVeiculos(copia.veiculos.length);
    final novasFotos = <String, String>{};
    final novosDocumentos = <String, String>{};
    try {
      // Novos identificadores: os ficheiros atuais só são removidos depois
      // de confirmar a gravação da lista completa de veículos.
      for (final entrada in copia.fotografias.entries) {
        novasFotos[entrada.key] = await fotos.guardar(entrada.value);
      }
      for (final entrada in copia.documentos.entries) {
        novosDocumentos[entrada.key] = await documentos.guardar(entrada.value);
      }
      final restaurados = copia.veiculos.map((veiculo) {
        final dados = veiculo.toJson();
        if (veiculo.fotoId.isNotEmpty) {
          dados['fotoId'] = novasFotos[veiculo.fotoId]!;
        }
        if (veiculo.revisoes.isNotEmpty) {
          dados['revisoes'] = veiculo.revisoes.map((revisao) {
            final registo = revisao.toJson();
            final anexo = revisao.anexo;
            if (anexo != null) {
              registo['anexo'] = {
                ...anexo.toJson(),
                'id': novosDocumentos[anexo.id]!,
              };
            }
            return registo;
          }).toList();
        }
        if (veiculo.documentos.isNotEmpty) {
          dados['documentos'] = veiculo.documentos.map((documento) {
            final anexo = documento.ficheiro;
            return {
              ...documento.toJson(),
              'ficheiro': {...anexo.toJson(), 'id': novosDocumentos[anexo.id]!},
            };
          }).toList();
        }
        return Veiculo.fromJson(dados);
      }).toList();
      await antesDeRestaurar?.call();
      await guardar(restaurados);
      return restaurados;
    } catch (_) {
      for (final id in novasFotos.values) {
        await eliminarFotoSemInterromper(fotos, id);
      }
      for (final id in novosDocumentos.values) {
        await eliminarDocumentoSemInterromper(documentos, id);
      }
      rethrow;
    }
  }
}
