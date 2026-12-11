# O Meu Pendura — BETA TESTER V1

Este é o ZIP privado de desenvolvimento da TriniSat Solutions.
A gestão operacional é assegurada por Fernando M. Trindade, como gestor da empresa.
Não o distribuas aos testadores. Aos testadores envia apenas o APK assinado de dist.
O AAB é enviado à Play Console; os testes iOS são distribuídos pelo TestFlight.

A edição apresentada na app é BETA TESTER V1. A versão técnica é
1.0.0-beta.1; o número Android da compilação continua a subir, reutilizando
a assinatura já existente. Não é uma versão final comercial.

## Correção de 01/12/2026

Nesta atualização, o símbolo da TriniSat na entrada passa de 96 para 57,6
pontos (redução de 40%), mantendo o canto inferior direito, as margens e
a opacidade de 80%. O aviso BETA usa letra de 11 pontos no rodapé. O rodapé
ocupa o seu próprio espaço para não cobrir os botões, incluindo com texto ampliado.
A indicação da contagem Android está em A minha conta, junto de uma ligação
para Privacidade e preferências.

TriniSat Solutions passa a ser identificada como entidade responsável pelo
projeto e pelo tratamento dos dados. Fernando é tratado como gestor, sem ser
apresentado como responsável pelo tratamento. A versão dos documentos passa
a betatester-v1-2026-12-01, datada de 01/12/2026. A app apresenta os documentos
novamente após a atualização; continua a permitir consultar/exportar dados
anteriores e gerir ou eliminar conta sem aceitar uma nova edição.

- A preparação declara archive como dependência direta das ferramentas,
  além de App Check. Uma versão archive já declarada é preservada.
- Os testes de interface fazem scroll para construir os botões no fim das
  listas e esperam pelo layout antes de tocar. Confirmam também que o botão
  recebe realmente o clique.
- O teste do prazo das notificações ativa os avisos de seguro que pretende
  verificar e exige os dois avisos anteriores ao fecho. A opção null continua
  a significar que os avisos dessa categoria estão desativados.

A edição, o limite de uma viatura, a data de fecho, as preferências de
privacidade, a assinatura e o comportamento da garagem mantêm-se. Esta correção
não altera as regras Firestore já publicadas. Depois de substituir os ficheiros,
podes voltar a executar diretamente dart run tool/criar_apk_beta.dart.

## Aplicar e gerar o APK

Em A minha conta existe uma nota expansível sobre os planos previstos para
a versão final: FREE para uma viatura, PREMIUM para três com opção de mais
dois lugares por um valor extra, e PRO por subscrição para gestão de frotas
com várias viaturas e condutores. Os limites PRO, preços e condições finais
ficam por anunciar. A nota é informativa; a BETA pública conserva o limite
de uma viatura. O perfil desta BETA é identificado como BETA TESTER V1.

O bloqueio SeSecurityPrivilege na pasta desenvolvimento vinha de Set-Acl.
A proteção Windows usa agora icacls para alterar apenas as permissões de
acesso (DACL), sem escrever regras de auditoria. Antes de retirar a herança,
garante o acesso explícito do utilizador atual, SYSTEM e Administradores.
Retira outros acessos explícitos e confirma a proteção e as permissões de
herança antes de criar a cópia. Uma falha continua a interromper a geração.
Não altera as permissões das pastas superiores nem a chave de assinatura.

Se surgir uma falha de leitura ou gravação, o script identifica agora a etapa,
o caminho e o motivo da falha, incluindo o código do sistema quando disponível.
Uma falha ao proteger a pasta privada mostra também o diagnóstico do PowerShell.
Estes dados permitem distinguir permissões, falta de espaço, ficheiro bloqueado
ou uma verificação de segurança; a mensagem genérica anterior não permitia
identificar a causa. O diagnóstico não imprime conteúdos da assinatura,
palavras-passe ou tokens. Uma falha de limpeza da pasta temporária já não
esconde o erro principal nem invalida um APK que tenha sido aprovado.

A apresentação e o copyright usam apenas TriniSat Solutions e O Meu Pendura.
Os textos visíveis estão em lib/identidade_app.dart e lib/legais_page.dart.
Os termos e as páginas HTML/Markdown partem de lib/documentos_legais.dart.
A Política de Privacidade identifica a TriniSat Solutions como entidade
responsável pelo tratamento. As cópias privadas conservam a autoria e o
histórico de desenvolvimento.

1. Pára a app no VS Code. Extrai o ZIP completo para G:\Projetos\o_meu_pendura,
   substituindo os ficheiros. Mantém as pastas nativas, pubspec, opções Firebase
   e a pasta TriniSat_Privado existentes no PC.
