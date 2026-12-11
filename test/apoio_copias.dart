import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:o_meu_pendura/documentos_revisao.dart';
import 'package:o_meu_pendura/formato_copia.dart';
import 'package:o_meu_pendura/fotografias.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/revisao.dart';
import 'package:o_meu_pendura/tipo_veiculo.dart';

class FicheirosMemoriaCopia {
  FicheirosMemoriaCopia(this.prefixo);
  final String prefixo;
  final dados = <String, Uint8List>{};
  final eliminados = <String>[];
  int tentativas = 0;
  int? falharNaTentativa;
  bool falharLimpeza = false;
  Completer<void>? pendente;

  Future<Uint8List?> ler(String id) async => dados[id];

  Future<String> guardar(Uint8List bytes) async {
    tentativas++;
    await pendente?.future;
    if (tentativas == falharNaTentativa) throw StateError('Falha de ficheiro');
    var numero = tentativas;
    while (dados.containsKey('$prefixo-$numero')) {
      numero++;
    }
    final id = '$prefixo-$numero';
    dados[id] = Uint8List.fromList(bytes);
    return id;
  }

  Future<void> eliminar(String id) async {
    if (falharLimpeza) throw StateError('Falha de limpeza');
    eliminados.add(id);
    dados.remove(id);
  }
}

class FotosMemoriaCopia extends FicheirosMemoriaCopia
    implements ArmazenamentoFotos {
  FotosMemoriaCopia() : super('nova-foto');
  @override
  Future<Uint8List?> lerRecuperada() async => null;
  @override
  Future<void> eliminarRecuperada() async {}
}

class DocumentosMemoriaCopia extends FicheirosMemoriaCopia
    implements ArmazenamentoDocumentosRevisao {
  DocumentosMemoriaCopia() : super('novo-documento');
}

Uint8List fotografiaCopia() => img.encodePng(img.Image(width: 12, height: 8));
Uint8List documentoCopia() =>
    Uint8List.fromList(utf8.encode('%PDF-1.4\nFatura de demonstração'));

Veiculo veiculoCopia({
  String fotoId = 'foto-original',
  bool comDocumento = true,
}) => Veiculo(
  nome: 'BMW 318d',
  matricula: 'AA-00-BB',
  tipo: TipoVeiculo.automovel,
  numeroIdentificacao: 'WBA12345678901234',
  seguroAte: DateTime(2027, 7, 16),
  proximaInspecao: DateTime(2027, 4, 20),
  fotoId: fotoId,
  revisoes: [
    Revisao(
      id: 'intervencao-1',
      titulo: 'Troca de pneus',
      data: DateTime(2026, 11, 19),
      quilometros: 170500,
      oficina: 'Oficina Exemplo',
      trabalhos: 'Substituição dos pneus dianteiros',
      materiais: '2 pneus 225/50 R17',
      valorCentimos: 24590,
      numeroFatura: 'FT 2026/123',
      observacoes: 'Inclui equilibragem',
      textoDocumento: 'Texto extraído da fatura',
      anexo: comDocumento
          ? AnexoRevisao(
              id: 'documento-original',
              nome: 'fatura.pdf',
              tipo: TipoDocumentoRevisao.pdf,
              tamanho: documentoCopia().length,
            )
          : null,
    ),
  ],
);

Map<String, Object> conteudoCopia({List<Veiculo>? veiculos}) => {
  'criadoEm': DateTime.utc(2026, 11, 21, 12).toIso8601String(),
  'veiculos': (veiculos ?? [veiculoCopia()]).map((v) => v.toJson()).toList(),
  'fotografias': {'foto-original': base64Encode(fotografiaCopia())},
  'documentos': {'documento-original': base64Encode(documentoCopia())},
};

Uint8List ficheiroCopiaTeste() => codificarConteudoCopia(conteudoCopia());
