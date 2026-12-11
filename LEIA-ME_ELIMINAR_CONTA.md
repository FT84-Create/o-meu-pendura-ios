# Eliminar conta — O Meu Pendura BETA

## Correção para quem já instalou esta funcionalidade

Se o teste de limpeza apresentou `SharedPreferencesAsyncPlatform instance
must be set`, substitui apenas `lib/main.dart` e
`test/limpeza_dados_conta_test.dart` pelos ficheiros deste ZIP.

O armazenamento do teste passa a ser criado depois do simulador, em cada
`setUp`. Foram também acrescentadas as chavetas indicadas pela análise.
Executa `flutter analyze` e `flutter test test/limpeza_dados_conta_test.dart`.
Ao copiar só esses dois ficheiros, manténs a configuração Firebase que já
preparaste.

## O que esta entrega acrescenta

Em **A minha conta → Eliminar conta**, o utilizador vê o alcance da operação,
introduz a palavra-passe atual, marca a confirmação e escolhe **Eliminar
definitivamente**.

A app confirma a palavra-passe com o Firebase e elimina a conta. Depois limpa
a garagem desse perfil **neste aparelho/navegador**: veículos, intervenções,
manutenções, despesas, abastecimentos, documentos, fotografias e preferências
de avisos. A troca de sessão retira os avisos desse perfil e volta ao início.

A garagem de convidado, outras contas e as preferências gerais de aspeto são
independentes. Se um ficheiro estiver também referido por outra garagem local,
essa referência é preservada.

As cópias exportadas, PDFs partilhados, originais da galeria e dados guardados
em outros aparelhos continuam nesses locais. A app não tem controlo remoto
sobre esses ficheiros. As mensagens de apoio antigas não têm uma associação
automática ao UID da conta: pedidos de remoção dessas mensagens com dados
pessoais são tratados pelo suporte, tal como é indicado no ecrã de eliminação.

## Instalar esta atualização

1. Pára a app no VS Code com **Shift + F5**.
2. Extrai todo o conteúdo do ZIP para `G:\Projetos\o_meu_pendura`, substituindo
   os ficheiros. A implementação de contas e o respetivo suporte de testes
   foram atualizados em conjunto.
3. No terminal da pasta do projeto, executa um comando de cada vez:

```powershell
dart run tool/preparar_contas.dart
flutter analyze
flutter test test/eliminacao_conta_test.dart test/limpeza_dados_conta_test.dart test/eliminar_conta_page_test.dart
```

O primeiro comando gera ou atualiza a ligação ao `firebase_options.dart` já
existente. O ZIP atual preserva os ficheiros Firebase gerados no teu projeto;
vê `LEIA-ME_PUBLICAR_WEB.md`. Não é necessário adicionar pacotes,
voltar a gerar ícones ou publicar regras do Firestore para esta funcionalidade.

Depois de os testes específicos passarem, confirma o conjunto:

```powershell
flutter test
```

## Experimentar sem usar a tua conta principal

1. Abre a app no Chrome com F5 e cria uma conta de teste com um email a que
   tenhas acesso.
2. Nessa conta, acrescenta uma viatura de demonstração e um anexo de exemplo.
3. Abre A minha conta → Eliminar conta. Experimenta primeiro **Cancelar** e
   confirma que a garagem continua intacta.
4. Volta ao ecrã de eliminação e experimenta uma palavra-passe errada. A conta
   e os dados devem continuar disponíveis.
5. Introduz a palavra-passe correta, marca a confirmação e elimina. A app
   regressa ao início com **Conta eliminada**.
6. Na consola Firebase, em Authentication → Users, confirma que essa conta de
   teste desapareceu. Podes criar uma conta nova com o mesmo email; terá um
   novo perfil, sem a garagem eliminada.
7. Confirma que a garagem de convidado e outra conta de teste continuam com os
   seus dados.

Se a eliminação no Firebase for confirmada mas a limpeza local falhar, a app
mostra a pendência e **Concluir limpeza local**. Pode repetir a limpeza sem
repetir a eliminação da conta. A limpeza pendente é também retomada ao abrir
a app ou ao regressar a ela. O registo é local e não contém a palavra-passe.

## Android e Web

Para instalar no telemóvel:

```powershell
flutter build apk --debug
```

Instala `build\app\outputs\flutter-apk\app-debug.apk` e repete o teste com outra
conta de demonstração. Para publicar a Web atualizada:

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

## Dados e cópias durante a BETA

Podemos planear a eliminação de contas e mensagens de teste que estejam no
Firebase antes do lançamento, com aviso aos testadores e confirmação dos
dados a abranger. Esta entrega não executa uma limpeza global do projeto.

Os dados locais exigem uma ação no respetivo aparelho, e os ficheiros que o
testador exportou ficam sob o seu controlo. Uma conta eliminada não impede a
restauração de uma cópia exportada para outro perfil.

Se o objetivo for deixar de permitir a utilização de versões BETA antigas,
isso exige um mecanismo próprio de validade ou verificação de versão. As
versões atuais podem funcionar como convidado sem Internet; não oferecem
desativação ou apagamento remoto garantidos. Não foi acrescentado um prazo de
validade nesta entrega.

## Verificação e próxima etapa

Foram acrescentados testes do fluxo de confirmação, palavra-passe recusada,
troca de sessão, proteção de outros perfis, limpeza de anexos, conservação de
cópias exportadas e recuperação de uma limpeza interrompida. A sintaxe Dart,
as importações e as APIs usadas foram verificadas. `flutter analyze`, os
testes Flutter e as compilações precisam de correr no teu PC; não foram
executados neste ambiente.

Foi verificada também a implementação oficial de `delete()` e
`reauthenticateWithCredential()`:
https://firebase.google.com/docs/auth/flutter/manage-users

A próxima etapa para as lojas é preparar a política de privacidade e a página
pública para pedidos de eliminação, com o tratamento dos pedidos sobre
mensagens de apoio e dos dados que possam existir fora deste aparelho.