2. Publica as novas regras conjuntas de apoio e acesso:

       firebase.cmd deploy --only firestore:rules --project o-meu-pendura --config firebase.apoio.json

3. Mantém a configuração já criada em beta_config/publica:

   | Campo | Tipo | Valor inicial |
   | --- | --- | --- |
   | ativa | boolean | true |
   | fimExclusivo | timestamp | 01/02/2027 00:00:00 UTC |

4. Executa:

       dart run tool/criar_apk_beta.dart

O comando prepara firebase_app_check numa versão compatível com o projeto
e declara archive diretamente, atualiza a versão técnica, obtém as dependências, prepara
imagens/contas e gera os documentos legais. Depois executa flutter analyze
e flutter test. Só continua se ambos passarem.

Antes de compilar, cria uma cópia privada verificável do desenvolvimento.
Compila em release, ofusca o código Dart, separa os símbolos, alinha o APK,
assina com a chave existente e verifica a distribuição, como na edição anterior.

O ficheiro aprovado é:

    dist/o_meu_pendura_BETA_TESTER_V1_N.apk

N é a compilação real. Se a última foi 2, será pelo menos 3. O terminal indica
o caminho. A pasta inclui também a soma SHA-256 e a ficha pública JSON.
O identificador Android e o certificado são verificados contra a distribuição
anterior; não são trocados silenciosamente.

## Gerar também o AAB para a Google Play

Depois de extrair esta atualização completa para o mesmo projeto, executa:

```powershell
dart run tool/preparar_protecao.dart
flutter pub get
dart run tool/criar_aab_beta.dart
```

Os dois primeiros comandos declaram também xml diretamente, para validar o
manifesto compilado. Mantêm versões archive/xml que já estejam declaradas.
O comando APK anterior continua disponível. Também podes usar
`dart run tool/criar_apk_beta.dart --aab`.

O resultado aprovado é `dist/o_meu_pendura_BETA_TESTER_V1_N.aab`, acompanhado
de SHA-256 e ficha JSON. O número N sobe a partir da última distribuição APK
ou AAB. As duas variantes usam a mesma assinatura privada e conservam as
verificações Flutter, a cópia privada, a ofuscação e os limites da BETA.
Não executes os dois comandos de geração ao mesmo tempo na mesma pasta.

O AAB é assinado com jarsigner, verificado em modo estrito contra o alias da
chave existente e validado com bundletool. São confirmados applicationId,
versionName, versionCode, ausência de depuração e permissão de Internet.
Só depois é copiado para dist. As assinaturas JAR anteriores são retiradas
antes da assinatura; módulos, recursos e licenças são preservados.

Na primeira geração AAB, o script transfere o bundletool oficial 1.18.3
(cerca de 33 MB) para a pasta privada de ferramentas. Confirma o tamanho e
o SHA-256 fixado antes de o executar, também quando reutiliza a cópia local.
Se uma firewall impedir a transferência automática:

1. Transfere [bundletool-all-1.18.3.jar](https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar)
   no browser e guarda-o numa pasta de ferramentas tua.
2. Na mesma janela PowerShell, indica o caminho real e repete a geração:

```powershell
$env:PENDURA_BUNDLETOOL = 'C:\Ferramentas\bundletool-all-1.18.3.jar'
dart run tool/criar_aab_beta.dart
```

Hash oficial esperado:
`a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29`.
Um ficheiro incompleto ou diferente é recusado.

Na Play Console, prepara uma versão em **Teste interno**, configura Play App
Signing, carrega o AAB de dist e adiciona os testadores. O AAB não se instala
diretamente no telemóvel. A Google gera os APKs de cada aparelho.

Para atualizar as instalações APK atuais através da Play Store, configura a
mesma chave existente como **chave de assinatura da app** no Play App Signing,
usando o processo de exportação cifrada apresentado pela consola. A chave de
upload que assina o AAB e a chave com que a Google assina os APKs são conceitos
distintos. Confirma o certificado de assinatura da app e o applicationId na
consola antes de distribuir; enviar o AAB com a chave antiga, por si só, não
garante que a Google use essa chave nos APKs entregues. Faz também um teste de
atualização no aparelho que já tem a BETA instalada. Conserva a cópia privada.
Se App Check estiver ativo, regista no Firebase o certificado de assinatura
da app usado pela Google Play.

