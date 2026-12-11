# Correção dos testes do guia — BETA

## Se agora só falha «A SemanticsHandle was active at the end of the test»

Esta revisão entrega a gestão da acessibilidade ao próprio `testWidgets`,
que liberta o recurso antes das verificações finais. As verificações dos
14 passos mantêm-se.

Pára a app e substitui **apenas** `test/guia_utilizacao_page_test.dart` pelo
ficheiro deste ZIP. Depois executa:

```powershell
flutter test test/guia_utilizacao_page_test.dart
```

Se os três testes passarem, executa `flutter test` para confirmar o conjunto.

## Correções anteriores incluídas

Esta revisão corrige os problemas apresentados no resultado dos testes:

- A barra de progresso deixa o Flutter fornecer o valor numérico de
  acessibilidade. A indicação «passo X de 14» passa para a descrição.
- O teste do índice espera que a deslocação termine e centra o tema antes de
  tocar nele. Confirma também que o tema está efetivamente acessível ao toque.
- O percurso completo verifica agora o valor de acessibilidade da barra em
  todos os passos.

As linhas `[apoio]` do resultado enviado pertencem a testes que simulam falhas
do serviço. Não são os três testes que falharam; as falhas assinaladas eram do
guia.

## Se já instalaste a entrega anterior do guia

1. Pára a app com **Shift + F5**.
2. Do ZIP atualizado, copia apenas estes dois ficheiros para as mesmas pastas
   de `G:\Projetos\o_meu_pendura`, substituindo os anteriores:
   - `lib/guia_utilizacao_page.dart`
   - `test/guia_utilizacao_page_test.dart`
3. Executa, um comando de cada vez:

```powershell
flutter analyze
flutter test test/guia_utilizacao_page_test.dart
```

Se os três testes do guia passarem, confirma o conjunto:

```powershell
flutter test
```

Ao copiar só esses dois ficheiros, não é necessário voltar a preparar as
contas ou os ícones. Para extrair o ZIP completo, usa `LEIA-ME_GUIA.md`, que
inclui o passo de voltar a ligar as opções Firebase existentes.

## Verificação desta revisão

A correção foi confrontada com o código do Flutter para a barra de progresso,
validação de acessibilidade e deslocação nos testes. A sintaxe Dart e as
importações locais foram verificadas. Os testes Flutter ainda precisam de ser
executados no teu PC; não foram executados neste ambiente.
