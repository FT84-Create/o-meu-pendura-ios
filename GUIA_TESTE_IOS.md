# O Meu Pendura — preparação da BETA para iPhone

Guia de 01/12/2026. A edição pública continua a ser BETA TESTER V1, com uma
viatura e fecho previsto em 31/01/2027. Este ZIP prepara a geração Android;
a compilação e os testes nativos iOS ainda precisam de ser feitos.

## O que é necessário

1. Uma conta Apple com autenticação de dois fatores e adesão ao Apple
   Developer Program para distribuir pelo TestFlight. A anuidade anunciada
   pela Apple é 99 USD, ou preço local apresentado durante a adesão.
2. Um Mac com macOS, Xcode e Flutter compatíveis, próprio, emprestado ou remoto.
   Um serviço de compilação que execute em macOS também permite preparar o
   IPA mantendo o trabalho diário no Windows. Confirma os custos e mantém
   o repositório, os certificados e os segredos privados nesse serviço.
3. Pelo menos um testador com iPhone compatível e a aplicação TestFlight.
   É necessário testar a app nativa num aparelho real, incluindo permissões,
   notificações e fotografias/documentos. Não precisas de comprar um iPhone
   para que outra pessoa possa fazer esse teste.
4. Um Bundle ID definido, um registo da app no App Store Connect e assinatura
   Apple Distribution com o perfil de distribuição correspondente. A chave
   de assinatura Android não serve para iOS.

Para o vendedor aparecer em nome da TriniSat Solutions, a adesão como
organização exige entidade jurídica reconhecida, número D-U-N-S, autoridade
para representar a entidade, email no domínio da organização e website.
A adesão individual mostra o nome civil do titular como vendedor na App Store.
Esta escolha deve ser resolvida na conta Apple; o nome apresentado na app
continua a ser TriniSat Solutions.

## Preparar o projeto no Mac

1. Leva a cópia privada completa do projeto: lib, assets, ios, pubspec.yaml,
   pubspec.lock e configurações reais. O ZIP de atualização não substitui
   as pastas nativas existentes. Mantém as chaves Android separadas.
2. Confirma no Xcode o Bundle Identifier, o nome O Meu Pendura, os ícones,
   a equipa Apple e o provisioning. Regista o mesmo Bundle ID no Firebase
   do projeto o-meu-pendura, mantendo as apps Web e Android existentes.
3. No Mac, com Firebase CLI e FlutterFire CLI disponíveis, atualiza as opções:

```sh
dart pub global run flutterfire_cli:flutterfire configure --project=o-meu-pendura --platforms=web,android,ios
dart run tool/preparar_protecao.dart
flutter pub get
dart run tool/preparar_documentos_legais.dart
dart run tool/preparar_contas.dart --web
```

4. Confirma que lib/firebase_options.dart inclui iOS e que os ficheiros nativos
   gerados pelo FlutterFire estão associados ao target Runner correto.
   Revê a versão mínima iOS requerida pelos pacotes efetivamente resolvidos:
   a configuração atual do Firebase para Flutter requer iOS 15 ou superior.
   Atualiza os deployment targets/Podfile coerentemente no projeto nativo.
5. Revê as descrições de permissões de câmara e fotografias em Info.plist,
   as integrações iOS dos plugins de notificações, OCR, PDF e ficheiros e os
   manifestos de privacidade exigidos pelos SDKs. Estes pontos dependem dos
   ficheiros nativos e precisam de validação no Xcode e em aparelho real.
6. Se App Check estiver ativo, configura também a app iOS no Firebase com o
   fornecedor Apple apropriado e testa-o antes de impor a proteção. Mantém
   a configuração Android/Web já usada; não atives enforcement sem testes.
7. Executa flutter analyze e flutter test e corrige qualquer falha antes
   da compilação iOS. Faz primeiro uma execução no simulador e num iPhone.

## Compilar e enviar ao TestFlight

A versão iOS enviada à Apple usa números, por exemplo 1.0.0. A indicação
BETA TESTER V1 continua visível na app. O build number deve ser novo a cada
envio ao App Store Connect, independentemente da numeração Android.

Depois de configurada a assinatura no Xcode, exemplo para o primeiro envio:

```sh
flutter build ipa --release --build-name=1.0.0 --build-number=1 --obfuscate --split-debug-info="$HOME/TriniSat_Privado/O_Meu_Pendura/simbolos-ios/1.0.0-1"
```

A pasta de símbolos é privada e fica fora do repositório. Guarda os símbolos
e usa um caminho novo para cada compilação. O diretório build/ios/ipa
recebe o IPA exportado; build/ios/archive recebe o arquivo Xcode. Abre o
arquivo no Xcode Organizer, escolhe a distribuição para App Store Connect e
conclui o upload. O comando depende dos certificados e perfis já configurados.

No App Store Connect:

1. Preenche as informações de teste, contacto de apoio e instruções para a
   revisão. Como esta BETA exige conta, fornece acesso de teste à revisão,
   com dados fictícios e sem reutilizar credenciais pessoais ou de produção.
2. Responde às perguntas de exportação/criptografia e às informações de
   privacidade aplicáveis às funcionalidades e aos SDKs efetivos.
3. Cria o grupo interno, depois o grupo externo de testadores e adiciona o
   build. A primeira distribuição externa passa por revisão da Apple.
4. Partilha o convite TestFlight por email ou ligação pública depois de
   aprovado. Os testadores instalam pelo TestFlight, sem receber o código-fonte.

Cada build TestFlight pode ser testado até 90 dias. O limite da nossa BETA
continua a ser controlado pela app/Firestore e pode terminar antes desse prazo.
O TestFlight permite até 10 000 testadores externos por app.

## Verificação no primeiro iPhone

- Entrar, criar, recuperar acesso e eliminar conta; abrir termos e privacidade.
- Adicionar uma viatura, editar e reabrir a app conservando os dados locais.
- Confirmar o bloqueio de uma segunda viatura e os modos sem acesso BETA.
- Fotografias, PDF, OCR, exportação/cópias e restauro efetivamente suportados.
- Permissão e funcionamento de notificações, fuso horário e prazo da BETA.
- Envio de apoio, guia de utilização e layout em ecrãs pequenos/texto ampliado.

Os resultados Android e Web não substituem esta validação iOS.

## Fontes oficiais

- [Flutter: compilação iOS e TestFlight](https://docs.flutter.dev/deployment/ios)
- [Firebase: configurar Flutter e plataformas Apple](https://firebase.google.com/docs/flutter/setup)
- [Apple: adesão, organizações e preços](https://developer.apple.com/help/account/membership/program-enrollment)
- [Apple: TestFlight e validade dos builds](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)
- [Apple: convidar testadores externos e revisão](https://developer.apple.com/help/app-store-connect/test-a-beta-version/invite-external-testers/)
