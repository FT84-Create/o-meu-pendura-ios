# Abastecimentos e carregamentos

## Atualizar e testar

1. Para a app com `q` no terminal onde corre o Flutter, ou Shift+F5 no VS Code.
2. Extrai o conteúdo do ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros incluídos e mantendo os restantes ficheiros do projeto.
3. No PowerShell do projeto, executa um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

Esta etapa não acrescenta dependências nem exige instalações. Mantém as versões já configuradas para os relatórios PDF. Usa a porta 5050 no Chrome para continuar a aceder aos dados guardados nesse endereço.

## Registar energia e custo

Abre a ficha de um veículo tocando no respetivo cartão. Escolhe **Abastecimentos e carregamentos** e depois **+**.

Também podes começar em **Resumo de despesas → Registar despesa → Combustível / carregamento → Continuar**. A app abre o mesmo formulário de abastecimentos, com a data, o valor, a descrição e as notas já preenchidos. Completa os dados de energia e guarda: fica um único registo, visível nos dois sítios. Cancelar antes de guardar não cria uma despesa parcial.

- Escolhe gasolina, gasóleo, GPL, eletricidade ou outro combustível medido em litros. O formulário reutiliza a última energia escolhida; nas trotinetes elétricas começa com eletricidade.
- Indica a data, a hora, a quantidade em litros ou kWh e o custo total em euros. A quantidade aceita até três casas decimais, por exemplo `35,250`. Para um carregamento gratuito, indica `0` no custo.
- Nos carregamentos, usa os kWh indicados pelo carregador ou pela fatura. Estes valores podem incluir perdas de carregamento; as estimativas refletem a energia registada.
- Podes acrescentar a leitura total de quilómetros ou horas, o local e observações.
- Assinala **Depósito cheio** quando for esse o caso. Na eletricidade, **Usar como carga de referência** permite indicar o nível final da bateria, por exemplo `80`.

O custo entra automaticamente no resumo de despesas, na ficha e no relatório PDF. **Despesas** é outra entrada para o mesmo registo de energia; escolher a categoria de combustível/carregamento já não guarda uma despesa manual separada. Podes usar **Editar abastecimento** no resumo para alterar esse mesmo registo.

## Leitura atual da ficha

**Atualizar também a leitura atual da ficha** começa desativado. Só assinalando esta opção os quilómetros ou horas do registo passam para a leitura atual utilizada nos planos de manutenção.

Uma leitura inferior ou anterior à que já está confirmada na ficha não pode substituí-la. Podes guardar o abastecimento antigo deixando esta opção desativada. Editar ou eliminar um abastecimento não faz recuar automaticamente a leitura atual confirmada.

## Como são estimados os consumos

Na página de abastecimentos, abaixo do custo no período, há um cartão próprio **Consumo médio**. Para registos em quilómetros, mostra `L/100 km` e o equivalente em `L/km`; na eletricidade mostra `kWh/100 km` e `kWh/km`. As leituras por horas usam `L/h` ou `kWh/h`.

Enquanto não existirem dados suficientes, o cartão explica que é necessário preencher duas referências com leituras crescentes. Um valor em euros, por si só, não permite calcular consumo.

O primeiro depósito cheio estabelece uma referência. Para calcular o intervalo seguinte, a app soma as quantidades registadas depois dessa referência até ao próximo depósito cheio com leitura superior. Os abastecimentos parciais intermédios também entram nessa soma. A quantidade do primeiro depósito cheio fica fora desse cálculo, mas o seu custo continua nas despesas.

Exemplo com datas sucessivas:

1. Regista um depósito cheio aos `1000` km.
2. Regista o próximo depósito cheio aos `1500` km, com `30,000` litros.
3. O consumo desse intervalo será `6,00 L/100 km`.

Na eletricidade, as duas cargas de referência têm de terminar no mesmo nível de bateria, por exemplo 80%. Os carregamentos parciais entre essas referências entram no intervalo. Sem duas referências comparáveis, aparece **Consumo por calcular**.

Para registos por horas, a app apresenta `L/h` ou `kWh/h`. As energias e unidades mantêm-se separadas. Mudar entre quilómetros e horas interrompe a sequência, para não atribuir quantidades à unidade errada.

Assinala **Faltam registos antes deste** quando houver um abastecimento ou carregamento em falta: começa uma nova sequência, sem estimar consumo através dessa lacuna. Uma leitura que recue também interrompe a sequência. Leituras iguais ou instantes iguais não originam divisões por zero nem estimativas de consumo.

As médias são ponderadas pelas distâncias ou horas dos intervalos válidos. Ao filtrar um ano, entram os ciclos terminados nesse ano, mesmo que a referência inicial seja do ano anterior. O custo e a quantidade apresentados no período correspondem apenas aos registos datados desse período.

## Editar, eliminar e conservar

Cada registo tem **Editar** e **Eliminar**. Estas ações recalculam despesas e consumos. Uma falha ao guardar ou eliminar conserva os dados anteriores.

### Despesas de combustível antigas

As despesas de combustível/carregamento criadas antes desta alteração aparecem na página de energia em **Despesas antigas a completar**, sem criar cópias. O custo já é incluído no total dessa página e continua a entrar uma única vez no resumo de despesas. Ao filtrar uma energia específica, estes registos ainda sem tipo de energia não entram nesse filtro; escolhe **Todas as energias** para os veres.

- **Completar registo** abre o formulário com data, valor, descrição e notas. Preenche a energia e a quantidade. Só depois de uma gravação bem-sucedida a app troca a despesa antiga pelo abastecimento, numa única operação. O custo mantém-se se não alterares o seu valor.
- Se já registaste o mesmo gasto nos dois sítios, aparece **Já registado aqui** quando existe um abastecimento do mesmo dia e valor. Escolhe o registo correspondente no diálogo. A despesa antiga será retirada e o abastecimento existente mantém-se; o total deixa de contar os dois. Cancelar mantém ambos. Valores iguais nunca são associados automaticamente.

Estas ações estão também disponíveis nas linhas de combustível antigas do resumo de despesas. A app conserva os dados anteriores se a gravação falhar.

Os registos acompanham o veículo ao editar os seus dados ou fotografia, atualizar leituras e concluir intervenções. Entram na cópia de segurança e no restauro; a pré-visualização mostra a contagem **Energia**. São admitidos até 2000 registos por veículo e até 20 000 no conjunto de uma cópia. Garagens e cópias antigas sem estes registos continuam a abrir.

O relatório PDF inclui os abastecimentos/carregamentos do período e as médias dos ciclos terminados nesse período. As opções de excluir valores e observações continuam a ser respeitadas. Os custos são somados uma única vez.

## Verificação

Foram executados 118 testes Dart da lógica, incluindo cálculos, despesas, conservação de registos, geração de PDF e cópia/restauro, com adaptadores locais para os serviços Flutter. A validação inclui completar despesas antigas, associar um duplicado por escolha explícita, rejeitar associações inválidas e conservar descrições no restauro. Foram também revistos PDFs com os registos convertidos e a exclusão de valores/observações.

Há testes Flutter para o registo a partir das despesas, o cartão de consumo em ambas as unidades, a conversão de despesas antigas, a associação após cancelar ou falhar, a edição e a adaptação a ecrã pequeno com texto aumentado nos dois temas. A execução desses testes, a navegação e o aspeto final devem ser confirmados no teu PC com os comandos acima. O teste no telemóvel pode ser feito quando tiveres acesso ao dispositivo.
