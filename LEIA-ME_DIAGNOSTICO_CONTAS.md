# Diagnóstico do arranque das contas — BETA TEST 0.2.1

A mensagem anterior escondia a exceção que fez falhar o arranque do Firebase.
Esta revisão passa a mostrar **Código: ...** e **Copiar diagnóstico** no ecrã
de entrar/criar conta, mantendo o modo convidado disponível.

O código identifica a categoria, o plugin e a fase em que o arranque falhou.
Não inclui a mensagem bruta da exceção, as opções Firebase, o email ou a
palavra-passe escritos no formulário.

Esta revisão acrescenta informação de diagnóstico; a causa concreta da falha
publicada ainda precisa de ser confirmada pelo código apresentado. Não
altera os veículos, os dados guardados, as regras do Firestore ou os projetos.

## Aplicar no projeto já configurado

1. Pára a app com **Shift + F5** e extrai o ZIP atualizado para
   `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
2. Executa um comando de cada vez:

```powershell
dart run tool/preparar_contas.dart --web
flutter analyze
flutter test test/arranque_contas_test.dart test/diagnostico_contas_page_test.dart
```

O ZIP preserva `lib/firebase_options.dart` e `lib/configuracao_contas.dart`.
O primeiro comando confirma a ligação à configuração já gerada no teu PC.

O parâmetro `--web` verifica também se o ficheiro FlutterFire inclui opções
para Web. Se só contiver Android, o comando pára e indica como atualizar as
opções do mesmo projeto com `--platforms=web,android`. Nesse caso, segue essa
indicação e repete a preparação antes de avançar.

3. Podes começar por F5 no Chrome, sem nova publicação. Entra em **Entrar ou
   criar conta**. Se o serviço falhar, toca em **Copiar diagnóstico** e envia
   esse texto ao suporte. Não é necessário preencher o formulário para obter
   o código.
4. Para verificar a versão publicada, depois de validar:

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

Abre `https://o-meu-pendura.web.app/` numa janela privada e consulta o ecrã de
conta. A presença de **Código:** e **Copiar diagnóstico** confirma que estás
a ver esta revisão quando o arranque falha. Se ainda aparecer apenas a
mensagem antiga, falta receber a nova compilação nesse navegador.

## Como interpretar o código

- `firebase/configuracao-ausente`: o ficheiro de ligação devolveu opções nulas.
- `firebase/opcoes-incompletas`: faltam campos obrigatórios nas opções.
- `firebase/plataforma-nao-configurada`: as opções FlutterFire não incluem a
  plataforma em que a app arrancou.
- `firebase/<plugin>/<código>`: código devolvido pelo SDK Firebase.
- `firebase/tempo-limite`: o arranque excedeu um tempo limite.
- `firebase/arranque/<tipo>`: outra falha, identificada pelo tipo e sem expor
  a mensagem bruta.

O sufixo indica a fase: `configuracao`, `inicializacao`, `autenticacao` ou
`idioma`. É necessário interpretar o código real antes de mudar opções do
projeto, fornecedores de login ou regras.

## Verificação

Foram acrescentados testes de falhas de arranque, manutenção do modo
convidado, códigos de erro seguros e cópia do diagnóstico sem os dados do
formulário. A sintaxe e as importações foram verificadas. Os testes Flutter
precisam de ser executados no teu PC; não foram executados neste ambiente.

Referências verificadas:
- https://firebase.google.com/docs/flutter/setup
- https://pub.dev/documentation/firebase_core/latest/firebase_core/FirebaseException-class.html
