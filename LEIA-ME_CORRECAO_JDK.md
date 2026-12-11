# Correção da deteção do JDK — BETA TEST 0.2.1

O gerador anterior procurava Java apenas em JAVA_HOME, no caminho habitual
do Android Studio e no PATH. Isso deixava de fora instalações personalizadas
que o Flutter já sabia utilizar.

Esta revisão consulta primeiro `flutter config --machine`, que pode devolver
o JDK calculado pelo próprio Flutter. Também reconhece a configuração textual,
as instalações por utilizador e a indicação «Java binary at» de
`flutter doctor -v`. Uma pasta só é aceite se contiver java e keytool.

## Aplicar e repetir

1. Extrai o ZIP atualizado para `G:\Projetos\o_meu_pendura`, substituindo os
   ficheiros. Inclui a pasta `tool`, que contém o novo `localizar_jdk.dart`.
2. Executa novamente o mesmo comando:

```powershell
dart run tool/criar_apk_beta.dart
```

No início aparece «A consultar o JDK indicado pelo Flutter…», seguido de
«JDK encontrado: ...». Depois o comando continua com a análise, os testes,
a compilação e a assinatura do APK, como descrito em
`LEIA-ME_TESTE_PUBLICO_ANDROID.md`.

Se continuar sem encontrar um JDK completo, executa `flutter doctor -v` e
envia apenas a linha «Java binary at: ...» para identificarmos a instalação.

## Verificação

Passaram 15 verificações Dart da nova deteção, usando respostas de configuração
e diagnóstico simuladas e pastas de teste com e sem keytool. Não foi necessário
executar Flutter ou Java nesses testes. A análise do novo módulo não encontrou
problemas. Foram acrescentados oito testes para o conjunto Flutter do projeto.

O gerador completo e o APK continuam a precisar de ser executados no teu PC.
