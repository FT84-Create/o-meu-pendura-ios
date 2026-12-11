# Contas de utilizador e modo convidado

Esta atualização acrescenta contas opcionais ao O Meu Pendura. A versão já
publicada continua a funcionar até aplicares e publicares estes ficheiros.

Para publicar a BETA TEST atual, segue `LEIA-ME_PUBLICAR_WEB.md`. Este ZIP não
inclui `lib/configuracao_contas.dart` nem `lib/firebase_options.dart`, para
preservar a configuração do teu projeto. O comando `preparar_contas` gera a
ligação antes da análise, dos testes e da compilação.

## Comportamento

- O ecrã inicial apresenta **Continuar como convidado** e **Entrar ou criar conta**.
- O convidado mantém a garagem já guardada na BETA, sem criar identidade no Firebase.
- A conta permite nome, email e palavra-passe, início de sessão, confirmação do
  email, recuperação da palavra-passe e terminar sessão. A sessão é conservada
  pelos SDKs Firebase entre aberturas.
- A garagem local de cada conta é separada pelo UID. Ao terminar sessão,
  as páginas da conta são fechadas e o modo convidado volta a ficar disponível.
- **A minha conta** permite copiar a garagem de convidado para uma garagem de
  conta vazia, neste dispositivo. A cópia é opcional, inclui os anexos com novos
  identificadores e mantém a origem. Não substitui uma garagem já preenchida.
- Os avisos e as suas preferências acompanham o perfil ativo. Trocar de perfil
  não pede permissão de notificações.
- O plano apresentado é Free. Premium e PRO, pagamentos, publicidade e contas
  empresariais não são ativados por esta atualização.

As contas ficam no Firebase Authentication. Os veículos, fotografias, PDFs e
cópias continuam no aparelho/navegador, sem sincronização nem upload de documentos.
O formulário de apoio da atualização seguinte usa Firestore apenas para as
mensagens enviadas; vê `LEIA-ME_AJUDA.md`. Os namespaces locais organizam os perfis;
não constituem cifragem nem proteção contra quem controla o aparelho/navegador.

## Se já executaste a primeira instalação das contas

Esta revisão corrige a declaração da classe de teste de armazenamento, verifica
o nome do veículo no título dos avisos e resolve os dois avisos de análise no
gestor de notificações. O parâmetro público `utilizadorId` mantém-se; o seu
campo privado passa a ser inicializado diretamente, como sugeriu o analisador.

Depois de substituir os ficheiros pelo ZIP atualizado, basta executar:

```powershell
dart run tool/preparar_contas.dart
flutter analyze
flutter test
```

O primeiro comando volta a ligar a app ao `firebase_options.dart` real que já
geraste. Não é necessário repetir a instalação de pacotes nem o registo da
aplicação Web no Firebase. Só volta a publicar depois de os testes passarem.

## 1. Ativar o fornecedor de autenticação

Na consola Firebase, seleciona **O Meu Pendura**. Abre **Authentication**,
**Get started**, se aparecer, e **Sign-in method**. Ativa **Email/Password** e
guarda. A opção de ligação por email sem palavra-passe pode ficar desativada.
Os utilizadores serão criados pelo formulário da app.

Se a consola apresentar definições de domínio, confirma que o domínio publicado
`o-meu-pendura.web.app` está autorizado para este projeto.

## 2. Aplicar os ficheiros ao projeto existente

Para a aplicação, guarda os ficheiros abertos e extrai o ZIP para:

```text
G:\Projetos\o_meu_pendura
```

As pastas `lib`, `test`, `tool`, `assets` e `packages` ficam diretamente nessa
pasta. O ZIP não contém o teu `pubspec.yaml`, `pubspec.lock`, opções Firebase,
ficheiros de Hosting ou pastas nativas. Mantém os ficheiros que já tens.

## 3. Ligar a versão Web ao projeto Firebase

No terminal da pasta do projeto, executa **um comando de cada vez**, avançando
só se o anterior terminar sem erros:

```powershell
flutter pub add firebase_core firebase_auth
dart pub global activate flutterfire_cli
dart pub global run flutterfire_cli:flutterfire configure --project=o-meu-pendura --platforms=web
dart run tool/preparar_contas.dart
flutter analyze
flutter test
flutter build web
```

O FlutterFire regista/reutiliza a aplicação Web no projeto Firebase e gera
`lib/firebase_options.dart` com a configuração real. O comando `preparar_contas`
liga a inicialização da app a esse ficheiro e conserva uma cópia anterior do
pequeno ficheiro de ligação. Não modifica o pubspec nem os dados das garagens.
Sem configuração válida, o modo convidado continua acessível e os formulários
informam que o serviço de contas está indisponível.

Os identificadores da configuração Firebase são públicos. Não são palavras-passe
nem credenciais de administração. Esta atualização não usa contas de serviço.

Para Android/iOS nativos, volta a executar FlutterFire configure com essas
plataformas quando prepararmos as respetivas versões. A ligação acima prepara
apenas a Web, que podes abrir também no Android e no iPhone.

## 4. Publicar depois dos testes

Usa a configuração de Hosting que já funcionou no teu PC:

```powershell
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

O endereço mantém-se: https://o-meu-pendura.web.app/

## 5. Verificação no teu PC

1. Como convidado, confirma que o veículo anterior continua guardado.
2. Abre **Entrar ou criar conta** e cria uma conta tua. Confirma que recebes
   o email e usa **A minha conta > Já confirmei o email**.
3. Copia a garagem de convidado se quiseres associá-la localmente à nova conta.
4. Confirma que o veículo e os seus anexos continuam a abrir. Fecha e reabre o
   navegador e confirma que a sessão e os dados locais regressam.
5. Termina sessão. Confirma que voltas ao modo convidado e que as páginas da
   conta anterior foram fechadas.
6. Testa recuperar a palavra-passe. O formulário dá uma resposta genérica,
   independentemente de o email existir.
7. Testa uma segunda conta: a sua garagem começa vazia e não apresenta veículos
   da primeira. Se o serviço de contas estiver indisponível, confirma que o
   acesso como convidado continua disponível na app.

Incluem-se testes de autenticação com fonte simulada, navegação, validação de
formulários, separação de perfis, cópia de anexos e troca dos avisos. O Flutter
neste ambiente não pôde ser executado: a revisão automática bloqueou a verificação
da versão por detetar acesso a metadados da infraestrutura. Foi verificada a
sintaxe Dart e a resolução das importações locais. `flutter analyze` e
`flutter test` têm de ser executados no teu PC; o envio real de emails e os fluxos
Firebase só ficam verificados depois de ligares o projeto e os experimentares.

## Referências oficiais

- https://firebase.google.com/docs/flutter/setup
- https://firebase.google.com/docs/auth/flutter/start
- https://firebase.google.com/docs/auth/flutter/password-auth
- https://firebase.google.com/docs/auth/flutter/manage-users
