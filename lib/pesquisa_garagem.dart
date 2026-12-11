import 'idiomas_app.dart';
import 'garagem_storage.dart';
import 'tipo_veiculo.dart';

enum OrdemGaragem {
  registo('Ordem de registo'),
  prazo('Prazo mais urgente'),
  inspecao('Próxima inspeção'),
  seguro('Próximo seguro'),
  manutencao('Próxima manutenção');

  const OrdemGaragem(this._rotulo);

  final String _rotulo;
  String get rotulo => t(_rotulo);
}

List<int> indicesVisiveisGaragem(
  List<Veiculo> veiculos, {
  required String pesquisa,
  required TipoVeiculo? tipo,
  required OrdemGaragem ordem,
}) {
  final nome = _normalizarNome(pesquisa);
  final matricula = _normalizarMatricula(pesquisa);
  final indices = [
    for (final (indice, veiculo) in veiculos.indexed)
      if ((tipo == null || tipo == veiculo.tipo) &&
          (nome.isEmpty ||
              _normalizarNome(veiculo.nome).contains(nome) ||
              (matricula.isNotEmpty &&
                  _normalizarMatricula(veiculo.matricula).contains(matricula))))
        indice,
  ];
  if (ordem == OrdemGaragem.registo) {
    return indices;
  }

  final prazos = {
    for (final indice in indices) indice: _prazo(veiculos[indice], ordem),
  };
  indices.sort((a, b) {
    final prazoA = prazos[a], prazoB = prazos[b];
    if (prazoA == null) {
      return prazoB == null ? a.compareTo(b) : 1;
    }
    if (prazoB == null) {
      return -1;
    }
    final porData = prazoA.compareTo(prazoB);
    return porData == 0 ? a.compareTo(b) : porData;
  });
  return indices;
}

DateTime? _prazo(Veiculo veiculo, OrdemGaragem ordem) => switch (ordem) {
  OrdemGaragem.registo => null,
  OrdemGaragem.inspecao => veiculo.proximaInspecao,
  OrdemGaragem.seguro => veiculo.seguroAte,
  OrdemGaragem.manutencao => _primeiraData(
    veiculo.manutencoes.map((plano) => plano.data),
  ),
  OrdemGaragem.prazo => _primeiraData([
    veiculo.proximaInspecao,
    veiculo.seguroAte,
    ...veiculo.manutencoes.map((plano) => plano.data),
  ]),
};

DateTime? _primeiraData(Iterable<DateTime?> datas) {
  DateTime? primeira;
  for (final data in datas) {
    if (data != null && (primeira == null || data.isBefore(primeira))) {
      primeira = data;
    }
  }
  return primeira;
}

final _espacos = RegExp(r'\s+');
final _separadoresMatricula = RegExp(r'[^a-z0-9]');
final _acentos = {
  RegExp('[àáâãä]'): 'a',
  RegExp('[èéêë]'): 'e',
  RegExp('[ìíîï]'): 'i',
  RegExp('[òóôõö]'): 'o',
  RegExp('[ùúûü]'): 'u',
  RegExp('ç'): 'c',
  RegExp(r'[\u0300-\u036f]'): '',
};

String _normalizarNome(String texto) {
  var nome = texto.trim().toLowerCase().replaceAll(_espacos, ' ');
  for (final MapEntry(key: acento, value: letra) in _acentos.entries) {
    nome = nome.replaceAll(acento, letra);
  }
  return nome;
}

String _normalizarMatricula(String texto) =>
    texto.toLowerCase().replaceAll(_separadoresMatricula, '');
