import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/garagem_convidado.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/perfil_local.dart';

import 'apoio_copias.dart';

final class _FalhaGravacaoConta extends InMemorySharedPreferencesAsync {
  _FalhaGravacaoConta() : super.empty();
  @override
  Future<bool> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) {
    if (key.contains('.conta.')) {
      throw StateError('Falha de gravação simulada.');
    }
    return super.setString(key, value, options);
  }
}

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  test('Preserva a chave antiga para convidado e isola cada UID', () async {
    final convidado = GaragemStorage();
    final a = GaragemStorage(utilizadorId: 'a');
    final b = GaragemStorage(utilizadorId: 'b');
    await convidado.guardar([const Veiculo(nome: 'Convidado', matricula: '')]);
    await a.guardar([const Veiculo(nome: 'Conta A', matricula: '')]);
    expect(convidado.chaveLocal, GaragemStorage.chave);
    expect((await convidado.carregar()).single.nome, 'Convidado');
    expect((await a.carregar()).single.nome, 'Conta A');
    expect(await b.carregar(), isEmpty);
    expect(
      await SharedPreferencesAsync().getString(GaragemStorage.chave),
      contains('Convidado'),
    );
    expect(
      chaveLocalDoPerfil('base', 'a/b'),
      isNot(chaveLocalDoPerfil('base', 'a?b')),
    );
    expect(() => chaveLocalDoPerfil('base', ''), throwsArgumentError);
  });

  Future<(FotosMemoriaCopia, DocumentosMemoriaCopia, ServicoCopiasSeguranca)>
  preparar() async {
    final fotos = FotosMemoriaCopia()
      ..dados['foto-original'] = fotografiaCopia();
    final documentos = DocumentosMemoriaCopia()
      ..dados['documento-original'] = documentoCopia();
    await GaragemStorage().guardar([veiculoCopia()]);
    final servico = ServicoCopiasSeguranca(
      fotos: fotos,
      documentos: documentos,
      prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
    );
    return (fotos, documentos, servico);
  }

  test(
    'Copia os veículos e clona os anexos sem apagar a garagem de convidado',
    () async {
      final (fotos, documentos, servico) = await preparar();
      expect(
        await copiarGaragemConvidado(
          utilizadorId: 'a',
          servico: servico,
          sessaoValida: () => true,
        ),
        1,
      );
      final origem = (await GaragemStorage().carregar()).single;
      final destino = (await GaragemStorage(
        utilizadorId: 'a',
      ).carregar()).single;
      expect(origem.fotoId, 'foto-original');
      expect(destino.fotoId, isNot(origem.fotoId));
      expect(
        destino.revisoes.single.anexo!.id,
        isNot(origem.revisoes.single.anexo!.id),
      );
      await fotos.eliminar(destino.fotoId);
      await documentos.eliminar(destino.revisoes.single.anexo!.id);
      expect(await fotos.ler(origem.fotoId), isNotNull);
      expect(await documentos.ler(origem.revisoes.single.anexo!.id), isNotNull);
    },
  );

  test('Não substitui uma garagem de conta com veículos', () async {
    final (_, _, servico) = await preparar();
    final destino = GaragemStorage(utilizadorId: 'a');
    await destino.guardar([const Veiculo(nome: 'Já guardado', matricula: '')]);
    await expectLater(
      copiarGaragemConvidado(
        utilizadorId: 'a',
        servico: servico,
        sessaoValida: () => true,
      ),
      throwsStateError,
    );
    expect((await destino.carregar()).single.nome, 'Já guardado');
  });

  test('Uma sessão alterada não recebe uma importação', () async {
    final (_, _, servico) = await preparar();
    await expectLater(
      copiarGaragemConvidado(
        utilizadorId: 'a',
        servico: servico,
        sessaoValida: () => false,
      ),
      throwsStateError,
    );
    expect(await GaragemStorage(utilizadorId: 'a').carregar(), isEmpty);
    expect(await GaragemStorage().carregar(), hasLength(1));
  });

  test(
    'Falhar a gravação limpa os novos anexos e mantém os originais',
    () async {
      SharedPreferencesAsyncPlatform.instance = _FalhaGravacaoConta();
      final (fotos, documentos, servico) = await preparar();
      await expectLater(
        copiarGaragemConvidado(
          utilizadorId: 'a',
          servico: servico,
          sessaoValida: () => true,
        ),
        throwsStateError,
      );
      expect(fotos.dados.keys, ['foto-original']);
      expect(documentos.dados.keys, ['documento-original']);
      expect(await GaragemStorage(utilizadorId: 'a').carregar(), isEmpty);
      expect(await GaragemStorage().carregar(), hasLength(1));
    },
  );
}
