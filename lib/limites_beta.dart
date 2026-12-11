import 'idiomas_app.dart';

const limiteVeiculosTestePublico = 1;

const avisoTestePublico =
    'Esta versão é um teste público e permite adicionar '
    'apenas 1 veículo. Na versão final haverá a possibilidade de adicionar '
    'mais veículos, consoante o plano.';

const mensagemLimiteTestePublico =
    'Atingiste o limite de 1 veículo desta '
    'versão de teste público. Na versão final haverá a possibilidade de '
    'adicionar mais veículos, consoante o plano.';

bool podeAdicionarVeiculo(int quantidade, int? limite) =>
    limite == null || quantidade < limite;

/// Conserva garagens anteriores: editar/remover nunca apaga veículos por excederem o limite.
void validarCrescimentoGaragem(int anteriores, int novos, int? limite) {
  if (limite != null && novos > limite && novos > anteriores) {
    throw FormatException(t(mensagemLimiteTestePublico));
  }
}
