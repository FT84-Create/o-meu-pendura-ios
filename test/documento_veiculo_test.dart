import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/documento_veiculo.dart';
import 'package:o_meu_pendura/revisao.dart';

void main() {
  final documento = DocumentoVeiculo(
    id: 'pasta-1',
    titulo: 'Apólice automóvel',
    categoria: CategoriaDocumentoVeiculo.seguro,
    ficheiro: const AnexoRevisao(
      id: 'ficheiro-1',
      nome: 'apolice.pdf',
      tipo: TipoDocumentoRevisao.pdf,
      tamanho: 100,
    ),
    validade: DateTime(2030, 7, 16),
    observacoes: 'Número da apólice 123',
  );

  test('Conserva categoria, validade e metadados do ficheiro em JSON', () {
    final lido = DocumentoVeiculo.fromJson(
      jsonDecode(jsonEncode(documento.toJson())),
    );
    expect(lido.toJson(), documento.toJson());
    expect(lido.validade, DateTime(2030, 7, 16));
    expect(lido.categoria, CategoriaDocumentoVeiculo.seguro);
  });

  test('A validade e as observações são opcionais', () {
    final dados = documento.toJson()
      ..remove('validade')
      ..remove('observacoes');
    final lido = DocumentoVeiculo.fromJson(dados);
    expect(lido.validade, isNull);
    expect(lido.observacoes, '');
    expect(lido.toJson().containsKey('validade'), isFalse);
    expect(lido.expiradoEm(DateTime(2050)), isFalse);
  });

  test('O documento só expira no dia seguinte ao da validade', () {
    expect(documento.expiradoEm(DateTime(2030, 7, 15, 23)), isFalse);
    expect(documento.expiradoEm(DateTime(2030, 7, 16, 23, 59)), isFalse);
    expect(documento.expiradoEm(DateTime(2030, 7, 17)), isTrue);
    expect(documento.expiradoEm(DateTime.utc(2030, 7, 16, 23)), isFalse);
  });

  test('Recusa datas impossíveis, horas e valores de tipo errado', () {
    for (final validade in [
      '2030-02-30',
      '2030-7-16',
      '2030-07-16T12:00:00',
      '',
      20300716,
      true,
    ]) {
      expect(
        () => DocumentoVeiculo.fromJson({
          ...documento.toJson(),
          'validade': validade,
        }),
        throwsFormatException,
      );
    }
  });

  test(
    'Recusa documentos incompletos, campos desconhecidos e limites excedidos',
    () {
      for (final alteracao in <Map<String, Object>>[
        {'id': ''},
        {'id': ' '},
        {'id': 'a' * 257},
        {'titulo': ''},
        {'titulo': 'a' * 161},
        {'titulo': 123},
        {'categoria': 'futura'},
        {'categoria': 1},
        {'ficheiro': 'caminho externo'},
        {'observacoes': false},
        {'observacoes': 'a' * 4001},
        {'campoFuturo': true},
      ]) {
        expect(
          () =>
              DocumentoVeiculo.fromJson({...documento.toJson(), ...alteracao}),
          throwsFormatException,
        );
      }
      expect(() => DocumentoVeiculo.fromJson(null), throwsFormatException);
      expect(() => DocumentoVeiculo.fromJson({}), throwsFormatException);
    },
  );

  test('Valida a referência do ficheiro antes de a guardar', () {
    for (final alteracao in <Map<String, Object>>[
      {'id': ''},
      {'id': 'a' * 257},
      {'nome': ' '},
      {'nome': 'a' * 256},
      {'tamanho': 0},
      {'tamanho': limiteDocumentoRevisao + 1},
      {'tipo': 'exe'},
      {'caminho': '/ficheiro/externo'},
    ]) {
      expect(
        () => DocumentoVeiculo.fromJson({
          ...documento.toJson(),
          'ficheiro': {...documento.ficheiro.toJson(), ...alteracao},
        }),
        throwsFormatException,
      );
    }
  });

  test('Substituir o ficheiro preserva os dados do documento original', () {
    const novo = AnexoRevisao(
      id: 'novo',
      nome: 'apolice.png',
      tipo: TipoDocumentoRevisao.png,
      tamanho: 50,
    );
    final atualizado = documento.comFicheiro(novo);
    expect(atualizado.ficheiro.id, 'novo');
    expect(atualizado.id, documento.id);
    expect(atualizado.titulo, documento.titulo);
    expect(atualizado.validade, documento.validade);
    expect(atualizado.observacoes, documento.observacoes);
    expect(documento.ficheiro.id, 'ficheiro-1');
  });
}
