# Android — BETA TESTER V1

As instruções atuais estão em **LEIA-ME_BETA_TESTER_V1.md**.
A versão técnica passou de 0.2.1 para 1.0.0-beta.1. A compilação continua a subir
com a assinatura de distribuição existente.

1. Extrai o ZIP completo para o projeto.
2. Publica as novas regras com a configuração firebase.apoio.json.
3. Executa dart run tool/criar_apk_beta.dart.
4. Testa o novo APK de dist e distribui apenas esse APK.

O ZIP é código de desenvolvimento privado; não é o ficheiro para os testadores.
O comando prepara os documentos e a dependência App Check, analisa e testa,
guarda uma cópia privada das fontes e só depois compila e assina.

O App Check necessita de configuração pelo proprietário e de testes no
telefone e Web antes de se tornar obrigatório. Segue o guia principal.
Mantém uma segunda cópia privada do keystore, key.properties e símbolos.
