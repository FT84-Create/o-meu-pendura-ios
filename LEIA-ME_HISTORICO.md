# Histórico de intervenções e leitura de faturas

Para a atualização mais recente, segue `LEIA-ME_FONTE.md`.

Cada veículo tem agora a opção **Histórico de intervenções** no menu de três pontos.
É possível registar a data do serviço, quilómetros, oficina, trabalhos, material
aplicado, valor total, número de fatura e observações. A fotografia ou o PDF
original pode ficar associado ao registo.

## Instalar esta atualização

1. Para a app com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai todo o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
   Inclui as pastas `assets`, `lib`, `test` e `tool`.
3. No terminal do projeto, executa um comando de cada vez:

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
flutter pub add file_picker:^13.4.0 pdfrx:2.6.6 tesseract_ocr:^0.6.0 path_provider crypto:^3.0.8
dart run tool/preparar_historico.dart
flutter pub get
flutter analyze
flutter test
```

O comando de preparação regista os modelos de leitura em português e inglês
que já vêm no ZIP. Mantém as dependências e as restantes imagens e guarda uma
cópia do `pubspec.yaml` em `pubspec.yaml.antes_historico`.
Não é necessário repetir a preparação das imagens de entrada ou das fotografias.

Esta versão foi preparada para o Flutter 3.50, que já tens instalado.

## Windows: correção de "No compiler configured"

Para esta configuração de desenvolvimento, usa a versão exata **2.6.6** de
`pdfrx`, sem o símbolo `^`. Essa versão mantém a API de leitura e visualização
utilizada pela app e depende de `pdfium_dart` 0.3.1, que descarrega o motor
pré-compilado. Os modelos OCR e os registos do histórico mantêm-se iguais.

A partir de `pdfrx` 2.7.0 / `pdfium_dart` 0.4.0, os comandos nativos de Dart e
os testes Flutter em Windows passam a exigir um compilador C para construir um
componente de coordenação. Isso também pode acontecer ao executar um comando de
preparação que só usa Dart, porque os hooks pertencem às dependências do projeto.

Se já instalaste `pdfrx` 3.1.0 e recebeste esse erro, executa no terminal do projeto:

```powershell
flutter pub add pdfrx:2.6.6
dart run tool/preparar_historico.dart
flutter pub get
```

Confirma que a resolução selecionou `pdfrx` 2.6.6, `pdfrx_engine` 0.6.1,
`pdfium_flutter` 0.3.1 e `pdfium_dart` 0.3.1. Na primeira execução, pode ser
necessário aguardar o descarregamento do motor PDF.

Depois continua com `flutter analyze` e `flutter test`. Os testes mantêm o comando
habitual; esta correção não depende do modo de testes de navegador.

Referências do fornecedor:
https://pub.dev/packages/pdfrx/versions/2.6.6
https://pub.dev/packages/pdfium_dart/versions/0.3.1
https://pub.dev/packages/pdfrx/changelog

## Experimentar

1. Inicia com **F5**, entra na garagem e abre **⋮ > Histórico de intervenções** num veículo.
2. Escolhe **Nova intervenção**.
3. Preenche manualmente, ou escolhe **Importar foto ou PDF** e seleciona o documento.
4. A leitura propõe alguns campos. Confirma a data real do serviço, os quilómetros,
   o valor e a descrição dos trabalhos. Os campos que já tinhas preenchido não
   são substituídos. Podes consultar **Texto reconhecido no documento**.
5. Confirma em **Guardar intervenção**. A importação, por si só, não guarda a intervenção.
6. Atualiza a página e volta ao histórico para confirmar a persistência. Usa
   **Ver documento** para abrir a fatura, com zoom e navegação de páginas no PDF.

Os registos aparecem do mais recente para o mais antigo. O total apresentado
soma apenas os valores que foram introduzidos. Os quilómetros e o valor são
opcionais. Também é possível editar ou eliminar um registo.

## Leitura automática

- Fotografias JPG/PNG: reconhecimento de texto com modelos português e inglês.
- PDFs com texto: leitura do texto incluído no documento.
- PDFs digitalizados: reconhecimento do texto das páginas com pouco ou nenhum texto extraível.
- Dados sugeridos: data, quilómetros, oficina e referência quando explicitamente
  identificadas, valor total e linhas que parecem descrever trabalhos e materiais.
- Valores contraditórios ficam por preencher. Os dados continuam editáveis.
- As datas de faturação podem ser diferentes das datas do serviço. A data
  sugerida tem de ser confirmada pelo utilizador.

É uma leitura de texto com regras de identificação, não uma interpretação
completa de todos os formatos de fatura. Os textos, números e quantidades podem
ser reconhecidos incorretamente; o documento original permite a confirmação.
Não são calculados automaticamente prazos de manutenção a partir da fatura.

É aceite um documento por intervenção, até **10 MB**, em PDF, JPG ou PNG. As imagens
para leitura têm um limite de 20 megapíxeis. A leitura automática de um PDF
abrange as primeiras **cinco páginas**; se houver mais, é mostrada uma indicação.
O PDF completo fica guardado e pode ser consultado. Fotografias para OCR são
reduzidas numa cópia de trabalho; o ficheiro associado à intervenção não é alterado.

No Chrome, o motor de OCR é carregado de jsDelivr na primeira utilização;
é necessária ligação à Internet para esse carregamento. A leitura ocorre no
navegador. A primeira importação pode demorar mais do que as seguintes.
Se a leitura falhar, o documento pode ser guardado com os campos preenchidos
manualmente, ou pode ser tentada uma nova leitura.

## Gravação e documentos

Os dados ficam associados ao veículo. Os ficheiros são guardados separadamente,
em armazenamento local: IndexedDB no navegador e ficheiros da app no telemóvel.
Esta implementação não envia as faturas para um serviço de análise ou para uma
conta na nuvem. A exportação e o restauro de cópias estão descritos em
`LEIA-ME_COPIAS_SEGURANCA.md`. A sincronização automática ainda não está incluída.

Cancelar mantém o registo anterior. Quando se substitui ou remove um documento,
o anterior só é eliminado depois de a alteração do registo ser guardada. Se a
gravação do registo falhar, a cópia nova é removida e a anterior é mantida.
Eliminar o veículo também elimina as referências às intervenções e limpa os seus
documentos, sem remover documentos ainda usados por outros registos.

## Configuração manual dos modelos, se o comando não reconhecer o YAML

Na lista `assets:` da secção `flutter:` do `pubspec.yaml`, mantém os recursos
existentes e acrescenta:

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/inicio/
    - assets/tessdata_config.json
    - assets/tessdata/
```

