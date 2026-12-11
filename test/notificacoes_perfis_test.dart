import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/gestor_notificacoes.dart';
import 'package:o_meu_pendura/perfil_local.dart';
import 'package:o_meu_pendura/planeador_avisos.dart';
import 'package:o_meu_pendura/servico_avisos.dart';

class _AvisosPerfis implements BackendAvisos {
  final agendados = <AvisoPlaneado>[];
  int pedidos = 0;
  @override
  bool get suportado => true;
  @override
  bool get abriuPorAviso => false;
  @override
  Future<void> iniciar(void Function() onAbrir) async {}
  @override
  Future<String> fusoHorario() async => 'Europe/Lisbon';
  @override
  Future<bool> autorizado() async => true;
  @override
  Future<bool> pedirPermissao() async {
    pedidos++;
    return true;
  }

  @override
  Future<void> cancelarPendentes() async => agendados.clear();
  @override
  Future<void> agendar(AvisoPlaneado aviso) async => agendados.add(aviso);
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('Trocar de perfil substitui os avisos sem pedir permissão', () async {
    final backend = _AvisosPerfis();
    final gestor = GestorNotificacoes(backend);
    final data = DateTime.now().add(const Duration(days: 10));
    await GaragemStorage().guardar([
      Veiculo(nome: 'Convidado', matricula: '', seguroAte: data),
    ]);
    await GaragemStorage(utilizadorId: 'a')
        .guardar([Veiculo(nome: 'Conta A', matricula: '', seguroAte: data)]);
    final prefs = SharedPreferencesAsync();
    final ativas = jsonEncode(const PreferenciasAvisos(ativas: true).toJson());
    await prefs.setString(GestorNotificacoes.chave, ativas);
    await prefs.setString(
      chaveLocalDoPerfil(GestorNotificacoes.chave, 'a'),
      ativas,
    );
    await gestor.sincronizar();
    expect(backend.agendados, isNotEmpty);
    expect(
      backend.agendados.every((a) => a.titulo == 'Convidado · Seguro'),
      isTrue,
    );
    await gestor.alterarPerfil('a');
    expect(backend.agendados, isNotEmpty);
    expect(
      backend.agendados.every((a) => a.titulo == 'Conta A · Seguro'),
      isTrue,
    );
    await gestor.alterarPerfil(null);
    expect(backend.agendados, isNotEmpty);
    expect(
      backend.agendados.every((a) => a.titulo == 'Convidado · Seguro'),
      isTrue,
    );
    expect(backend.pedidos, 0);
    gestor.dispose();
  });
}