Esta atualização contém código-fonte e os comandos de geração. O AAB real
é compilado e assinado no PC do responsável, onde estão o projeto Android
completo, o SDK e a chave privada. A aceitação pela Play Console depende
também da configuração da conta, da app e dos requisitos em vigor da loja.

Para iPhone, consulta [GUIA_TESTE_IOS.md](GUIA_TESTE_IOS.md).

Referências oficiais, consultadas em 01/12/2026:

- [Flutter: distribuir Android](https://docs.flutter.dev/deployment/android)
- [Android: assinatura e Play App Signing](https://developer.android.com/studio/publish/app-signing)
- [Android: bundletool e assinatura AAB](https://developer.android.com/tools/bundletool)
- [Versão e hash do bundletool](https://api.github.com/repos/google/bundletool/releases/tags/1.18.3)

## Primeira utilização, termos e privacidade

- Mostra os Termos da BETA e a Política de Privacidade antes de criar conta.
- A aceitação começa desmarcada, é guardada localmente com a versão e data
  e só volta a ser pedida quando muda a versão dos documentos.
- A contagem de ativações Android é uma opção separada, desativada por defeito.
- Sem aceitar uma nova edição, continua disponível a consulta/exportação dos
  dados anteriores e a gestão/eliminação de uma conta já existente.
- Termos e política podem ser consultados na entrada, na conta, em Direitos
  de autor e em Ajuda > Privacidade e preferências.
- A opção de contagem pode ser retirada dentro da app.

Os documentos têm uma única fonte em lib/documentos_legais.dart.
O comando tool/preparar_documentos_legais.dart gera:

- TERMOS_BETA_TESTER_V1.md e POLITICA_PRIVACIDADE.md, para consulta;
- web/termos.html e web/privacidade.html, páginas públicas sem autenticação.

Quando publicares novamente a Web, estas páginas acompanham a compilação:

    dart run tool/preparar_protecao.dart
    flutter pub get
    dart run tool/preparar_documentos_legais.dart
    dart run tool/preparar_contas.dart --web
    flutter analyze
    flutter test
    flutter build web
    firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json

Usa a configuração de Hosting já existente no projeto. Se ativaste App Check,
consulta a secção seguinte: a compilação Web também tem de levar as opções certas.
Depois de publicar, verifica /termos.html e /privacidade.html no teu domínio.

## Proteção do formulário e dos dados

O formulário deixa de aceitar envios anónimos. Requer conta e grava a mensagem
e a quota numa operação atómica. O servidor aplica:

- no mínimo um minuto entre mensagens;
- no máximo cinco mensagens por período de uma hora;
- identidade igual à conta autenticada;
- proibição de ler ou apagar mensagens de outra conta;
- proibição de apagar a quota para reiniciar o limite.

A hora é a do Firestore. Alterar a hora do telefone ou o código da interface
não remove estas regras. A repetição de um envio só é confirmada quando
o conteúdo e a conta coincidem com o documento já gravado.
Quem não consegue entrar pode copiar a mensagem e contactar por email.

Eliminar conta apaga primeiro as mensagens e registos de ativação associados
ao respetivo UID nesta edição; só depois elimina Authentication e inicia a
limpeza local já existente. Uma falha mantém a conta disponível para repetir.
O total histórico não é reiniciado. A quota técnica é conservada temporariamente
para prevenir abuso, conforme a política.

## Contador da V1

A primeira ativação autorizada e consentida do APK Android release é registada
em beta_instalacoes. O total desta edição fica em:

    beta_estatisticas/tester_v1/total

É um campo total do documento tester_v1, não uma subcoleção.
O contador anterior em beta_estatisticas/publica não é apagado nem reiniciado.
A V1 tem um identificador local próprio, por isso uma atualização da edição
anterior pode representar uma ativação da nova edição.

São guardados ID aleatório de instalação, UID técnico da conta que faz o
registo, data, versão, compilação, plataforma e edição. Não inclui IMEI ou
outros identificadores do hardware. Os registos são pseudónimos e a política
explica a ligação técnica à conta, para permitir a sua eliminação.

Só conta quando o utilizador escolhe participar. A Web, debug e instalações
nunca abertas/autenticadas não entram. Reinstalações ou cópias do sistema podem
alterar o resultado. É uma estimativa de adesão, não um inventário de aparelhos.
Falhas da contagem não impedem usar a garagem.

## App Check — preparação concluída, ativação pelo proprietário

Não atives a obrigatoriedade de App Check na consola antes de testar os clientes.
As novas regras de autenticação e quota já funcionam independentemente desta
ativação. App Check acrescenta uma verificação de cliente/dispositivo legítimo;
não substitui as regras, a autenticação nem os limites.

O comando de geração cria, se necessário:

    %USERPROFILE%\TriniSat_Privado\O_Meu_Pendura\app_check.json

Só admite duas opções públicas de compilação:

    {
      "PENDURA_APP_CHECK": false,
      "PENDURA_RECAPTCHA_SITE_KEY": ""
    }

Não coloques tokens de debug, palavras-passe, chaves privadas ou contas de
serviço nesse ficheiro. O script recusa campos adicionais e só transmite
as opções conhecidas à compilação.

Para ativar:

1. Regista a aplicação Android correta em Firebase > App Check > Apps,
   usando Play Integrity e a impressão digital SHA-256 do certificado de
   distribuição. Está na ficha JSON pública do APK. Configura a ligação
   ao projeto Google Cloud/Play Integrity indicada pela consola.
2. Para APK distribuído fora da Play Store, escolhe a configuração compatível
   com esse canal: não exigir PLAY_RECOGNIZED nem LICENSED e usar o nível
   Device integrity indicado pela documentação Firebase.
3. Regista também a aplicação Web com reCAPTCHA Enterprise e os domínios
   efetivos de utilização. A chave de site é pública.
4. Muda PENDURA_APP_CHECK para true no ficheiro privado. Gera novamente o APK
   com o mesmo comando e testa no telefone real.
5. Publica a Web atualizada com a configuração:

       flutter build web --dart-define=PENDURA_APP_CHECK=true --dart-define=PENDURA_RECAPTCHA_SITE_KEY=A_TUA_CHAVE_PUBLICA
       firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json

6. Confirma pedidos válidos nas métricas App Check, tanto do telefone como do
   navegador. Só então ativa enforcement para Cloud Firestore.

O código adiciona X-Firebase-AppCheck aos pedidos REST de acesso, apoio e
eliminação de dados. Em release Android usa Play Integrity; não inclui tokens
de depuração. A versão sem a opção de compilação não envia estes tokens.
Para desenvolvimento com enforcement, segue o fornecedor de debug oficial;
não publiques tokens de debug nem enfraqueças as regras para contornar erros.

Authentication pode ser avaliado numa fase posterior; não atives todos os
serviços de uma vez durante esta transição. O código preparado não significa
que a consola já tenha sido configurada nem que a atestação já tenha sido
validada no teu dispositivo. Não foram ativadas faturação ou serviços pagos.

## Desenvolvimento privado

O comando de geração guarda o código, recursos, testes, documentação e
configuração de construção em:

    %USERPROFILE%\TriniSat_Privado\O_Meu_Pendura\desenvolvimento\

Cada ZIP recebe data e hora UTC, um manifesto com a soma SHA-256 de cada
ficheiro e uma soma do próprio ZIP. Não substitui os arquivos anteriores.
No Windows a pasta recebe permissões para o utilizador atual, SYSTEM e
Administradores. No Linux é restrita a 0700. Isto é controlo de acesso local,
não uma promessa de cifragem do suporte.

Para guardar outra cópia sem gerar APK:

    dart run tool/guardar_desenvolvimento_privado.dart

São excluídos builds, APKs, caches, Git interno, ligações simbólicas, chaves
de assinatura, ficheiros .env e formatos conhecidos de credenciais privadas.
O keystore e key.properties mantêm-se nos locais privados originais: faz também
uma segunda cópia segura desses ficheiros e da pasta de símbolos. Nunca
substituas a assinatura por uma chave nova para atualizar a mesma aplicação.

O script acrescenta exclusões de ficheiros privados ao .gitignore existente.
Não cria repositório público, não configura remotos e não envia o código
para serviços Git. Se usares Git, mantém o repositório privado e revê os
ficheiros antes de qualquer publicação. Os arquivos de fontes têm de ficar
fora da pasta do projeto e de build/web.

Guarda uma segunda cópia num suporte ou serviço privado protegido. Quem
obtiver acesso à tua conta Windows ou privilégios de administrador pode
aceder a ficheiros locais; uma cópia protegida por cifragem reforça a proteção
em caso de perda do suporte.

## Conservação de dados — decisão de 90 dias

Foi escolhido conservar mensagens de apoio, registos individuais de ativação
e quotas técnicas até 90 dias após o encerramento efetivo da BETA.
As contas não são eliminadas em massa: mantêm-se até pedido do utilizador.

O processo de manutenção é privado e manual. A política não afirma que exista
um agendamento já instalado. O utilitário calcula o prazo pela configuração
atual do servidor; se o teste for prolongado, o prazo acompanha esse fecho.
Com fimExclusivo em 01/02/2027 00:00 UTC, a data limite é 02/05/2027 00:00 UTC.

Para preparar/rever a contagem:

    dart run tool/limpar_registos_beta.dart --verificar

Precisa do Google Cloud CLI no teu PC e de uma sessão própria do proprietário
com permissões no Firestore (gcloud auth login). Utiliza OAuth em memória;
não pede ficheiros de conta de serviço nem envia/grava tokens.
Os resultados apresentados são contagens, não mensagens ou emails dos testadores.

Depois de rever a contagem e após o fecho, para efetuar a limpeza:

    dart run tool/limpar_registos_beta.dart --aplicar

O modo --aplicar é a instrução explícita de eliminação. Antes do fecho é recusado.
Seleciona apenas BETATESTER_V1 e registos antigos identificados da BETA 0.2.1;
preserva documentos de outras edições, Authentication e garagens.
Usa precondições para evitar apagar uma versão diferente da que leu.
Remove identificadores residuais dos contadores selecionados e conserva o total.

É responsabilidade do proprietário concluir a manutenção até à data limite.
Se existir um caso concreto que exija conservação legal, faz uma revisão
individual antes da operação global e limita os dados conservados ao necessário.
Pedidos individuais podem ser tratados antes desse prazo. Mensagens antigas
sem UID e contactos por Gmail podem exigir pesquisa/eliminação manual separada.
O formulário Firestore deixa de aceitar novos registos depois do prazo;
o email de contacto continua disponível.

## Verificação desta entrega

- A alteração Windows tem dois casos de teste do adaptador: caminho separado
  do comando e falha de proteção sem continuar. A confirmação nativa das
  permissões Windows é executada no PC antes de guardar cada cópia privada.
  As 20 verificações de proteção passaram e a sintaxe do comando PowerShell
  foi validada. A execução nativa de icacls depende do Windows do PC.
- O diagnóstico de ficheiros foi verificado com uma falha real de leitura e
  com uma falha da ferramenta de proteção em pastas de teste isoladas.
  Identifica etapa, caminho e motivo sem mostrar o conteúdo do ficheiro nem
  gerar APK ou assinatura. A causa concreta no PC depende do erro reportado.
- Nesta atualização foram reexecutados 22 testes de proteção e consentimento,
  incluindo a invalidação da aceitação da edição anterior dos documentos.
  A análise dos documentos e armazenamento não apresentou problemas.
- Os testes de interface foram ajustados para a dimensão de 57,6, rodapé BETA,
  mensagem da contagem na conta e abertura das preferências. São executados
  no PC pelo comando de geração, com o motor Flutter.
- 19 testes das regras executados num emulador Firestore de demonstração.
- 87 testes nativos executados para os protocolos, consentimento, limpeza,
  assinatura/versão, cópias privadas, preparação de dependências e agendamento
  de notificações. Os adaptadores Firebase/armazenamento
  utilizaram doubles de plataforma; não foi simulada uma atestação real.
- Testes Flutter adicionados para primeira utilização, leitura dos documentos,
  recuperação sem aceitar, persistência da escolha e retirada da contagem.
- Os testes de navegação foram atualizados para listas com scroll e botões
  fora da área inicialmente visível. A sua execução Flutter fica no comando
  de geração no PC, juntamente com a restante suite.
- A análise dos módulos e ferramentas Dart sem Flutter foi executada.

O motor Flutter e o projeto Android completo não estão nesta entrega de
atualização. A análise completa, os testes de widgets e a compilação são
executados no teu PC pelo comando de geração. Depois testa o APK e o navegador,
incluindo criar/entrar/eliminar conta, enviar opinião, exportar dados e as
opções de privacidade. Se ativares App Check, testa-o também fisicamente.

Referências de implementação:

- https://firebase.google.com/docs/app-check/flutter/default-providers
- https://firebase.google.com/docs/app-check/android/play-integrity-provider
- https://firebase.google.com/support/privacy
- https://docs.flutter.dev/deployment/obfuscate
- https://www.cnpd.pt/cidadaos/direitos/direito-de-acesso-aos-dados/
- https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/icacls

## Propriedade e limites da proteção

A informação de autoria e as licenças de terceiros são conservadas.
Assinatura e ofuscação ajudam a identificar a distribuição e dificultam
alterações, mas não tornam impossível analisar ou modificar um APK.
Os limites de uma garagem local destinam-se ao uso normal da aplicação
oficial. A proteção da identidade comercial é um processo separado, que
Fernando está a tratar junto do INPI.
