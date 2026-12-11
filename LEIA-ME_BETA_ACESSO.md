# Atualização BETA TESTER V1

As instruções atuais, incluindo apoio autenticado, consentimento de contagem,
limpeza de dados e cópia privada, estão em **LEIA-ME_BETA_TESTER_V1.md**.
As notas abaixo documentam a edição anterior 0.2.1; não as uses para configurar
as novas regras de apoio ou o contador da V1.

---

# BETA TEST 0.2.1 — acesso, prazo e ativações Android

Esta atualização mantém a assinatura e a versão pública e sobe o número da
compilação. Se a última foi a 2, a próxima distribuição será a 3.
O ZIP contém os ficheiros de atualização do projeto, não um APK compilado.

## 1. Atualizar o projeto e publicar as regras

Pára a execução no VS Code. Extrai o ZIP completo para
G:\Projetos\o_meu_pendura, substituindo os ficheiros.
Mantém o pubspec, as opções Firebase, as pastas nativas e a assinatura privada
que já estão no PC.

Na pasta do projeto:

    firebase.cmd deploy --only firestore:rules --project o-meu-pendura --config firebase.apoio.json

O ficheiro firestore.apoio.rules contém agora as regras do apoio E da BETA.
Continua a permitir enviar mensagens de apoio, incluindo depois do fecho.
Não publiques uma cópia antiga deste ficheiro, pois substituiria as regras novas.

## 2. Criar a configuração no Firestore

No projeto o-meu-pendura, abre Firestore Database > Dados.
Cria a coleção beta_config e o documento publica.
Adiciona exatamente estes campos e tipos:

| Campo | Tipo no Firestore | Valor |
| --- | --- | --- |
| ativa | boolean | true |
| fimExclusivo | timestamp | 1 de fevereiro de 2027, 00:00:00 UTC |

Em Lisboa, nesta data, a hora é igual a UTC. Assim, todo o dia
31 de janeiro de 2027 está incluído. O prazo é EXCLUSIVO: a partir das
00:00 de 1 de fevereiro deixam de ser autorizadas alterações.
O campo deve ser timestamp, não string/texto.

Não cries documentos em beta_acesso. A app consulta um caminho próprio
que pode estar ausente: uma resposta autorizada inclui a hora do servidor.
Não cries manualmente o contador nem os registos de instalações.

Para suspender o teste, muda ativa para false. Para o prolongar, altera
fimExclusivo para uma data futura. O aviso da entrada indica a data prevista;
o acesso efetivo usa sempre a configuração do servidor.

Se a configuração ou as regras estiverem ausentes, a app mantém a consulta
e a exportação e explica que não conseguiu autorizar a edição.

## 3. Gerar e testar o novo APK

    dart run tool/criar_apk_beta.dart

O comando prepara a app, executa flutter analyze e flutter test, compila,
assina com a chave existente e verifica o APK antes de o colocar em dist.
Mantém uma cópia privada de TriniSat_Privado.
Distribui apenas o novo APK aprovado de dist.

Confirma no telemóvel:

1. Entrar ou criar conta; não existe entrada normal como convidado.
2. Adicionar o primeiro veículo; a adição do segundo é recusada.
3. Entrar novamente com a mesma instalação: o total de ativações não sobe.
4. Ativar temporariamente ativa=false no Firestore e tocar em guardar.
   A gravação é recusada e a app passa para consulta.
5. Exportar uma cópia completa, abrir o relatório e gerir/eliminar a conta
   continuam disponíveis em consulta.
6. Repor ativa=true e verificar acesso online para retomar o teste.
7. Desligar a Internet e tentar guardar: os dados anteriores são preservados.
8. Confirmar que a parabólica aparece no canto inferior direito, com 96 px
   e opacidade 80%, sem sobrepor os botões.

O Web usa o mesmo controlo de acesso, mas não entra no contador Android.
Execuções Android em debug também não contam; a contagem é das versões release.
Para publicar o site atualizado, segue LEIA-ME_PUBLICAR_WEB.md.

