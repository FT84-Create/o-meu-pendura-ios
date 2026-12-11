import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import 'package:o_meu_pendura/copia_seguranca.dart';
import 'package:o_meu_pendura/documento_veiculo.dart';
import 'package:o_meu_pendura/garagem_storage.dart';
import 'package:o_meu_pendura/gestor_notificacoes.dart';
import 'package:o_meu_pendura/limpeza_dados_conta.dart';
import 'package:o_meu_pendura/perfil_local.dart';
import 'package:o_meu_pendura/revisao.dart';

import 'apoio_copias.dart';

void main() {
  late FotosMemoriaCopia fotos;
  late DocumentosMemoriaCopia documentos;
  late LimpezaDadosConta limpeza;
  late SharedPreferencesAsync preferencias;
  late GaragemStorage conta;

  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
    preferencias = SharedPreferencesAsync();
    conta = GaragemStorage(utilizadorId: 'conta-a');
    fotos = FotosMemoriaCopia();
    documentos = DocumentosMemoriaCopia();
    limpeza = LimpezaDadosConta(fotos: fotos, documentos: documentos);
  });

  Future<void> prepararDados() async {
    fotos.dados['foto-original'] = fotografiaCopia();
    documentos.dados['documento-original'] = documentoCopia();
    documentos.dados['documento-pasta'] = documentoCopia();
    final dados = veiculoCopia().toJson();
    dados['documentos'] = [
      DocumentoVeiculo(
        id: 'documento-1',
        titulo: 'Apólice',
        categoria: CategoriaDocumentoVeiculo.seguro,
        ficheiro: AnexoRevisao(
          id: 'documento-pasta',
          nome: 'apolice.pdf',
          tipo: TipoDocumentoRevisao.pdf,
          tamanho: documentoCopia().length,
        ),
      ).toJson(),
    ];
    await conta.guardar([Veiculo.fromJson(dados)]);
    await preferencias.setString(
      chaveLocalDoPerfil(GestorNotificacoes.chave, 'conta-a'),
      '{}',
    );
  }

  test(
    'Apaga a garagem, fotografias, anexos do histórico e pasta do perfil alvo',
    () async {
      await prepararDados();
      final exportada = await ServicoCopiasSeguranca(
        fotos: fotos,
        documentos: documentos,
        prepararCopia: (dados) async => codificarCopiaSeguranca(dados),
      ).exportar(await conta.carregar());
      await GaragemStorage().guardar([
        const Veiculo(nome: 'Convidado', matricula: ''),
      ]);
      await GaragemStorage(utilizadorId: 'conta-b')
          .guardar([const Veiculo(nome: 'Outra conta', matricula: '')]);
      await preferencias.setString(
        GestorNotificacoes.chave,
        'avisos-convidado',
      );
      await preferencias.setString('preferencia-independente', 'manter');

      await limpeza.preparar('conta-a');
      await limpeza.limpar('conta-a');
      expect(await conta.carregar(), isEmpty);
      expect(await preferencias.getString(conta.chaveLocal), isNull);
      expect(
        await preferencias.getString(
          chaveLocalDoPerfil(GestorNotificacoes.chave, 'conta-a'),
        ),
        isNull,
      );
      expect(fotos.dados, isEmpty);
      expect(documentos.dados, isEmpty);
      expect((await GaragemStorage().carregar()).single.nome, 'Convidado');
      expect(
        (await GaragemStorage(utilizadorId: 'conta-b').carregar()).single.nome,
        'Outra conta',
      );
      expect(
        await preferencias.getString(GestorNotificacoes.chave),
        'avisos-convidado',
      );
      expect(
        await preferencias.getString('preferencia-independente'),
        'manter',
      );
      expect(
        await preferencias.getString(LimpezaDadosConta.chavePendentes),
        isNull,
      );
      expect(lerCopiaSeguranca(exportada).veiculos, hasLength(1));
    },
  );

  test(
    'Preserva ficheiros que continuam referidos por convidado ou outra conta',
    () async {
      await prepararDados();
      await GaragemStorage().guardar([veiculoCopia()]);
      await limpeza.limpar('conta-a');
      expect(fotos.dados.keys, contains('foto-original'));
      expect(documentos.dados.keys, contains('documento-original'));
      expect(documentos.dados.keys, isNot(contains('documento-pasta')));
      expect(await conta.carregar(), isEmpty);
      expect(await GaragemStorage().carregar(), hasLength(1));
    },
  );

  test('Uma falha de ficheiro fica pendente e pode ser concluída depois de reiniciar', () async {
    await prepararDados();
    fotos.falharLimpeza = true;
    await expectLater(limpeza.limpar('conta-a'), throwsStateError);
    expect(limpeza.temPendentes, isTrue);
    expect(
      await preferencias.getString(LimpezaDadosConta.chavePendentes),
      contains('conta-a'),
    );
    expect(await conta.carregar(), hasLength(1));
    fotos.falharLimpeza = false;
    final reiniciada = LimpezaDadosConta(fotos: fotos, documentos: documentos);
    expect(await reiniciada.concluirPendentes(), isTrue);
    expect(reiniciada.temPendentes, isFalse);
    expect(await conta.carregar(), isEmpty);
    expect(fotos.dados, isEmpty);
    expect(documentos.dados, isEmpty);
  });

  test(
    'Uma garagem ilegível interrompe a preparação sem apagar nenhum ficheiro',
    () async {
      await prepararDados();
      await preferencias.setString(
        GaragemStorage(utilizadorId: 'conta-b').chaveLocal,
        'inválido',
      );
      await expectLater(limpeza.preparar('conta-a'), throwsFormatException);
      expect(fotos.eliminados, isEmpty);
      expect(documentos.eliminados, isEmpty);
      expect(await conta.carregar(), hasLength(1));
      expect(
        await preferencias.getString(LimpezaDadosConta.chavePendentes),
        isNull,
      );
    },
  );

  test('Um UID vazio não é convertido no perfil de convidado', () async {
    await GaragemStorage().guardar([
      const Veiculo(nome: 'Manter', matricula: ''),
    ]);
    await expectLater(limpeza.limpar(''), throwsArgumentError);
    expect((await GaragemStorage().carregar()).single.nome, 'Manter');
    expect(limpeza.temPendentes, isFalse);
  });
}
