import 'idiomas_app.dart';

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'documentos_revisao.dart';
import 'fotografias.dart';
import 'garagem_storage.dart';
import 'gestor_notificacoes.dart';
import 'perfil_local.dart';

/// Limpa só o perfil indicado neste aparelho. Os ficheiros originais, cópias
/// exportadas e garagens de outros aparelhos não pertencem a este armazenamento.
class LimpezaDadosConta {
  LimpezaDadosConta({
    this.fotos = const FotosLocais(),
    this.documentos = const DocumentosRevisaoLocais(),
  });

  static const chavePendentes = 'o_meu_pendura.eliminacoes_pendentes.v1';
  final ArmazenamentoFotos fotos;
  final ArmazenamentoDocumentosRevisao documentos;
  final _preferencias = SharedPreferencesAsync();
  final _pendentesEmMemoria = <String>{};
  Future<void> _fila = Future.value();

  bool get temPendentes => _pendentesEmMemoria.isNotEmpty;

  Future<T> _serializar<T>(Future<T> Function() acao) {
    final tarefa = _fila.then((_) => acao());
    _fila = tarefa.then<void>((_) {}, onError: (Object _) {});
    return tarefa;
  }

  Future<Set<String>> _lerPendentes() async {
    final texto = await _preferencias.getString(chavePendentes);
    if (texto == null) return {..._pendentesEmMemoria};
    final dados = jsonDecode(texto);
    if (dados is! List || dados.any((id) => id is! String)) {
      throw FormatException(t("Registo de limpeza inválido."));
    }
    final ids = dados.cast<String>().toSet();
    for (final id in ids) {
      chaveLocalDoPerfil(GaragemStorage.chave, id);
    }
    _pendentesEmMemoria.addAll(ids);
    return {..._pendentesEmMemoria};
  }

  Future<void> _guardarPendentes(Set<String> ids) async {
    if (ids.isEmpty) {
      await _preferencias.remove(chavePendentes);
    } else {
      await _preferencias.setString(chavePendentes, jsonEncode(ids.toList()));
    }
    _pendentesEmMemoria
      ..clear()
      ..addAll(ids);
  }

  Future<List<Veiculo>> _lerGaragem(String chave) async {
    final texto = await _preferencias.getString(chave);
    if (texto == null) return [];
    final dados = jsonDecode(texto);
    if (dados is! List) throw FormatException(t("Garagem inválida."));
    return dados.map((dado) => Veiculo.fromJson(dado)).toList();
  }

  Future<({Set<String> fotos, Set<String> documentos})> _candidatos(
    String id,
  ) async {
    final chave = chaveLocalDoPerfil(GaragemStorage.chave, id);
    final veiculos = await _lerGaragem(chave);
    final fotosPerfil = <String>{
      for (final v in veiculos)
        if (v.fotoId.isNotEmpty) v.fotoId,
    };
    final documentosPerfil = <String>{
      for (final v in veiculos)
        for (final d in v.ficheirosDocumentos) d.id,
    };
    final chaves = await _preferencias.getKeys();
    for (final outra in chaves) {
      if (outra == chave ||
          (outra != GaragemStorage.chave &&
              !outra.startsWith('${GaragemStorage.chave}.conta.'))) {
        continue;
      }
      // Uma referência partilhada continua a pertencer ao outro perfil.
      // Se alguma garagem estiver ilegível, interrompe antes de apagar.
      for (final v in await _lerGaragem(outra)) {
        fotosPerfil.remove(v.fotoId);
        for (final d in v.ficheirosDocumentos) {
          documentosPerfil.remove(d.id);
        }
      }
    }
    return (fotos: fotosPerfil, documentos: documentosPerfil);
  }

  Future<void> preparar(String utilizadorId) => _serializar(() async {
    await _candidatos(utilizadorId);
    await _lerPendentes();
  });

  /// Chamar apenas depois da confirmação de eliminação da conta no servidor.
  Future<void> limpar(String utilizadorId) =>
      _serializar(() => _limpar(utilizadorId));

  Future<void> _limpar(String utilizadorId) async {
    final garagem = chaveLocalDoPerfil(GaragemStorage.chave, utilizadorId);
    final avisos = chaveLocalDoPerfil(GestorNotificacoes.chave, utilizadorId);
    _pendentesEmMemoria.add(utilizadorId);
    final pendentes = await _lerPendentes();
    pendentes.add(utilizadorId);
    await _guardarPendentes(pendentes);
    final ficheiros = await _candidatos(utilizadorId);
    for (final id in ficheiros.fotos) {
      await fotos.eliminar(id);
    }
    for (final id in ficheiros.documentos) {
      await documentos.eliminar(id);
    }
    // Mantém as referências até todos os anexos serem apagados. Assim, uma
    // tentativa interrompida pode repetir a limpeza, incluindo após reiniciar.
    await _preferencias.remove(avisos);
    await _preferencias.remove(garagem);
    final restantes = await _lerPendentes();
    restantes.remove(utilizadorId);
    await _guardarPendentes(restantes);
  }

  Future<bool> concluirPendentes() => _serializar(() async {
    final pendentes = await _lerPendentes();
    var concluiu = true;
    for (final id in pendentes) {
      try {
        await _limpar(id);
      } catch (_) {
        concluiu = false;
      }
    }
    return concluiu;
  });
}