## 4. Consultar as ativações

Após o primeiro acesso autorizado de um APK Android atualizado, no Firestore:

- beta_estatisticas > publica > total: total de ativações Android registadas.
- beta_instalacoes: um documento por identificador aleatório de instalação,
  com criadaEm, versao, compilacao e plataforma.

O ID é criado aleatoriamente na app e guardado localmente. O registo não
contém UID da conta, email, nome, IMEI ou outros identificadores do hardware.
Entrar com outra conta na mesma instalação não cria nova ativação.
A app informa os testadores na entrada e em Direitos de autor.

Esta é uma estimativa de instalações UTILIZADAS, não um inventário de aparelhos:
um APK instalado e nunca aberto/autenticado não aparece; reinstalar ou limpar
dados pode contar novamente; uma cópia dos dados da app feita pelo sistema
pode conservar o ID e subcontar. Uma falha temporária na contagem não bloqueia
o acesso à garagem e volta a ser tentada num próximo arranque.

O incremento e o registo são atómicos. Repetir o mesmo ID não duplica o total.
Só o proprietário, através da consola/administração, consulta o contador.
Um utilizador tecnicamente preparado pode fabricar novos IDs com a sua conta;
estes dados não devem servir como prova de aparelhos físicos nem para faturação.
Não foi acrescentado Firebase Analytics.

## 5. Dados anteriores e fecho

- A BETA exige conta para adicionar, editar ou restaurar dados.
- O limite é de uma viatura por garagem; garagens antigas maiores são conservadas
  e não podem aumentar. Enquanto o teste estiver ativo podem ser editadas/removidas.
- A entrada oferece Consultar dados anteriores para recuperar a garagem de
  convidado, sem permitir alterações ou restauros.
- Na conta, com acesso ativo e garagem vazia, pode copiar-se um veículo de
  convidado. Se houver vários, escolhe-se um; os restantes originais ficam intactos.
- Quando termina, está suspensa ou não há confirmação online, permite consultar
  relatórios, exportar a cópia completa com anexos e gerir/eliminar a conta.
  Não elimina dados automaticamente.
- Não persiste autorizações entre arranques. Cada gravação exige confirmação
  online; a sessão é revalidada ao retomar e periodicamente em primeiro plano.
  Entre respostas usa tempo decorrido, sem confiar na data do aparelho.
- Os avisos novos são limitados ao prazo autorizado. Ao detetar perda de acesso,
  a app cancela os avisos pendentes.

Uma atualização não altera APKs antigos já instalados. A compilação anterior
sem este controlo não pode ser desativada retroativamente. Retira o APK antigo
dos locais de partilha e pede aos testadores para atualizarem. O controlo destina-se
ao uso normal da versão oficial; alterações ao binário podem contornar lógica local.

## Verificações de desenvolvimento

A política de acesso tem um validador Dart sem Flutter:

    dart run tool/validar_politica_beta.dart

Foram executadas 14 verificações da política de acesso e 10 testes das regras
num emulador Firestore de demonstração. Os testes Flutter adicionados cobrem
também o REST, o contador e a interface. A execução Flutter completa e a
compilação Android têm de decorrer no PC com o projeto nativo e dependências.

Para repetir os testes das regras, opcionalmente:

    npm.cmd install --prefix tool/testes_firestore
    firebase.cmd emulators:exec --project demo-pendura-beta --config firebase.beta.emuladores.json --only firestore "node --test tool/testes_firestore/beta.test.mjs"

Os testes usam apenas o emulador e o projeto demo-pendura-beta; nunca o projeto
de produção. A recusa de pedidos nos testes negativos é esperada.

Referências técnicas:

- https://firebase.google.com/docs/firestore/reference/rest/v1/projects.databases.documents/batchGet
- https://firebase.google.com/docs/firestore/manage-data/transactions
- https://firebase.google.com/docs/reference/rules/rules.firestore.Request
