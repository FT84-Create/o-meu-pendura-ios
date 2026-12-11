# O Meu Pendura BETA 0.1.0

28 de novembro de 2026

A pesquisa por nome ou matrícula, o filtro por tipo e a ordenação por prazos passam a aparecer automaticamente quando a garagem tem pelo menos três veículos.

Com um ou dois veículos, a garagem apresenta os cartões pela ordem de registo. Ao reduzir de três para dois veículos, a pesquisa, o filtro e a ordenação são repostos. Ao voltar a adicionar um terceiro veículo, os controlos aparecem com os valores iniciais.

## Aplicar no VS Code

1. Abre `G:\Projetos\o_meu_pendura` no VS Code. Para a app com **Shift+F5**, ou com `q` no terminal onde corre o Flutter.
2. Extrai `o_meu_pendura_BETA_0.1.0.zip` para uma pasta temporária.
3. Sobre a última etapa já testada, copia `lib/main.dart` e `test/widget_test.dart` para as pastas correspondentes do projeto e aceita a substituição.
4. Abre **Terminal → Novo Terminal**. Executa os comandos um de cada vez.

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

Usa o perfil de Chrome e a porta habituais para aceder aos dados guardados nesse endereço. Se usavas outra porta, substitui `5050` pela porta habitual.

## Testar na garagem

1. Com um ou dois veículos, confirma que aparecem os cartões e que a pesquisa, o filtro por tipo e a ordenação ficam ocultos.
2. Adiciona um terceiro veículo. Confirma que os três controlos aparecem.
3. Pesquisa por parte do nome ou da matrícula. `automovel` encontra `Automóvel` e `aa00bb` encontra `AA-00-BB`.
4. Escolhe um tipo de veículo e uma ordenação. A pesquisa e o filtro aplicam-se em conjunto, mesmo que a lista visível tenha apenas um veículo.
5. Experimenta **Próxima inspeção**, **Próximo seguro**, **Próxima manutenção** e **Prazo mais urgente**. As datas mais antigas aparecem primeiro, incluindo prazos vencidos. Veículos sem data para a opção escolhida ficam no fim. Os empates conservam a ordem de registo.
6. Na manutenção, conta a primeira data dos planos do veículo. Planos só por quilómetros ou horas ficam sem data para esta ordenação. Em **Prazo mais urgente**, conta a primeira data entre inspeção, seguro e manutenção.
7. Se eliminares um veículo de uma garagem com três, confirma que os dois restantes aparecem e que os controlos ficam ocultos. Ao adicionar novamente um terceiro, a pesquisa começa vazia, o filtro em **Todos os tipos** e a ordenação em **Ordem de registo**.

## Nomes das entregas

Esta entrega começa a numeração em **BETA 0.1.0**, com o nome `o_meu_pendura_BETA_0.1.0.zip`.

As próximas correções podem seguir como **BETA 0.1.1**, **BETA 0.1.2** e assim sucessivamente. Uma próxima etapa com novas funcionalidades pode passar a **BETA 0.2.0**. Cada ZIP identifica a respetiva entrega.

## Verificação

A sintaxe dos ficheiros Dart e a integridade do ZIP foram verificadas. O teste da pesquisa foi adaptado para uma garagem com três veículos. Foi acrescentado um teste que percorre a passagem de um para dois e três veículos, pesquisa antes de eliminar, regressa a dois veículos e confirma a pesquisa limpa ao voltar a três.

A execução de `flutter analyze`, `flutter test` e a verificação visual ficam por confirmar no teu PC, porque o Flutter está indisponível no ambiente de preparação.
