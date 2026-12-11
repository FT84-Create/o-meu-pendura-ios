import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/formato_copia.dart';
import 'package:o_meu_pendura/garagem_storage.dart';

import 'apoio_copias.dart';

void main() {
  late FotosMemoriaCopia fotos;
  late DocumentosMemoriaCopia documentos;
  late ServicoCopiasSeguranca servico;

  setUp(() {
    fotos = FotosMemoriaCopia();
    documentos = DocumentosMemoriaCopia();
    servico = ServicoCopiasSeguranca(fotos: fotos, documentos: documentos);
  });

  test('Preserva todos os dados, datas, cêntimos e ficheiros originais', () {
    final copia = lerCopiaSeguranca(ficheiroCopiaTeste());
    expect(copia.veiculos.single.toJson(), veiculoCopia().toJson());
    expect(copia.criadoEm, DateTime.utc(2026, 11, 21, 12));
    expect(copia.numeroIntervencoes, 1);
    expect(copia.fotografias['foto-original'], fotografiaCopia());
    expect(copia.documentos['documento-original'], documentoCopia());
    expect(() => copia.fotografias.clear(), throwsUnsupportedError);
    expect(
      () => copia.fotografias.values.single[0] = 0,
      throwsUnsupportedError,
    );
  });

  test('Exporta e relê veículos sem histórico nem fotografias', () async {
    const antigo = Veiculo(nome: 'Bicicleta', matricula: '');
    final bytes = await servico.exportar([antigo]);
    final copia = lerCopiaSeguranca(bytes);
    expect(copia.veiculos.single.toJson(), antigo.toJson());
    expect(copia.fotografias, isEmpty);
    expect(copia.documentos, isEmpty);
  });

  test(
    'Exporta ficheiros partilhados uma única vez e preserva as referências',
    () async {
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      final veiculos = [veiculoCopia(), veiculoCopia()];
      final agora = DateTime.utc(2026, 11, 21, 12);
      final bytes = await servico.exportar(veiculos, agora: agora);
      final copia = lerCopiaSeguranca(bytes);
      final imediato = ServicoCopiasSeguranca(
        fotos: fotos,
        documentos: documentos,
        prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
      );
      expect(await imediato.exportar(veiculos, agora: agora), bytes);
      expect(copia.veiculos, hasLength(2));
      expect(copia.numeroIntervencoes, 2);
      expect(copia.fotografias, hasLength(1));
      expect(copia.documentos, hasLength(1));
    },
  );

  test('Pode exportar e restaurar uma garagem vazia', () async {
    final copia = lerCopiaSeguranca(await servico.exportar([]));
    List<Veiculo>? gravados;
    await servico.restaurar(copia, guardar: (lista) async => gravados = lista);
    expect(gravados, isEmpty);
    expect(fotos.tentativas, 0);
    expect(documentos.tentativas, 0);
  });

  test('Recusa exportar se faltar uma fotografia referenciada', () async {
    await expectLater(
      servico.exportar([veiculoCopia()]),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
    expect(fotos.dados, isEmpty);
    expect(documentos.dados, isEmpty);
  });

  test('Recusa exportar se faltar uma fatura referenciada', () async {
    fotos.dados['foto-original'] = fotografiaCopia();
    await expectLater(
      servico.exportar([veiculoCopia()]),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
    expect(fotos.dados.keys, ['foto-original']);
  });

  test('Recusa ficheiros de outro formato, vazios, truncados ou com UTF-8 inválido', () {
    for (final bytes in [
      Uint8List(0),
      Uint8List.fromList([0xff, 0xfe]),
      Uint8List.fromList(utf8.encode('{"outraApp":true}')),
      ficheiroCopiaTeste().sublist(0, 40),
    ]) {
      expect(
        () => lerCopiaSeguranca(bytes),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
    }
  });

  test('Deteta alteração do conteúdo através da soma de integridade', () {
    final envelope = jsonDecode(utf8.decode(ficheiroCopiaTeste())) as Map;
    envelope['conteudo'] = (envelope['conteudo'] as String).replaceFirst(
      'BMW',
      'ABC',
    );
    final bytes = Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
    expect(() => lerCopiaSeguranca(bytes), throwsA(isA<FalhaCopiaSeguranca>()));
  });

  test('Recusa uma versão futura sem ignorar dados desconhecidos', () {
    final envelope = jsonDecode(utf8.decode(ficheiroCopiaTeste())) as Map;
    envelope['versao'] = 2;
    expect(
      () => lerCopiaSeguranca(
        Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
      ),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
    final dados = conteudoCopia();
    dados['campoFuturo'] = true;
    expect(
      () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
  });

  test(
    'Recusa fotografias ou documentos em falta e ficheiros sem referência',
    () {
      for (final chave in ['fotografias', 'documentos']) {
        final dados = conteudoCopia();
        dados[chave] = <String, String>{};
        expect(
          () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
          throwsA(isA<FalhaCopiaSeguranca>()),
        );
      }
      final dados = conteudoCopia();
      dados['fotografias'] = {
        'foto-original': base64Encode(fotografiaCopia()),
        'extra': base64Encode(fotografiaCopia()),
      };
      expect(
        () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
    },
  );

  test('Recusa base64 inválido e fotografias que não são imagens', () {
    for (final valor in [
      'não é base64!',
      base64Encode([1, 2, 3]),
    ]) {
      final dados = conteudoCopia();
      dados['fotografias'] = {'foto-original': valor};
      expect(
        () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
    }
  });

  test('Confere o tipo e o tamanho real dos anexos', () {
    final dados = conteudoCopia();
    dados['documentos'] = {
      'documento-original': base64Encode(fotografiaCopia()),
    };
    expect(
      () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
    dados['documentos'] = {
      'documento-original': base64Encode([...documentoCopia(), 32]),
    };
    expect(
      () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
  });

  test(
    'Valida datas, valores e identificadores repetidos das intervenções',
    () {
      for (final alteracao in [
        {'data': '2026-02-30'},
        {'quilometros': -1},
        {'valorCentimos': 2.5},
      ]) {
        final dados = conteudoCopia();
        final veiculo = (dados['veiculos'] as List).single as Map;
        final revisao = (veiculo['revisoes'] as List).single as Map;
        revisao.addAll(alteracao);
        expect(
          () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
          throwsA(isA<FalhaCopiaSeguranca>()),
        );
      }
      final dados = conteudoCopia();
      final veiculo = (dados['veiculos'] as List).single as Map;
      final revisoes = veiculo['revisoes'] as List;
      revisoes.add(revisoes.single);
      expect(
        () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
        throwsA(isA<FalhaCopiaSeguranca>()),
      );
    },
  );

  test('Limita o tamanho das imagens e do ficheiro importado', () {
    final dados = conteudoCopia();
    dados['fotografias'] = {
      'foto-original': base64Encode(Uint8List(512 * 1024 + 1)),
    };
    expect(
      () => lerCopiaSeguranca(codificarConteudoCopia(dados)),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
    expect(
      () => lerCopiaSeguranca(Uint8List(limiteCopiaSeguranca + 1)),
      throwsA(isA<FalhaCopiaSeguranca>()),
    );
  });

  test(
    'Restauro cria novos IDs e confirma a lista só depois dos ficheiros',
    () async {
      fotos.dados['foto-original'] = fotografiaCopia();
      documentos.dados['documento-original'] = documentoCopia();
      final copia = lerCopiaSeguranca(ficheiroCopiaTeste());
      var escritas = 0;
      final restaurados = await servico.restaurar(
        copia,
        guardar: (lista) async {
          escritas++;
          final veiculo = lista.single;
          expect(veiculo.fotoId, isNot('foto-original'));
          expect(
            veiculo.revisoes.single.anexo!.id,
            isNot('documento-original'),
          );
          expect(fotos.dados[veiculo.fotoId], fotografiaCopia());
          expect(
            documentos.dados[veiculo.revisoes.single.anexo!.id],
            documentoCopia(),
          );
          expect(fotos.dados.containsKey('foto-original'), isTrue);
          expect(documentos.dados.containsKey('documento-original'), isTrue);
        },
      );
      expect(escritas, 1);
      final relida = lerCopiaSeguranca(await servico.exportar(restaurados));
      expect(relida.veiculos.single.nome, 'BMW 318d');
      expect(relida.veiculos.single.revisoes.single.valorCentimos, 24590);
    },
  );

  test(
    'Uma falha de fotografia limpa o que foi preparado e não grava veículos',
    () async {
      final dados = conteudoCopia(
        veiculos: [
          veiculoCopia(),
          veiculoCopia(fotoId: 'segunda'),
        ],
      );
      dados['fotografias'] = {
        'foto-original': base64Encode(fotografiaCopia()),
        'segunda': base64Encode(fotografiaCopia()),
      };
      fotos.dados['atual'] = fotografiaCopia();
      fotos.falharNaTentativa = 2;
      var gravou = false;
      await expectLater(
        servico.restaurar(
          lerCopiaSeguranca(codificarConteudoCopia(dados)),
          guardar: (_) async => gravou = true,
        ),
        throwsStateError,
      );
      expect(gravou, isFalse);
      expect(fotos.dados.keys, ['atual']);
      expect(documentos.tentativas, 0);
    },
  );

  test(
    'Uma falha de documento desfaz as novas fotos e preserva os atuais',
    () async {
      fotos.dados['atual'] = fotografiaCopia();
      documentos.dados['atual'] = documentoCopia();
      documentos.falharNaTentativa = 1;
      var gravou = false;
      await expectLater(
        servico.restaurar(
          lerCopiaSeguranca(ficheiroCopiaTeste()),
          guardar: (_) async => gravou = true,
        ),
        throwsStateError,
      );
      expect(gravou, isFalse);
      expect(fotos.dados.keys, ['atual']);
      expect(documentos.dados.keys, ['atual']);
    },
  );

  test(
    'Uma falha dos metadados desfaz ficheiros novos e permite repetir',
    () async {
      fotos.dados['atual'] = fotografiaCopia();
      documentos.dados['atual'] = documentoCopia();
      final copia = lerCopiaSeguranca(ficheiroCopiaTeste());
      await expectLater(
        servico.restaurar(
          copia,
          guardar: (_) async {
            throw StateError('Falha dos metadados');
          },
        ),
        throwsStateError,
      );
      expect(fotos.dados.keys, ['atual']);
      expect(documentos.dados.keys, ['atual']);
      final restaurados = await servico.restaurar(copia, guardar: (_) async {});
      expect(restaurados, hasLength(1));
      expect(fotos.dados[restaurados.single.fotoId], fotografiaCopia());
    },
  );

  test('Uma falha na limpeza não esconde a falha inicial nem remove ficheiros atuais', () async {
    fotos.dados['atual'] = fotografiaCopia();
    fotos.falharLimpeza = true;
    final falha = StateError('Falha original');
    await expectLater(
      servico.restaurar(
        lerCopiaSeguranca(ficheiroCopiaTeste()),
        guardar: (_) async => throw falha,
      ),
      throwsA(same(falha)),
    );
    expect(fotos.dados.containsKey('atual'), isTrue);
    expect(documentos.dados, isEmpty);
  });
}
