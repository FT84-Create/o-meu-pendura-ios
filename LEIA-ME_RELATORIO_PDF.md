# Relatório do veículo em PDF

## Atualizar o projeto

1. Para a app com `q` no terminal onde corre o Flutter, ou Shift+F5 se a iniciaste pelo VS Code.
2. Extrai o conteúdo do ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros com o mesmo nome.
3. No terminal do projeto, executa um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

As dependências continuam a ser `image:4.8.0`, `pdf:3.12.0` e `printing:5.14.3`. Se ainda não estiverem configuradas no projeto, ajusta-as em conjunto antes dos testes:

```powershell
flutter pub add image:4.8.0 pdf:3.12.0 printing:5.14.3
```

`pdf` gera o relatório, `printing` abre a partilha do telemóvel e `image` continua a tratar as fotografias e imagens das faturas.

Mantém estas versões exatas, sem `^`. A combinação conserva o `flutter_local_notifications: 21.0.0` e o `pdfrx: 2.6.6` já usados na app. `image 4.8.0` satisfaz o mínimo exigido pelo motor do visualizador PDF e aceita `archive 4.0.9`, dentro do intervalo usado por `pdf 3.12.0`. As notificações e o gerador PDF podem assim partilhar `xml 6.6.1`. `image 4.13.1` exige uma versão de `archive` incompatível com este gerador; `pdf 3.13.1` exige `xml 7.x`, incompatível com as notificações instaladas.

Esta atualização corrige o código de pré-visualização. Mesmo que já tivesses o relatório instalado, extrai novamente os ficheiros deste ZIP e reinicia a app com o comando acima.

## Correção da pré-visualização no Chrome

O compilador de desenvolvimento do Dart representa a lista imutável de bytes de uma forma que o leitor PDF web não consegue interpretar ao enviá-la para o seu worker. Isso provocava `FPDF_ERR_FORMAT (3)`, apesar de os bytes corresponderem a um PDF válido.

O visualizador recebe agora uma cópia própria em `Uint8List`; o relatório conserva o original protegido. Guardar e partilhar usam também cópias próprias para os plugins. Relatórios regenerados têm referências distintas para evitar reutilizar uma pré-visualização anterior.

Se o leitor encontrar outra falha, apresenta uma mensagem em português e o botão **Voltar ao relatório**. O conteúdo adapta-se a ecrãs pequenos e texto aumentado, permitindo regressar às opções de gravação.

## Preparar e guardar o relatório

1. Toca num cartão da garagem para abrir a ficha do veículo.
2. Escolhe **Relatório PDF**.
3. Define o período: todo o histórico, o ano atual ou um intervalo de datas.
4. Escolhe se queres incluir despesas, VIN/identificação, observações e fotografia.
5. Prime **Gerar PDF** e depois **Ver PDF** para pré-visualizar.
6. Usa **Guardar** para escolher o destino. No Chrome, confirma o PDF na pasta de transferências do navegador.

Em Android e iOS está também disponível o botão **Partilhar**, que abre as opções de partilha do sistema. Escolhe aí a aplicação e o destinatário.

## Conteúdo

- Nome, matrícula/registo e tipo de veículo.
- Leituras de quilómetros e/ou horas, seguro e próxima inspeção, identificados como dados atuais.
- Histórico do período escolhido, da intervenção mais recente para a mais antiga.
- Trabalhos realizados, material aplicado, oficina, referência da fatura e leituras de cada intervenção.
- Abastecimentos e carregamentos do período: energia, quantidade, leituras, referências de depósito/bateria e local; custos e observações conforme as opções escolhidas.
- Consumos estimados por energia e por quilómetros ou horas, quando existirem referências comparáveis. As médias usam ciclos terminados no período, mesmo que tenham começado antes.
- Resumo de custos e despesas adicionais, quando essa opção estiver ativa.
- Fotografia, identificação e observações, de acordo com as opções escolhidas.

VIN/identificação e observações começam excluídos. O texto bruto do OCR e os ficheiros originais das faturas/documentos não são incorporados no relatório. Continuam acessíveis nas funcionalidades existentes da app.

Os valores das intervenções e dos abastecimentos/carregamentos entram uma única vez no resumo, juntamente com as despesas adicionais. Intervenções sem valor ficam assinaladas; valores explicitamente iguais a zero são conservados. A lista de despesas adicionais contém apenas os registos manuais, sem repetir o histórico nem os registos de energia.

Nos carregamentos, usa os kWh do carregador ou da fatura; podem incluir perdas. O PDF mantém separadas as médias de litros, kWh, quilómetros e horas. Consulta `LEIA-ME_ABASTECIMENTOS.md` para preparar as referências de consumo.

O PDF usa a fonte Manrope já incluída no projeto. A geração não altera os veículos nem os seus registos. O relatório só é guardado ou partilhado quando escolhes essa ação.

Ao mudar opções ou datas, o PDF anterior é retirado e é necessário gerar novamente antes de exportar.

## Teste no PC

1. Gera um relatório com intervenções de datas diferentes e confirma o total.
2. Repete com um período que inclua apenas uma dessas intervenções.
3. Desativa as despesas, o VIN e as observações e confirma o conteúdo na pré-visualização.
4. Guarda o PDF e abre-o a partir da pasta de transferências.
5. Testa também um veículo sem histórico e um veículo com horas de utilização.
6. Quando tiveres o OPPO disponível, verifica **Partilhar** no telemóvel.
7. Abre a pré-visualização, volta ao relatório e abre-a novamente. Depois guarda o PDF e confirma que continua legível.

## Validação desta atualização

A lógica e o gerador PDF foram verificados com Dart 3.14.1. Passaram 13 testes Dart de lógica do relatório, geração de PDF e conservação dos bytes, com adaptadores locais para os serviços Flutter.

Num teste isolado com o compilador de desenvolvimento DDC 3.14.1, workers e o motor PDFium WASM incluído em `pdfrx 2.6.6`, a lista imutável reproduziu `FPDF_ERR_FORMAT (3)`. A cópia corrigida abriu as quatro páginas do mesmo PDF em duas leituras sucessivas e conservou os bytes originais.

Foram acrescentados testes Flutter para a cópia entregue ao visualizador e para a mensagem de erro em ecrã pequeno com texto aumentado, nos dois temas. Os testes completos da interface Flutter e a partilha nativa devem ser executados no ambiente de desenvolvimento e nos dispositivos de teste.

Para compilar iOS no Mac, segue a configuração do plugin `printing` correspondente ao projeto. Se o projeto usar CocoaPods, a documentação do plugin indica `use_frameworks!` no bloco `target 'Runner'` do Podfile. A configuração de Swift Package Manager depende do projeto iOS existente.