Não cries secções `flutter:` ou `assets:` duplicadas. Executa `flutter pub get`.

## Validação

Foram executadas verificações Dart das regras de identificação, valores em
cêntimos, datas, serialização e configuração dos modelos. Também foi verificada
a identificação de campos num documento de demonstração e na sua imagem, usando
o motor Tesseract local.

O conjunto inclui novos testes Flutter da criação, importação, edição,
cancelamento, falhas de gravação, limpeza de documentos e preservação do histórico
ao editar os dados do veículo. O Flutter 3.50 não está disponível no ambiente de
preparação: `flutter analyze`, `flutter test` e a importação na app têm de ser
confirmados no teu PC. Android e iOS precisam também de testes nos dispositivos
antes da publicação.

## Pacotes e modelos

- Seleção de ficheiros: https://pub.dev/packages/file_picker
- Leitura e visualização de PDF, versão fixada 2.6.6: https://pub.dev/packages/pdfrx/versions/2.6.6
- OCR: https://pub.dev/packages/tesseract_ocr
- Ficheiros temporários: https://pub.dev/packages/path_provider
- Modelos de idiomas: Tesseract `tessdata_fast`, versão `4.1.0`, ficheiros
  `por.traineddata` e `eng.traineddata`.
- Origem dos modelos: https://github.com/tesseract-ocr/tessdata_fast/tree/4.1.0
- Licença dos modelos: Apache 2.0, incluída em `assets/tessdata/LICENCA.txt`.

SHA-256 dos modelos incluídos:

```text
por.traineddata: c4932b937207a9514b7514d518b931a99938c02a28a5a5a553f8599ed58b7deb
eng.traineddata: 7d4322bd2a7749724879683fc3912cb542f19906c83bcc1a52132556427170b2
```
