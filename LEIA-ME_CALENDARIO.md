# Calendário Google, iPhone e telemóvel de teste

## O que foi acrescentado

No menu **⋮** de cada veículo existe **Adicionar ao calendário**. A página lista
as datas de inspeção, seguro e manutenções planeadas que guardaste.

- **Android:** abre o editor da app de calendário instalada. Escolhe Google
  Calendário se o utilizas, seleciona a conta/calendário e confirma o evento.
- **iOS:** abre o editor de eventos do sistema. Seleciona um calendário Apple,
  iCloud ou de uma conta Google que esteja configurada e disponível para escrita
  no calendário do iPhone.
- **Chrome:** abre o Google Calendário no navegador. Pode ser necessário iniciar
  sessão. Existe também um botão explícito Google Calendário em cada prazo.

O título, a data e uma nota identificam o veículo e o prazo. Não se enviam VIN,
fotografias, faturas ou o histórico de intervenções. Os eventos são de dia inteiro,
com fim exclusivo no dia seguinte, para manter a data ao mudar de fuso.

É uma adição manual, com confirmação no calendário. Se alterares ou eliminares
um prazo na app, atualiza também o evento no calendário. Adicionar o mesmo prazo
mais de uma vez pode criar duplicados. Não há sincronização automática nem
acesso à lista dos teus calendários/eventos através de uma conta da app.

Os avisos do calendário são definidos no próprio editor. As notificações locais
da app continuam a usar as preferências do sino; não são transferidas para os
avisos do calendário e podes receber avisos de ambos.

## Aplicar a atualização

1. Para a app no VS Code com **Shift + F5**.
2. Extrai o ZIP completo para `G:\Projetos\o_meu_pendura`, substituindo ficheiros
   e mantendo os restantes ficheiros do projeto.
3. No terminal da pasta do projeto, executa:

```powershell
dart run tool/preparar_calendario.dart
flutter pub get
flutter analyze
flutter test
```

4. Executa de novo com **F5**. Faz uma execução nova porque foi acrescentada uma
   integração nativa; hot reload não regista um plugin novo.
5. Experimenta **⋮ → Adicionar ao calendário** num veículo com prazos definidos.

O script regista a integração local em `packages/pendura_calendario` no pubspec
e prepara o Info.plist iOS quando este existe. Guarda os ficheiros anteriores
com `.antes_calendario` e pode ser executado novamente sem duplicar alterações.
Não altera o SDK Flutter, as restantes dependências, os identificadores da app
nem o formato dos dados/cópias existentes.

No Android, a integração não pede permissões READ_CALENDAR/WRITE_CALENDAR: o
editor do calendário trata de guardar o evento confirmado. Em iOS 17 ou superior,
usa o editor sem pedir acesso à base de dados de eventos. Em iOS 13–16, o sistema
pode pedir acesso ao calendário. O Info.plist inclui as descrições de utilização
necessárias no sistema antigo e para o preenchimento de contactos/locais no editor.

No Android, abrir o editor não confirma se guardaste o evento; a app só indica
que abriu o calendário. No iOS, o editor devolve se guardaste ou cancelaste.
Se não houver app de calendário disponível, podes usar o botão Google Calendário.

## OnePlus 7 Pro com Android 12

Serve para os testes desta app. A configuração atual exige Android 7/API 24 ou
superior; Android 12 é API 31/32. Não é necessário substituir o Oppo pessoal.

Para começar por USB:

1. No OnePlus, ativa as opções de programador e **Depuração USB**.
2. Liga-o ao desktop com um cabo USB que suporte dados.
3. Desbloqueia o telemóvel e aceita a autorização de depuração.
4. No terminal do projeto, executa:

```powershell
flutter devices
```

Usa o identificador Android apresentado na lista para executar:

```powershell
flutter run -d IDENTIFICADOR_DO_ONEPLUS
```

Substitui `IDENTIFICADOR_DO_ONEPLUS` pelo valor real. Se o telemóvel não surgir,
confirma o cabo, a autorização, o modo USB e, no Windows, o controlador USB/ADB.
Se estás ligado remotamente, a ligação deve ser ao desktop que executa o Flutter.

Testa fotografias, PDFs, manutenções, cópias, o calendário e o botão de notificação
de teste com a app em segundo plano. No Google Calendário, confirma a conta e a
data antes de guardar; verifica que aparece um só dia, incluindo perto da mudança
da hora. Cancela também uma adição e confirma que não é anunciada como guardada.

O OnePlus com Android 12 não cobre os pedidos de permissão de notificações do
Android 13 ou posterior; essa parte deve ser testada também num Android mais
recente, como o Oppo. O comportamento iOS exige teste num iPhone e compilação
num Mac com Xcode.

## Verificação e referências

O manifesto Android declara os dois tipos de eventos em consultas separadas.
Cada `<intent>` dentro de `<queries>` tem uma ação e um único tipo de dados;
dois tipos no mesmo `<intent>` impedem a instalação do APK com
`INSTALL_PARSE_FAILED_MANIFEST_MALFORMED`. O teste
`test/calendario_manifesto_test.dart` verifica esta restrição.

Os testes incluídos verificam datas/URLs, a preparação idempotente, a comunicação
com o editor e o comportamento da página. Os testes que exigem Flutter devem ser
executados no teu PC. Os editores reais, permissões e a gravação nos calendários
Google/Apple precisam de validação nos dispositivos; não foram executados builds
Android/iOS neste ambiente.

- [Intents de calendário Android](https://developer.android.com/guide/components/intents-common#InsertCalendar)
- [EventKit e EventKitUI no iOS](https://developer.apple.com/documentation/eventkit/accessing-calendar-using-eventkit-and-eventkitui)
- [Ligar um dispositivo Android para testes](https://developer.android.com/studio/run/device)
