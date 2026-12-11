# Resumo de despesas

## Aplicar e testar no PC

1. Para a execução atual da app com `q` no terminal ou Shift + F5 no VS Code.
2. Extrai o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros
   incluídos e mantendo os restantes ficheiros do projeto.
3. No PowerShell do projeto, executa, um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

O teste do plano de manutenção no OPPO continua pendente. Esta atualização pode
ser experimentada no Chrome. Não acrescenta dependências ou instalações.

## Abrir o resumo

- Na garagem, o botão **Resumo de despesas** abre a visão de todos os veículos.
- No menu **⋮** de um veículo, **Despesas** abre o resumo desse veículo.
- Os filtros permitem escolher o veículo, o ano e um mês ou o ano completo.
  O ano atual é selecionado inicialmente; os anos com registos ficam disponíveis.
- No ano completo, as barras mostram a distribuição mensal. Toca num mês para
  ver os respetivos registos.

As categorias são **Manutenção**, **Seguro**, **Combustível / carregamento**,
**Inspeção** e **Outras despesas**. Os totais são calculados em cêntimos inteiros.

## Registar, editar e eliminar

Usa **Registar despesa** para indicar veículo, categoria, descrição, data e valor.
Ao escolher **Combustível / carregamento**, o botão passa a **Continuar** e abre
o formulário de abastecimentos com os dados preenchidos. Completa litros ou kWh
e guarda. A app cria um único registo de energia, mostrado também nas despesas.
Cancelar antes de guardar não cria um movimento parcial.
O valor aceita formatos como `25,50`, `25.50` ou `1.250,50 €`. As notas são
opcionais. Ao guardar num ano diferente, o resumo passa para o ano desse registo;
se havia um mês escolhido, passa também para o mês do registo.

As despesas adicionadas nesta página têm botões **Editar** e **Eliminar**. A
edição mantém o veículo associado. Cada veículo suporta até 2000 despesas
adicionais. Uma falha ao guardar ou eliminar mantém os dados anteriores.

## Valores do histórico

As intervenções com valor no **Histórico de intervenções** já entram no resumo
como manutenção. São lidas diretamente do histórico, sem criar cópias na lista
de despesas adicionais. Os registos mostram a indicação **Do histórico de
intervenções** e são alterados no histórico do veículo. Editar ou eliminar uma
intervenção atualiza o resumo quando voltares a abri-lo.

Evita registar manualmente a mesma fatura que já tenha valor no histórico. A app
não tenta adivinhar se duas despesas semelhantes correspondem à mesma fatura.

Intervenções sem valor são assinaladas e excluídas do total. Um valor zero
explicitamente registado é contado como um serviço gratuito. Não se inferem
prémios de seguro, custos de inspeção ou combustíveis a partir dos prazos.

## Abastecimentos e carregamentos

Os registos da página **Abastecimentos e carregamentos**, acessível na ficha de
cada veículo, entram automaticamente na categoria **Combustível / carregamento**.
Não criam cópias nas despesas manuais. **Editar abastecimento** no resumo abre
o mesmo formulário usado na página de energia. A eliminação continua disponível
nessa página; o resumo passa a refletir os novos valores.

O cartão **Consumo médio**, na página de energia, mostra L/100 km e L/km, ou as
unidades de eletricidade/horas correspondentes. Explica os dados em falta enquanto
não houver duas referências comparáveis.

As despesas manuais de combustível antigas aparecem também na página de energia,
como registos a completar. Usa **Completar abastecimento** no resumo ou
**Completar registo** nessa página para acrescentar os dados em falta sem duplicar
o custo. Se já introduziste o mesmo gasto em ambos os locais, **Já registado em
abastecimentos** permite escolher um registo do mesmo dia e valor: a despesa antiga
é retirada e mantém-se o abastecimento existente. A associação exige a tua escolha;
cancelar ou falhar a gravação mantém os dados anteriores.

## Cópias e dados existentes

As novas despesas entram na cópia de segurança e restauro. A pré-visualização
mostra o número de **Despesas adicionais**; os custos derivados do histórico
continuam incluídos nas próprias intervenções, e os registos de energia têm a
sua própria contagem. Cópias e garagens antigas sem
uma lista de despesas continuam a abrir.

Editar dados ou fotografias do veículo, atualizar leituras e concluir planos de
manutenção conserva a lista de despesas. Os novos campos são opcionais nos
registos antigos.

## Teste rápido

Num veículo de teste, no mesmo mês e ano:

1. Regista uma intervenção no histórico com valor de `100,00 €`.
2. Abre **Despesas**: o total deve ser `100,00 €`.
3. Na ficha, abre **Abastecimentos e carregamentos** e regista um abastecimento de `25,50 €`: ao voltares a abrir **Despesas**, o total deve passar a `125,50 €`.
4. Edita esse abastecimento na página de energia para `30,00 €`: deve passar a `130,00 €`.
5. Elimina apenas esse abastecimento na mesma página: deve voltar a `100,00 €`.
6. Experimenta os filtros de veículo, ano e mês e confirma a cópia/restauro.

Os testes da lógica de despesas, cêntimos, filtros, leitura de dados antigos e
serialização/restauro foram verificados separadamente em Dart. Os testes Flutter
completos, a navegação e o aspeto visual devem ser validados no teu PC. Os testes
no telemóvel podem ser feitos quando tiveres acesso ao dispositivo.
