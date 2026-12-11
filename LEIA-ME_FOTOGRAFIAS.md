# Fotografias dos veículos

Para instalar a versão atual deste ZIP, segue primeiro `LEIA-ME_FONTE.md`.

Cada cartão pode apresentar uma fotografia escolhida pelo utilizador.
Essa fotografia preenche o fundo do próprio cartão, com recorte pelas bordas
arredondadas. O cartão mantém o tamanho determinado pelos seus dados e os textos
ficam sobre um sombreado para facilitar a leitura. O recorte é apenas visual.
O botão de opções apresenta três pontos brancos sobre um círculo escuro, com um
contorno discreto, para se manter legível em fotografias claras ou escuras nos
dois temas.
O menu **Fotografia** abre a edição: escolhe, substitui ou remove a imagem e
confirma em **Guardar**. Cancelar mantém a imagem anterior.

Esta versão do ZIP usa `material_ui`. Se já tinhas as fotografias a funcionar,
segue apenas `LEIA-ME_FLUTTER_350.md` para atualizar.

## Instalar

1. Para a aplicação com **Shift + F5**.
2. Extrai todo o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
3. No terminal dessa pasta, executa:

```powershell
flutter pub add material_ui image_picker hive_ce_flutter image:4.8.0
dart run tool/preparar_fotografias.dart
flutter test
```

O primeiro comando acrescenta os pacotes necessários e obtém as dependências.
Mantém `image:4.8.0` para compatibilidade com o gerador de relatórios e o visualizador PDF. Ao instalar também os relatórios, usa o comando conjunto de `LEIA-ME_RELATORIO_PDF.md`.
O segundo acrescenta a descrição de acesso às fotografias no iOS, mantendo uma
cópia do Info.plist anterior. No Android e Chrome, a escolha da imagem não precisa
de outras alterações ao projeto.

Se ainda não existir `ios/Runner/Info.plist`, executa o comando de preparação
quando tiveres essa pasta. Em alternativa, acrescenta dentro do dicionário
principal desse ficheiro:

```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Permite escolher uma fotografia para personalizar os teus veículos.</string>
```

## Experimentar

Inicia com **F5**, entra na garagem e abre **⋮ → Fotografia** num veículo.
Escolhe uma imagem e carrega em **Guardar**. Atualiza a página no Chrome para
confirmar que a foto ficou guardada. Podes também acrescentá-la ao criar um veículo.

As fotos são reduzidas até 1280 píxeis no lado maior e guardadas como JPEG com um
limite de 512 KB. A proporção é mantida e os dados EXIF são removidos. A imagem
original da galeria não é alterada. Imagens não suportadas ou demasiado grandes
apresentam uma mensagem sem substituir a fotografia atual.

As imagens ficam no armazenamento local da aplicação: IndexedDB no navegador e
ficheiros da aplicação no telemóvel. Não são enviadas para um serviço externo.
O identificador da foto fica associado aos dados do veículo. A imagem anterior só
é eliminada depois de a alteração do veículo ser confirmada.

Se o Android interromper a app durante a seleção e devolver uma fotografia após
reiniciar, esta fica disponível no formulário em **Usar fotografia recuperada da
seleção anterior**. A associação ao veículo continua a depender de **Guardar**.

Os testes Flutter têm de ser executados no teu computador. A seleção na galeria
e a persistência devem ainda ser verificadas nos dispositivos Android e iOS antes
da publicação.
