# Notificações no telemóvel

## O que foi acrescentado

- Um sino na garagem abre as preferências de notificações.
- Antecedência independente para inspeções, seguros e manutenções: no dia,
  1, 3, 7, 15, 30, 60 ou 90 dias antes. Cada categoria pode ser desligada.
- Hora escolhida pelo utilizador e opção de avisar também no próprio dia.
- A permissão do sistema só é pedida ao escolher **Guardar e ativar**.
- Em cada veículo, **Manutenções a realizar** permite criar, editar, eliminar
  ou concluir trabalhos com data. Concluir regista o trabalho no histórico
  com a data de hoje e retira os respetivos avisos.
- Ao alterar prazos, eliminar veículos, concluir manutenções ou restaurar uma
  cópia, a app substitui os avisos pendentes. Tocar num aviso abre a garagem.

Os avisos são locais, programados no sistema do telemóvel. Não precisam de um
servidor nem de internet para serem apresentados. O Chrome permite configurar
e pré-visualizar a agenda; esta versão não entrega avisos no navegador.

## Instalar no projeto existente (Windows)

1. Para a app com **Shift + F5**.
2. Extrai todo o ZIP para `G:\Projetos\o_meu_pendura`, substituindo ficheiros.
   Mantém os restantes ficheiros do projeto.
3. No terminal da pasta do projeto, executa:

```powershell
flutter pub add flutter_local_notifications:21.0.0 flutter_timezone:5.1.1 timezone:0.11.2
dart run tool/preparar_notificacoes.dart
flutter pub get
flutter analyze
flutter test
```

As versões estão fixadas para a API usada nesta atualização. Não é preciso
atualizar Flutter nem alterar o `pdfrx: 2.6.6` já usado no projeto.

O script prepara permissões, receivers de agendamento/reinício, ícone branco,
preservação do ícone em release, desugaring e Java/Kotlin 17. Garante os mínimos
Android SDK 36, Android 7/API 24, AGP 8.11.1 e Gradle 8.13, sem baixar versões
mais recentes. As alterações Gradle ficam nos ficheiros existentes e os
identificadores da app são preservados. Na primeira execução que altera cada
ficheiro, guarda uma cópia com a extensão `.antes_notificacoes`.

Também prepara AppDelegate Swift ou Objective-C, iOS 13 ou superior e o
deployment target quando estes ficheiros existem. O projeto iOS precisa de
ser compilado e testado num Mac com Xcode; não é possível compilá-lo no Windows.
Não adiciona background modes, push remoto, certificados nem alarmes exatos.

Se o script detetar uma configuração personalizada que não consegue reconhecer,
para antes de escrever os ficheiros de configuração. Não substituas os ficheiros
nativos por exemplos completos: conserva os existentes e envia a mensagem do
script para ajustarmos apenas o necessário.

## Experimentar no Chrome

Executa novamente com **F5**. No sino, ativa a preferência, escolhe a
antecedência e guarda. A agenda mostra os prazos futuros que seriam avisados.
Estas preferências ficam neste navegador e não ativam permissões no Oppo.

Para manutenção: abre **⋮ → Manutenções a realizar → Planear manutenção**,
preenche o trabalho e a data. Inspeção e seguro continuam a usar as datas do
formulário **Editar** de cada veículo.

## Confirmar no Oppo Find X9 Pro

Com o telemóvel ligado por USB ao desktop, ativa as opções de programador e
depuração USB, aceita a autorização no telemóvel e executa:

```powershell
flutter devices
```

Usa o identificador Android mostrado na lista:

```powershell
flutter run -d IDENTIFICADOR_DO_TELEMOVEL
```

O identificador é específico do teu telemóvel; substitui esse texto pelo valor
real. Se estiveres ligado remotamente e o Oppo não estiver no desktop, podes
continuar os testes no Chrome e fazer este teste quando os puderes ligar.

Na app instalada:

1. Abre o sino, ativa notificações, guarda e permite o pedido do Android.
2. Confirma que o estado indica os avisos agendados.
3. Toca em **Testar aviso em 1 minuto** e põe a app em segundo plano ou fecha-a
   normalmente. Aguarda o aviso; a hora é aproximada e pode haver atraso.
4. Toca no aviso e confirma que abre a garagem.
5. Confirma também um prazo real próximo, altera-o e verifica a agenda.
6. Testa o reinício do telemóvel com um aviso futuro pendente.

O sistema pode limitar notificações por poupança de bateria, Não incomodar ou
permissões do canal. Se o Oppo não entregar o teste, verifica as definições de
notificações e de execução em segundo plano da app. **Forçar paragem** nas
definições do Android bloqueia a entrega até a app ser aberta novamente.
Esta função não elimina essas restrições do sistema.

## Datas, cópias e limites

- Cada aviso usa o fuso horário do dispositivo, com mudança de hora de verão.
  Ao voltar à app, a agenda é atualizada com o fuso atual.
- Não se inventam datas legais nem se renovam automaticamente seguros ou
  inspeções. Atualiza a próxima data no veículo quando tiveres novos dados.
- Avisos cuja data/hora já passaram são ignorados. Se a antecedência passou,
  o aviso no dia mantém-se quando essa opção está ativa e a hora ainda é futura.
- São agendados os **próximos 60 avisos** para respeitar o limite do iOS.
  Se houver mais, a app mostra quantos ficam por agendar e atualiza-os na
  próxima abertura. Não existe renovação ilimitada da agenda em segundo plano.
- As manutenções planeadas fazem parte das cópias de segurança. Cópias antigas
  continuam a abrir. Atualiza a app de destino antes de restaurar cópias novas.
- As preferências e permissões de notificações são de cada dispositivo e não
  são restauradas da cópia. Configura-as no novo telemóvel após o restauro.
- Se a garagem não puder ser lida, os avisos existentes são conservados e o
  erro é mostrado. Desativar notificações tenta sempre cancelar os pendentes.

## Verificação

Foram executados localmente os testes Dart da agenda e da preparação nativa,
incluindo horário de verão, antecedência, categorias desligadas, datas passadas,
limites, cancelamento, falhas, atualizações concorrentes e idempotência.
Os testes de integração Flutter estão incluídos para executar com `flutter test`.
A entrega real, permissões e comportamento após reinício precisam de confirmação
nos dispositivos Android/iOS. Não foram executados builds móveis neste ambiente.

Referências da configuração:

- https://pub.dev/packages/flutter_local_notifications/versions/21.0.0
- https://pub.dev/packages/flutter_timezone/versions/5.1.1
- https://pub.dev/packages/timezone/versions/0.11.2
