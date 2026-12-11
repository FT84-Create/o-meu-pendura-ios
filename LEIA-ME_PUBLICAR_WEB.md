# Publicar O Meu Pendura — BETA TEST 0.2.1

Para gerar um APK de teste público e disponibilizá-lo também por ligação
Firebase, segue `LEIA-ME_TESTE_PUBLICO_ANDROID.md`.

Se a preparação não resolver a indisponibilidade das contas, esta revisão
inclui **Código:** e **Copiar diagnóstico** no ecrã de conta. Segue
`LEIA-ME_DIAGNOSTICO_CONTAS.md` para identificar a falha concreta.

## Preparar a ligação às contas antes de compilar

As opções Firebase do teu projeto já foram geradas. No PowerShell, na pasta
`G:\Projetos\o_meu_pendura`, executa um comando de cada vez e avança só quando
o anterior terminar com sucesso:

```powershell
dart run tool/preparar_contas.dart
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

O primeiro comando deve indicar **Contas ligadas às opções Firebase do teu
projeto** ou **A ligação às contas já está preparada**. Gera ou atualiza
`lib/configuracao_contas.dart`, usando o `lib/firebase_options.dart` real do
teu projeto.

Se faltar `firebase_options.dart`, o comando pára e indica o passo de
configuração necessário. Não publiques uma compilação feita antes de
preparares esta ligação.

## Porque o serviço de contas podia ficar indisponível

As entregas anteriores incluíam um ficheiro de reserva de
`lib/configuracao_contas.dart`, que devolvia opções nulas. Extrair o ZIP
completo podia substituir o ficheiro que já tinhas preparado. Se a app fosse
compilada nessa altura, o arranque das contas na Web ficava indisponível.

Esta entrega deixa de incluir esse ficheiro gerado. Assim, as próximas
extrações não o substituem. Também não inclui nem substitui
`lib/firebase_options.dart`. Para uma instalação nova, corre
`dart run tool/preparar_contas.dart` antes da análise, dos testes e da
compilação.

Para corrigir a publicação que já fizeste, basta executar os três comandos
acima no projeto atual. Não é necessário extrair novamente este ZIP.

## Confirmar a configuração gerada

Se precisares de verificar, `lib/configuracao_contas.dart` deve importar
`firebase_options.dart` e terminar com:

```dart
FirebaseOptions? opcoesFirebaseContas() => DefaultFirebaseOptions.currentPlatform;
```

Essa função não deve devolver `null` na compilação ligada às contas.

## Versão e teste online

Em `pubspec.yaml`, a identificação da compilação BETA TEST 0.2.1 é:

```yaml
version: 0.2.1+1
```

Depois de **Deploy complete!**, abre `https://o-meu-pendura.web.app/` e atualiza
a página com **Ctrl + F5**. Experimenta criar uma conta de demonstração,
confirmar o email, sair e voltar a entrar.

Se ainda aparecer a mesma mensagem de indisponibilidade após estes passos,
regista o resultado dos comandos e confirma o conteúdo de
`lib/configuracao_contas.dart`. O ecrã, por si só, não identifica outras
possíveis falhas de arranque do SDK Firebase.

A configuração foi confrontada com a documentação oficial:
https://firebase.google.com/docs/flutter/setup
