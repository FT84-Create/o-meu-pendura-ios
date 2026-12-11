import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/revisao.dart';

import '../tool/preparar_historico.dart';

void main() {
  test('Lê veículos antigos sem histórico e conserva os restantes campos', () {
    final antigo = Veiculo.fromJson({'nome': 'Moto', 'matricula': 'AA-00-BB'});
    expect(antigo.revisoes, isEmpty);
    expect(antigo.toJson().containsKey('revisoes'), isFalse);
    final comHistorico = antigo.comRevisoes([
      Revisao(id: 'r1', titulo: 'Óleo', data: DateTime(2026, 11, 19)),
    ]);
    expect(comHistorico.nome, 'Moto');
    expect(comHistorico.matricula, 'AA-00-BB');
    expect(antigo.revisoes, isEmpty);
    expect(comHistorico.revisoes, hasLength(1));
  });

  test('Guarda histórico, cêntimos e referência do documento em JSON', () {
    final veiculo = Veiculo(
      nome: 'BMW',
      matricula: 'AA-00-BB',
      fotoId: 'foto1',
      revisoes: [
        Revisao(
          id: 'r1',
          titulo: 'Revisão anual',
          data: DateTime(2026, 11, 19),
          quilometros: 169500,
          valorCentimos: 24590,
          materiais: 'Óleo 5W-30\nFiltro',
          trabalhos: 'Substituição do óleo',
          oficina: 'Oficina Exemplo',
          numeroFatura: 'FT 2026/12',
          observacoes: 'Guardar garantia',
          textoDocumento: 'Texto original',
          anexo: const AnexoRevisao(
            id: 'doc1',
            nome: 'fatura.pdf',
            tipo: TipoDocumentoRevisao.pdf,
            tamanho: 1234,
          ),
        ),
      ],
    );
    final json = jsonEncode(veiculo.toJson());
    final relido = Veiculo.fromJson(jsonDecode(json));
    expect(relido.revisoes.single.valorCentimos, 24590);
    expect(relido.revisoes.single.quilometros, 169500);
    expect(relido.revisoes.single.materiais, 'Óleo 5W-30\nFiltro');
    expect(relido.revisoes.single.anexo!.id, 'doc1');
    expect(relido.fotoId, 'foto1');
    expect(relido.toJson(), veiculo.toJson());
    expect(json, isNot(contains('base64')));
  });

  test(
    'Rejeita histórico malformado em vez de o substituir por uma lista vazia',
    () {
      expect(
        () => Veiculo.fromJson({'nome': 'BMW', 'revisoes': 'inválido'}),
        throwsFormatException,
      );
      expect(
        () => Veiculo.fromJson({
          'nome': 'BMW',
          'revisoes': [{}],
        }),
        throwsFormatException,
      );
    },
  );

  test('Rejeita datas inexistentes e valores negativos no histórico', () {
    final dados = Revisao(
      id: 'r',
      titulo: 'Revisão',
      data: DateTime(2026, 11, 19),
    ).toJson();
    expect(
      () => Revisao.fromJson({...dados, 'data': '2026-02-30'}),
      throwsFormatException,
    );
    expect(
      () => Revisao.fromJson({...dados, 'quilometros': -1}),
      throwsFormatException,
    );
    expect(
      () => Revisao.fromJson({...dados, 'valorCentimos': 4.2}),
      throwsFormatException,
    );
  });

  test('Reconhece datas portuguesas estritas, incluindo ano bissexto', () {
    expect(lerDataRevisao('29/02/2024'), DateTime(2024, 2, 29));
    expect(lerDataRevisao('31/02/2026'), isNull);
    expect(lerDataRevisao('29/02/2026'), isNull);
    expect(lerDataRevisao('19-11-2026'), DateTime(2026, 11, 19));
    expect(lerDataRevisao('19.11.2026'), DateTime(2026, 11, 19));
  });

  test('Lê quilómetros sem confundir casas decimais com milhares', () {
    expect(lerQuilometros('169.500'), 169500);
    expect(lerQuilometros('169 500'), 169500);
    expect(lerQuilometros('0'), 0);
    expect(lerQuilometros('169,5'), isNull);
    expect(lerQuilometros('-1'), isNull);
  });

  test('Converte euros para cêntimos sem erros de ponto flutuante', () {
    expect(lerValorCentimos('245,90'), 24590);
    expect(lerValorCentimos('1.234,56 €'), 123456);
    expect(lerValorCentimos('0,01'), 1);
    expect(lerValorCentimos('12.50'), 1250);
    expect(lerValorCentimos('12,5'), 1250);
    expect(lerValorCentimos('-5'), isNull);
    expect(lerValorCentimos('1,234'), isNull);
    expect(formatarValorRevisao(24590), '245,90 €');
  });

  test('Sugere dados explícitos de uma fatura portuguesa', () {
    final sugestoes = sugerirDadosRevisao('''
Oficina: Auto Exemplo
Fatura: FT 2026/12
Data da fatura: 19/11/2026
Quilometragem: 169.500 km
Trabalhos: substituição do óleo
Óleo 5W-30 5L 58,00
Filtro de óleo 12,00
Subtotal 199,92
Total IVA 45,98
TOTAL A PAGAR 245,90 €
''');
    expect(sugestoes.data, DateTime(2026, 11, 19));
    expect(sugestoes.quilometros, 169500);
    expect(sugestoes.valorCentimos, 24590);
    expect(sugestoes.oficina, 'Auto Exemplo');
    expect(sugestoes.numeroFatura, 'FT 2026/12');
    expect(sugestoes.materiais, contains('Filtro de óleo'));
    expect(sugestoes.trabalhos, contains('substituição'));
  });

  test(
    'Não utiliza o intervalo da próxima revisão como quilometragem atual',
    () {
      final sugestoes = sugerirDadosRevisao(
        'KM: 169500\nPróxima revisão: 190000 km',
      );
      expect(sugestoes.quilometros, 169500);
      expect(
        sugerirDadosRevisao('Próxima revisão: 190000 km').quilometros,
        isNull,
      );
    },
  );

  test('Deixa por preencher valores e quilómetros contraditórios', () {
    final sugestoes = sugerirDadosRevisao(
      'KM: 169500\nKM: 170000\nTOTAL 245,90 €\nTOTAL 250,00 €',
    );
    expect(sugestoes.quilometros, isNull);
    expect(sugestoes.valorCentimos, isNull);
  });

  test('Não considera NIF, litros e taxas de IVA como km ou preço total', () {
    final sugestoes = sugerirDadosRevisao(
      'NIF: 123456789\nÓleo 5W-30 5L\nIVA 23%\nSubtotal 200,00\nTotal IVA 46,00',
    );
    expect(sugestoes.quilometros, isNull);
    expect(sugestoes.valorCentimos, isNull);
    expect(sugestoes.data, isNull);
  });

  test(
    'Rejeita metadados de documentos demasiado grandes ou de tipo desconhecido',
    () {
      final dados = {
        'id': 'd',
        'nome': 'fatura.pdf',
        'tipo': 'pdf',
        'tamanho': 123,
      };
      expect(
        () => AnexoRevisao.fromJson({
          ...dados,
          'tamanho': limiteDocumentoRevisao + 1,
        }),
        throwsFormatException,
      );
      expect(
        () => AnexoRevisao.fromJson({...dados, 'tipo': 'exe'}),
        throwsFormatException,
      );
    },
  );

  test('Configura recursos OCR preservando dependências e imagens existentes', () {
    const original =
        'name: o_meu_pendura\ndependencies:\n  material_ui: ^1.11.1\n'
        'flutter:\n  uses-material-design: true\n  assets:\n    - assets/inicio/\n';
    final alterado = configurarHistorico(original);
    expect(alterado, contains('  material_ui: ^1.11.1'));
    expect(alterado, contains('    - assets/inicio/'));
    expect(alterado, contains('    - assets/tessdata/'));
    expect(alterado, contains('    - assets/tessdata_config.json'));
    expect(configurarHistorico(alterado), alterado);
  });

  test('Configuração OCR mantém CRLF e reconhece recursos entre aspas', () {
    const original =
        'flutter:\r\n  assets:\r\n'
        '    - "assets/tessdata/"\r\n    - "assets/tessdata_config.json"\r\n';
    expect(configurarHistorico(original), original);
  });

  test(
    'Configuração OCR recusa YAML que não reconhece sem alterar o original',
    () {
      const original = 'flutter:\n  assets: [assets/inicio/]\n';
      expect(() => configurarHistorico(original), throwsFormatException);
      expect(
        () => configurarHistorico('dependencies:\n  flutter: any\n'),
        throwsFormatException,
      );
    },
  );
}
