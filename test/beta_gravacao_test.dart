import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/acesso_beta.dart';
import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/garagem_convidado.dart';
import 'package:o_meu_pendura/garagem_storage.dart';

import 'apoio_copias.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  test(
    'Autorização recusada impede gravação e conserva a garagem anterior',
    () async {
      final inicial = GaragemStorage(utilizadorId: 'a');
      await inicial.guardar([const Veiculo(nome: 'Anterior', matricula: '')]);
      final guardada = GaragemStorage(
        utilizadorId: 'a',
        antesDeGuardar: () async {
          throw const FalhaAcessoBeta('BETA terminada.');
        },
      );
      await expectLater(guardada.guardar([]), throwsA(isA<FalhaAcessoBeta>()));
      expect((await inicial.carregar()).single.nome, 'Anterior');
      expect(await GaragemStorage(utilizadorId: 'b').carregar(), isEmpty);
    },
  );
  test('BETA recusada impede restauro antes de criar ficheiros', () async {
    final fotos = FotosMemoriaCopia()
      ..dados['foto-original'] = fotografiaCopia();
    final documentos = DocumentosMemoriaCopia()
      ..dados['documento-original'] = documentoCopia();
    final servico = ServicoCopiasSeguranca(
      fotos: fotos,
      documentos: documentos,
      prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
      antesDeRestaurar: () async =>
          throw const FalhaAcessoBeta('BETA suspensa.'),
    );
    final copia = lerCopiaSeguranca(await servico.exportar([veiculoCopia()]));
    var guardou = false;
    await expectLater(
      servico.restaurar(
        copia,
        guardar: (_) async {
          guardou = true;
        },
      ),
      throwsA(isA<FalhaAcessoBeta>()),
    );
    expect(fotos.tentativas, 0);
    expect(documentos.tentativas, 0);
    expect(guardou, isFalse);
    expect(fotos.dados.keys, ['foto-original']);
  });
  test(
    'Suspensão durante clonagem reverte os novos anexos e conserva originais',
    () async {
      final fotos = FotosMemoriaCopia()
        ..dados['foto-original'] = fotografiaCopia();
      final documentos = DocumentosMemoriaCopia()
        ..dados['documento-original'] = documentoCopia();
      var verificacoes = 0;
      final servico = ServicoCopiasSeguranca(
        fotos: fotos,
        documentos: documentos,
        prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
        antesDeRestaurar: () async {
          if (++verificacoes > 1) throw const FalhaAcessoBeta('BETA suspensa.');
        },
      );
      final copia = lerCopiaSeguranca(await servico.exportar([veiculoCopia()]));
      var guardou = false;
      await expectLater(
        servico.restaurar(
          copia,
          guardar: (_) async {
            guardou = true;
          },
        ),
        throwsA(isA<FalhaAcessoBeta>()),
      );
      expect(guardou, isFalse);
      expect(fotos.tentativas, greaterThan(0));
      expect(fotos.dados.keys, ['foto-original']);
      expect(documentos.dados.keys, ['documento-original']);
    },
  );
  test(
    'Seleciona um veículo antigo mantendo toda a garagem de convidado',
    () async {
      const veiculos = [
        Veiculo(nome: 'Um', matricula: 'A'),
        Veiculo(nome: 'Dois', matricula: 'B'),
      ];
      await GaragemStorage().guardar(veiculos);
      final servico = ServicoCopiasSeguranca(
        fotos: FotosMemoriaCopia(),
        documentos: DocumentosMemoriaCopia(),
        limiteVeiculos: 1,
        prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
      );
      final n = await copiarGaragemConvidado(
        utilizadorId: 'a',
        servico: servico,
        sessaoValida: () => true,
        indiceSelecionado: 1,
        veiculoEsperado: jsonEncode(veiculos[1].toJson()),
      );
      expect(n, 1);
      expect(
        (await GaragemStorage(utilizadorId: 'a').carregar()).single.nome,
        'Dois',
      );
      expect(await GaragemStorage().carregar(), hasLength(2));
    },
  );
  test('Seleção desatualizada não copia um veículo diferente', () async {
    await GaragemStorage().guardar([
      const Veiculo(nome: 'Alterado', matricula: ''),
    ]);
    final servico = ServicoCopiasSeguranca(
      fotos: FotosMemoriaCopia(),
      documentos: DocumentosMemoriaCopia(),
      limiteVeiculos: 1,
    );
    await expectLater(
      copiarGaragemConvidado(
        utilizadorId: 'a',
        servico: servico,
        sessaoValida: () => true,
        indiceSelecionado: 0,
        veiculoEsperado: '{}',
      ),
      throwsStateError,
    );
    expect(await GaragemStorage(utilizadorId: 'a').carregar(), isEmpty);
  });
}
