# Plano de manutenção por veículo

## Aplicar

1. Para a execução da app (`q` no terminal ou Shift + F5 no VS Code).
2. Extrai o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros
   incluídos e mantendo os restantes ficheiros do teu projeto.
3. No PowerShell dessa pasta, executa, um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d 3B161Q003M000000
```

Esta atualização não precisa de novas dependências ou instalações.

## Usar

No menu **⋮** do veículo, abre **Manutenções a realizar**. A página passa a
mostrar o **Plano de manutenção** e as últimas leituras desse veículo.

- **Atualizar leitura:** introduz os quilómetros totais do odómetro ou as horas
  totais do contador. As horas aceitam uma casa decimal, por exemplo `1250,5`.
  Carros, motos e trotinetes começam por quilómetros; barcos e motos de água
  começam por horas. Podes escolher qualquer das unidades em qualquer veículo.
- **Planear manutenção:** escreve o trabalho (óleo, filtros, pneus, transmissão,
  etc.) e define uma data, um limite de utilização, ou ambos. O limite é o valor
  total do contador, como `180000 km`, e não a distância que falta percorrer.
- **Antecedência de utilização:** escolhe quantos km ou horas antes do limite
  aparece o aviso na app. Zero destaca apenas quando atinges o limite.
- **Critérios combinados:** basta a data ou o limite de utilização ser atingido
  para o plano passar a **Prazo atingido**.
- **Concluir:** retira o plano e os seus avisos agendados e cria uma intervenção
  no histórico, com a data de hoje, notas e últimas leituras guardadas. Confirma
  ou atualiza a leitura antes de concluir. Podes depois completar os materiais,
  oficina, valor e documentos no histórico.

Os limites são definidos pelo utilizador, de acordo com as instruções do
fabricante e a utilização do veículo. Não são recomendações automáticas de
intervalos de manutenção.

## Como funcionam os avisos

Os cartões dos planos e o cartão do veículo destacam os prazos atingidos e os
que se aproximam. A utilização é comparada com a última leitura manual. Sem uma
leitura, aparece **Leitura em falta**; o sistema não assume zero nem converte km
ou horas numa data estimada. Atualiza as leituras regularmente.

Os avisos por km/horas são avisos dentro da app, atualizados quando registas a
leitura. As notificações agendadas no telemóvel usam os planos com data e as
preferências do sino. A opção **Adicionar ao calendário** também usa apenas
planos com uma data definida. Acrescenta uma data se quiseres estes lembretes.

## Dados existentes

Os planos antigos por data continuam disponíveis. Leituras e novos critérios
ficam associados ao respetivo veículo e entram na cópia de segurança e restauro,
incluindo as horas registadas no histórico. Uma leitura inferior à anterior
pede confirmação de correção. Uma falha ao guardar mantém a leitura anterior.

## Teste rápido no telemóvel

Usa um veículo de teste para não alterar as leituras reais da tua garagem:

1. Regista `179500 km`.
2. Cria um plano de óleo aos `180000 km`, sem data, com antecedência de `500 km`.
   Deve mostrar **A aproximar-se** e **Faltam 500 km**.
3. Atualiza para `180000 km`. Deve mostrar **Prazo atingido**, também no cartão
   do veículo na garagem.
4. Num barco de teste, regista `1495,5 h` e planeia um filtro às `1500,0 h`.
5. Acrescenta uma data a um plano para o veres no calendário e na agenda do sino.
6. Conclui um plano e confirma o registo no histórico. Fecha e volta a abrir a
   app para confirmar a persistência; cria e restaura uma cópia de teste.

Os modelos, a serialização e o planeador foram verificados separadamente em
Dart. Os ficheiros de integração verificam armazenamento, restauro e interface e devem
ser executados com `flutter test` no teu PC. A interação nativa e o aspeto no
telemóvel precisam da confirmação no dispositivo.
