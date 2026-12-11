# Ícone da app e enquadramento no PC

Para a entrega atual, que aplica também o símbolo ao interior da app e
acrescenta o guia para novos utilizadores, segue `LEIA-ME_GUIA.md`.
As instruções abaixo documentam a preparação inicial dos ícones.

Este ZIP reúne o enquadramento no PC da entrega anterior e o novo ícone da app.
O limite de largura de 1120 px mantém-se; a vista ampla de gestão PRO continua
adiada, como combinado.

O novo ícone usa **uma garagem com telhado de duas águas e o carro ao centro**,
com fundo azul-escuro e símbolo em jade claro. O carro conserva o desenho do
símbolo usado na app; a antiga moldura quadrada dá lugar ao telhado e às paredes.
Não contém texto para se manter legível nos tamanhos pequenos. O SVG, os PNGs,
a prévia e a licença estão em `assets/icone/`.

## Atualizar apenas o desenho do ícone que já instalaste

Se a geração dos ícones e a compilação do APK anterior já funcionaram, substitui
apenas a pasta `assets/icone/` pela que está neste ZIP. Depois executa:

```powershell
dart run tool/preparar_icone.dart
flutter build apk --debug
```

Instala o novo APK para veres o desenho com telhado. Não é necessário voltar a
instalar o gerador nem alterar a configuração Firebase. Para atualizar a Web,
repete os comandos de compilação e publicação indicados mais abaixo.

## Instalar ambas as alterações

1. Pára a app com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai todo o conteúdo do ZIP para `G:\Projetos\o_meu_pendura`, substituindo
   os ficheiros. Inclui `assets`, `lib`, `test`, `tool` e o ficheiro
   `flutter_launcher_icons.pendura.yaml` na raiz do projeto.
3. No terminal da pasta do projeto, executa um comando de cada vez:

```powershell
dart run tool/preparar_contas.dart
flutter pub add --dev flutter_launcher_icons
dart run tool/preparar_icone.dart
flutter analyze
flutter test
```

O primeiro comando repõe a ligação às opções Firebase Web/Android que já geraste.
O ZIP não substitui `lib/firebase_options.dart`, o teu pubspec, configuração de
Hosting, Gradle, assinatura ou pastas nativas.

O novo pacote é uma ferramenta de desenvolvimento para gerar os vários tamanhos
do ícone. O comando `preparar_icone` usa a configuração incluída e só ativa as
plataformas que já existem no projeto:

- **Android:** ícones de instalação, camadas adaptáveis e máscara monocromática
  para lançadores que suportem ícones temáticos.
- **Web:** favicon e ícones do manifesto para a versão instalada pelo navegador.
- **iOS:** recursos AppIcon, se existir `ios/Runner/Assets.xcassets`.

O gerador atualiza os recursos de ícones das plataformas; não regista aplicações
no Firebase nem altera as contas ou os dados das garagens. A geração dos recursos
iOS pode ser feita no Windows; a compilação e teste nativos iOS ficam para a
preparação dessa plataforma.

As imagens do ícone não precisam de uma nova entrada em `flutter.assets`: são
lidas pelo gerador durante o desenvolvimento e aplicadas aos recursos nativos.

## Testar no Android

Depois de a análise e os testes passarem:

```powershell
flutter build apk --debug
```

Instala o novo `build\app\outputs\flutter-apk\app-debug.apk` sobre a versão de
teste que já tens. Confirma o ícone no menu de aplicações e no ecrã inicial.
Se o atalho antigo ainda mostrar o símbolo Flutter, retira apenas esse atalho e
volta a adicioná-lo a partir do menu de aplicações, ou reinicia o lançador/telemóvel.
Não precisas de desinstalar a aplicação para atualizar o ícone.

O recorte final do ícone pode variar com o modelo do telemóvel e o tema do
lançador: o desenho foi preparado para ícones adaptáveis. O ficheiro `.sha1`
continua a ser apenas uma verificação do APK; instala o `.apk`.

## Testar e publicar a Web

Com F5 no Chrome, confirma o enquadramento do início, garagem e formulários,
maximizando e reduzindo a janela. Para publicar:

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

Depois de publicar, abre `https://o-meu-pendura.web.app/`. O navegador pode
conservar o favicon anterior em cache; confirma também numa janela privada ou
com uma atualização completa. Um atalho Web já instalado pode demorar a receber
os novos ícones. Não apagues os dados do site: as garagens Web são locais.

## Validação

Foram verificados os PNGs, dimensões, transparência das camadas, opacidade da
imagem principal e margem para os recortes. A sintaxe Dart, importações e YAML
foram verificadas. O código do enquadramento do PC e os testes anteriores são
mantidos nesta entrega.

O gerador de ícones, `flutter analyze`, `flutter test` e a compilação do APK/Web
têm de ser executados no teu PC. Não foram executados em Flutter neste ambiente.

Referências:
- https://pub.dev/packages/flutter_launcher_icons
- https://developer.android.com/develop/ui/compose/system/icon_design_adaptive
