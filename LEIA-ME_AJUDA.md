# Ajuda, opiniões e informações

O balão de conversa aparece no ecrã de boas-vindas e na garagem. Abre uma página
com ajuda rápida, formulário de contacto, informação da BETA, versão instalada,
licenças e o contacto **o.meu.pendura@gmail.com**.

O formulário funciona para convidados e contas. Tem apenas assunto (Dúvida,
Sugestão, Problema ou Opinião), mensagem e email opcional para resposta. Não abre
uma aplicação de email.

## Onde recebes as mensagens

As mensagens ficam na consola do projeto Firebase, em **Firestore Database >
Data > apoio_mensagens**. Não chegam automaticamente ao Gmail: podes consultar
o email facultado e responder a partir de `o.meu.pendura@gmail.com`.

A app envia a categoria, mensagem, email indicado (se existir), versão,
compilação e plataforma. O Firebase acrescenta a data de receção. Não envia
automaticamente o email da conta, UID, veículos, fotografias ou documentos.

## 1. Aplicar ao projeto existente

Para a app, guarda os ficheiros abertos e extrai todo o ZIP para
`G:\Projetos\o_meu_pendura`, substituindo os ficheiros.

O ZIP atualiza o teu projeto. Não contém `pubspec.yaml`, `pubspec.lock`,
`lib/firebase_options.dart`, `firebase.hosting.json` ou as pastas nativas da app;
mantém os ficheiros que já tens. Inclui dois novos ficheiros na raiz:
`firebase.apoio.json` e `firestore.apoio.rules`.

No PowerShell dessa pasta, executa um comando de cada vez:

```powershell
flutter pub add package_info_plus
dart run tool/preparar_contas.dart
flutter analyze
flutter test
```

O novo pacote permite mostrar a versão e plataforma reais. `http` e
`firebase_core` já são usados pelo projeto; não é preciso acrescentar
`cloud_firestore`. O comando `preparar_contas` volta a ligar a app às opções
Firebase que já geraste. Não é necessário repetir o FlutterFire configure nem
criar outra aplicação Web.

## 2. Criar a base de dados de apoio

