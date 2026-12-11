# Guia prático e símbolo da app — BETA

Para a entrega mais recente, com Eliminar conta e limpeza do perfil local,
segue `LEIA-ME_ELIMINAR_CONTA.md`.

Esta entrega reúne as alterações anteriores e acrescenta o guia de utilização.
Usa este ficheiro para instalar a atualização completa.

Se já instalaste o guia e recebeste falhas nos testes, segue
`LEIA-ME_CORRECAO_GUIA.md` para aplicar a correção correspondente.

## O que vais encontrar

- O símbolo aprovado, com telhado e carro, no início, nos botões de voltar ao
  início, na garagem, na prévia de aspeto e na área Sobre.
- O mesmo desenho no pequeno ícone das notificações Android. O ícone de
  instalação, favicon e ícones Web mantêm o desenho com telhado já aprovado.
- **Como usar a app** no ecrã de entrada e dentro do balão de ajuda, acessível
  também a partir da garagem.
- Um guia com 14 temas, instruções numeradas, Anterior, Seguinte, Concluir guia
  e um índice para ir diretamente ao tema pretendido. Pode ser consultado
  novamente quando quiseres; não aparece automaticamente ao abrir a app.
- `GUIA_UTILIZADOR.md`, com os mesmos passos para ler fora da aplicação.

O guia cobre conta/convidado, primeira viatura, ficha e prazos, manutenção,
intervenções e leitura de documentos, despesas, abastecimentos/carregamentos,
documentos, avisos/calendário, serviços, PDF, cópias de segurança,
personalização e contacto de apoio.

## Aplicar no projeto existente

1. Pára a app no VS Code com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai **todo o conteúdo** do ZIP para `G:\Projetos\o_meu_pendura`,
   substituindo os ficheiros. Inclui `lib`, `test`, `tool`, `assets`, os
   ficheiros de instruções e `flutter_launcher_icons.pendura.yaml`.
3. No PowerShell, na pasta do projeto, executa um comando de cada vez:

```powershell
dart run tool/preparar_contas.dart
dart run tool/preparar_icone.dart
flutter analyze
flutter test
```

O primeiro comando gera ou atualiza a ligação ao `firebase_options.dart` que
já tens. O ZIP atual não inclui `lib/configuracao_contas.dart`, para preservar
essa configuração gerada nas próximas extrações. Numa instalação nova,
executa-o antes da análise, dos testes e da compilação. Não precisas de voltar
a executar FlutterFire configure se as opções já estão preparadas.

O segundo comando usa o gerador de ícones que já instalaste e copia também o
novo recurso de notificação para o Android. Uma eventual cópia do recurso
anterior fica em `tool/copias_icone/`, fora dos recursos de compilação.
Se o gerador estiver em falta, instala-o com
`flutter pub add --dev flutter_launcher_icons` e repete esse segundo comando.

O símbolo dentro da app é vetorial e não exige outra dependência ou novo
registo de assets. O ZIP atualiza o projeto que já tens: não inclui nem
substitui o teu `pubspec.yaml`, as opções Firebase geradas, a configuração de
Hosting, Gradle ou as pastas nativas.

## Confirmar na app

1. Abre com F5 no Chrome. Confirma o símbolo com telhado no topo do início.
2. Toca em **Como usar a app**. Percorre os primeiros passos, experimenta
   **Anterior** e abre **Escolher tema** para consultar Cópia de segurança.
3. Escolhe o último tema e toca em **Concluir guia**: regressas à página onde
   abriste o guia. A seta superior permite sair a qualquer momento.
4. Entra na garagem, abre o balão de ajuda e confirma o acesso ao mesmo guia.
5. No PC, reduz e maximiza a janela. No telemóvel, confirma que o texto pode
   deslizar e que os botões de navegação continuam acessíveis.

## Android

Depois de a análise e os testes passarem:

```powershell
flutter build apk --debug
```

Instala `build\app\outputs\flutter-apk\app-debug.apk` sobre a versão atual.
Confirma o início, a garagem e o guia. Se as notificações já estiverem
configuradas, o próximo aviso usa também o desenho com telhado.

## Publicar a Web

Depois de validar:

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

Abre `https://o-meu-pendura.web.app/` e confirma **Como usar a app**. Uma
atualização completa da página pode ser necessária para receber os novos
ficheiros. Mantém os dados do site: a garagem Web fica guardada no navegador.
Esta atualização não exige publicar novamente as regras do Firestore.

## Validação desta entrega

Foi verificada a sintaxe Dart, a resolução das importações locais, a
consistência dos 14 temas entre app e guia escrito, o recurso XML Android e a
correspondência do desenho vetorial com o SVG aprovado.

Foram acrescentados testes de navegação desde o início e a Ajuda, percurso
completo, escolha de tema, conservação dos dados e apresentação com texto
ampliado. `flutter analyze`, `flutter test` e as compilações precisam de ser
executados no teu PC; não foram executados neste ambiente.
