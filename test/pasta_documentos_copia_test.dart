import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/documento_veiculo.dart';
import 'package:o_meu_pendura/formato_copia.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/revisao.dart';

import 'apoio_copias.dart';

void main() {
  DocumentoVeiculo registo({
    String id = 'pasta-1',
    String ficheiroId = 'documento-original',
  }) => DocumentoVeiculo(
    id: id,
    titulo: 'Comprovativo de inspeção',
    categoria: CategoriaDocumentoVeiculo.inspecao,
    ficheiro: AnexoRevisao(
      id: ficheiroId,
      nome: 'inspecao.pdf',
      tipo: TipoDocumentoRevisao.pdf,
      tamanho: documentoCopia().length,
    ),
    validade: DateTime(2030, 4, 20),
  );
  Veiculo veiculo({String ficheiroId = 'documento-original'}) => Veiculo(
    nome: 'Carro',
    matricula: 'AA-00-BB',
    documentos: [registo(ficheiroId: ficheiroId)],
  );
  Map<String, Object> conteudo() => {
    'criadoEm': DateTime.utc(2030).toIso8601String(),
    'veiculos': [veiculo().toJson()],
    'fotografias': <String, String>{},
    'documentos': {'documento-original': base64Encode(documentoCopia())},
  };

  test('Veículos antigos abrem com uma pasta vazia', () {
    final antigo = Veiculo.fromJson({'nome': 'Moto'});
    expect(antigo.documentos, isEmpty);
    expect(antigo.toJson().containsKey('documentos'), isFalse);
    final dados = conteudo()
      ..['veiculos'] = [antigo.toJson()]
      ..['documentos'] = <String, String>{};
    expect(
      lerCopiaSeguranca(codificarCopiaSeguranca(dados)).numeroDocumentosNaPasta,
      0,
    );
  });

  test('Todas as alterações ao veículo preservam a pasta', () {
    final original = veiculo();
    final atualizado = original
        .comRevisoes([])
        .comManutencoes([])
        .comUtilizacao(original.utilizacao)
        .comDespesas([]);
    expect(atualizado.toJson(), original.toJson());
    expect(atualizado.comDocumentos([]).documentos, isEmpty);
    expect(original.documentos, hasLength(1));
  });

  test('Rejeita documentos repetidos e pastas inválidas antes de guardar', () {
    final dados = veiculo().toJson();
    for (final documentos in [
      'inválidos',
      [registo().toJson(), registo().toJson()],
      List.generate(
        limiteDocumentosPorVeiculo + 1,
        (i) => registo(id: 'd$i').toJson(),
      ),
    ]) {
      expect(
        () => Veiculo.fromJson({...dados, 'documentos': documentos}),
        throwsFormatException,
      );
    }
  });

  test('Cópia conserva a pasta e confirma os bytes associados', () {
    final copia = lerCopiaSeguranca(codificarCopiaSeguranca(conteudo()));
    expect(copia.numeroDocumentosNaPasta, 1);
    expect(copia.veiculos.single.toJson(), veiculo().toJson());
    expect(copia.documentos['documento-original'], documentoCopia());
  });

  test('Recusa cópia se faltar um documento da pasta ou não corresponder aos metadados', () {
    for (final documentos in [
      <String, String>{},
      {'documento-original': base64Encode(fotografiaCopia())},
      {
        'documento-original': base64Encode([...documentoCopia(), 32]),
      },
      {
        'documento-original': base64Encode(documentoCopia()),
        'extra': base64Encode(documentoCopia()),
      },
    ]) {
      final dados = conteudo()..['documentos'] = documentos;
      expect(
        () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
    }
  });

  test('Exporta e restaura novos IDs para ficheiros da pasta', () async {
    final documentos = DocumentosMemoriaCopia()
      ..dados['documento-original'] = documentoCopia();
    final servico = ServicoCopiasSeguranca(
      fotos: FotosMemoriaCopia(),
      documentos: documentos,
    );
    final copia = lerCopiaSeguranca(await servico.exportar([veiculo()]));
    var gravou = false;
    final restaurados = await servico.restaurar(
      copia,
      guardar: (lista) async {
        gravou = true;
        final id = lista.single.documentos.single.ficheiro.id;
        expect(id, isNot('documento-original'));
        expect(documentos.dados[id], documentoCopia());
        expect(documentos.dados.containsKey('documento-original'), isTrue);
      },
    );
    expect(gravou, isTrue);
    final relida = lerCopiaSeguranca(await servico.exportar(restaurados));
    expect(relida.veiculos.single.documentos.single.id, 'pasta-1');
    expect(
      relida.veiculos.single.documentos.single.validade,
      DateTime(2030, 4, 20),
    );
  });

  test(
    'Partilha de ficheiro entre pasta e intervenção é preservada no restauro',
    () async {
      final original = veiculoCopia(fotoId: '').comDocumentos([registo()]);
      final documentos = DocumentosMemoriaCopia()
        ..dados['documento-original'] = documentoCopia();
      final servico = ServicoCopiasSeguranca(
        fotos: FotosMemoriaCopia(),
        documentos: documentos,
      );
      final copia = lerCopiaSeguranca(await servico.exportar([original]));
      expect(copia.documentos, hasLength(1));
      final restaurados = await servico.restaurar(copia, guardar: (_) async {});
      final v = restaurados.single;
      expect(v.documentos.single.ficheiro.id, v.revisoes.single.anexo!.id);
      expect(v.ficheirosDocumentos, hasLength(2));
      expect(documentos.tentativas, 1);
    },
  );

  test(
    'Uma falha ao guardar o restauro limpa apenas os ficheiros novos',
    () async {
      final documentos = DocumentosMemoriaCopia()
        ..dados['documento-original'] = documentoCopia();
      final servico = ServicoCopiasSeguranca(
        fotos: FotosMemoriaCopia(),
        documentos: documentos,
      );
      await expectLater(
        servico.restaurar(
          lerCopiaSeguranca(codificarCopiaSeguranca(conteudo())),
          guardar: (_) async {
            throw StateError('Falha dos metadados');
          },
        ),
        throwsStateError,
      );
      expect(documentos.dados.keys, ['documento-original']);
      final restaurados = await servico.restaurar(
        lerCopiaSeguranca(codificarCopiaSeguranca(conteudo())),
        guardar: (_) async {},
      );
      expect(restaurados.single.documentos, hasLength(1));
    },
  );
}