Na [consola do projeto](https://console.firebase.google.com/project/o-meu-pendura/overview),
abre **Firestore Database > Create database**. A opção pode estar agrupada em
**Build** ou **Databases & Storage**, consoante a versão da consola.

- Escolhe **Standard edition**, se for pedida a edição.
- Usa a base de dados **(default)**, que é a usada pelo formulário.
- Escolhe uma localização europeia adequada, por exemplo `eur3`, se disponível.
  A localização da base de dados não pode ser alterada depois de criada.
- Escolhe **Production mode**, para começar com o acesso dos clientes fechado.

Se a base de dados já existir, não cries outra. Confirma que estás na
`(default)` e segue as indicações abaixo para preservar as regras existentes.

Não precisas de criar a coleção à mão. O primeiro envio aceite cria
`apoio_mensagens` automaticamente.

## 3. Publicar as regras do formulário

Se acabaste de criar a base de dados e ainda não tens outras funcionalidades
Firestore, executa:

```powershell
firebase.cmd deploy --only firestore:rules --project o-meu-pendura --config firebase.apoio.json
```

Esta configuração publica o ficheiro `firestore.apoio.rules` como o conjunto
completo de regras Firestore. **Se já tens regras para outras coleções**, integra
primeiro o bloco `match /apoio_mensagens/{id}` nas tuas regras existentes e publica
essas regras pelo teu processo habitual. Não substituas as regras anteriores
por este ficheiro isolado.

As regras permitem apenas criar mensagens com os campos e limites previstos.
A aplicação não pode ler, alterar ou apagar as mensagens. A consulta e gestão
são feitas por ti na consola Firebase, com as permissões do projeto.
Não uses uma regra geral que permita ler ou escrever todas as coleções.

Este é um canal público de criação para a BETA, necessário também para
convidados. A validação dos campos não impede spam nem limita envios por pessoa.
Antes de uma divulgação alargada, será preciso acrescentar proteção contra abuso
no serviço de receção. Esta versão ainda não envia tokens App Check; ativar a
sua obrigatoriedade no Firestore bloquearia o formulário.

## 4. Experimentar e publicar a Web

Depois de `flutter analyze` e `flutter test` terminarem sem erros:

```powershell
flutter run -d chrome
```

1. Como convidado, abre o balão e **Enviar opinião ou sugestão**.
2. Envia uma mensagem tua de teste; podes deixar o email vazio.
3. Só deve aparecer **Mensagem enviada** depois da confirmação do Firebase.
4. Na consola, abre **Firestore Database > Data > apoio_mensagens** e confirma
   a mensagem, categoria e data. Abre o documento para ler o texto completo.
5. Experimenta também **Comunicar um problema**, deixando um email para resposta.
6. Verifica o balão na garagem, os temas claro/escuro e um ecrã de telemóvel.

Depois de parares a execução, publica com a configuração de Hosting que já usas:

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

O endereço continua a ser [o-meu-pendura.web.app](https://o-meu-pendura.web.app/).

## Se um envio falhar

O **F5 do VS Code** e `flutter run -d chrome` são formas válidas de iniciar a
versão Web. No VS Code, confirma que o dispositivo selecionado é **Chrome**.

Se substituíste todo o ZIP, ou o formulário disser que o envio não está
configurado, pára primeiro a app com **Shift + F5**. Executa
`dart run tool/preparar_contas.dart` e inicia novamente com **F5**.
O comando volta a ligar `lib/configuracao_contas.dart` às opções reais de
`lib/firebase_options.dart`. É preciso reiniciar a execução para voltar a passar
pela inicialização; uma recarga a quente não executa novamente o `main()`.

Esta revisão permite também ao formulário usar as opções públicas do projeto
quando a aplicação Firebase ainda não estiver inicializada. Não exige que o
convidado crie conta. A ausência de configuração, a recusa de autorização e os
erros de rede passaram a ter mensagens diferentes.

Se já instalaste a versão anterior, podes copiar apenas
`lib/apoio_firebase.dart` e `test/apoio_test.dart` deste ZIP. Não é preciso
voltar a publicar as regras: não foram alteradas nesta revisão.

O formulário mostra a falha e conserva o texto enquanto fica aberto. Podes
tentar novamente ou escolher **Copiar mensagem** e enviá-la manualmente para o
email de suporte. O formulário precisa de Internet, mesmo quando a garagem
funciona localmente.

O pedido usa um identificador fixo quando repetes a mesma mensagem, para não
criar dois documentos se a confirmação da primeira tentativa se perder.
Uma falha de ligação pode deixar o resultado por confirmar; verifica a coleção
se uma mensagem de teste não tiver confirmação. Fechar o formulário descarta o
rascunho; não há gravação local de mensagens nem fila de envio em segundo plano.

Se a ligação funcionar mas todos os envios falharem, confirma o projeto
Firebase ligado, a existência da base `(default)`, as regras publicadas e as
quotas do projeto. As restrições da chave pública, se existirem, têm de permitir
a Cloud Firestore API no domínio usado para testar/publicar. Nunca coloques
credenciais de administração ou contas de serviço na app.

Durante uma execução de desenvolvimento com F5, o terminal/consola de depuração
mostra uma linha começada por `[apoio]` quando há uma falha. Não regista a
mensagem, email, chave, credenciais ou URL do pedido. Essa linha permite
distinguir estes casos:

| Diagnóstico | O que verificar |
| --- | --- |
| `configuracao_ausente`, `configuracao_invalida` ou `configuracao_erro` | Voltar a executar `preparar_contas.dart` e reiniciar a app. |
| `ligacao_bloqueada` | Rede, firewall ou bloqueio do pedido no navegador. |
| `autorizacao_http_403` | Regras publicadas, restrições da chave pública e eventual obrigatoriedade de App Check. |
| `servico_nao_encontrado` | Projeto e existência da base `(default)`. |
| `quota_excedida` | Quotas do projeto. |
| `erro_interno` | Erro da aplicação; comunicar o diagnóstico ao suporte. |

## Validação desta entrega

Foram acrescentados testes de validação, pedidos HTTP simulados, navegação,
comportamento em ecrã estreito, confirmação do envio, falhas e repetição sem
duplicação do identificador. Foram verificadas a sintaxe Dart e as importações
locais. Estes testes novos ainda não foram executados em Flutter aqui.

Esta revisão acrescenta testes para configuração ausente, recuperação das
opções sem iniciar sessão, separação de erros internos/rede e diagnóstico sem
conteúdo do pedido. O teste do botão de voltar em português mantém a correção.

A revisão automática deste ambiente bloqueou anteriormente a execução da
verificação do Flutter por detetar acesso a metadados da infraestrutura. Por
isso, `flutter analyze` e `flutter test` ficam a executar no teu PC. A publicação
das regras e o envio real para o teu Firebase também ficam por confirmar com os
passos acima; não foi enviado nenhum formulário para produção nesta preparação.

## Documentação oficial

- [Criar uma base de dados Firestore](https://firebase.google.com/docs/firestore/quickstart)
- [Pedidos REST e regras de acesso](https://firebase.google.com/docs/firestore/use-rest-api)
- [Condições das regras Firestore](https://firebase.google.com/docs/firestore/security/rules-conditions)
- [Confirmação de gravações](https://firebase.google.com/docs/firestore/reference/rest/v1/projects.databases.documents/commit)
