import 'idiomas_app.dart';

import 'dart:convert';

import 'copia_seguranca.dart';
import 'garagem_storage.dart';

/// Copia uma única vez para uma garagem de conta vazia. Os anexos recebem
/// novos IDs: eliminar um ficheiro numa garagem não o remove da outra.
Future<int> copiarGaragemConvidado({
  required String utilizadorId,
  required ServicoCopiasSeguranca servico,
  required bool Function() sessaoValida,
  int? indiceSelecionado,
  String? veiculoEsperado,
}) async {
  final destino = GaragemStorage(utilizadorId: utilizadorId);
  if (!sessaoValida()) throw StateError(t("A sessão foi alterada."));
  if ((await destino.carregar()).isNotEmpty) {
    throw StateError(t("A garagem desta conta já tem veículos."));
  }
  var origem = await GaragemStorage().carregar();
  if (origem.isEmpty) return 0;
  if (indiceSelecionado != null) {
    if (indiceSelecionado < 0 ||
        indiceSelecionado >= origem.length ||
        veiculoEsperado == null ||
        jsonEncode(origem[indiceSelecionado].toJson()) != veiculoEsperado) {
      throw StateError(
        t("O veículo de origem foi alterado. Volta a escolhê-lo."),
      );
    }
    origem = [origem[indiceSelecionado]];
  }
  servico.validarQuantidadeVeiculos(origem.length);
  final bytes = await servico.exportar(origem);
  final copia = await verificarFicheiroCopia(bytes);
  await servico.restaurar(
    copia,
    guardar: (veiculos) async {
      if (!sessaoValida()) throw StateError(t("A sessão foi alterada."));
      if ((await destino.carregar()).isNotEmpty) {
        throw StateError(t("A garagem desta conta já tem veículos."));
      }
      if (!sessaoValida()) throw StateError(t("A sessão foi alterada."));
      await servico.antesDeRestaurar?.call();
      if (!sessaoValida()) throw StateError(t("A sessão foi alterada."));
      await destino.guardar(veiculos);
    },
  );
  return origem.length;
}
