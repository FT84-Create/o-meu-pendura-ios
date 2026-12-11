# Cópia de segurança e restauro

Para instalar a versão atual deste ZIP, segue primeiro `LEIA-ME_FONTE.md`.

Esta atualização acrescenta um botão **Cópia de segurança** no topo da garagem,
ao lado da personalização do aspeto.

## Atualizar o projeto que já tem fotografias e histórico

1. Para a app com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai todo o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
3. No terminal do projeto, executa um comando de cada vez:

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
flutter pub add crypto:^3.0.8
flutter analyze
flutter test
```

4. Inicia com **F5**.

Não é necessário repetir os comandos de preparação das imagens, fotografias
ou modelos OCR. Mantém `pdfrx` na versão exata **2.6.6**, sem `^`.
Se ainda não tinhas o histórico instalado, segue também `LEIA-ME_HISTORICO.md`.

## Exportar

Abre **Cópia de segurança > Exportar cópia de segurança**. O ficheiro tem um nome
como `o_meu_pendura_2026-11-21_120000.pendura.json`.

Inclui todos os veículos, tipos, matrículas, identificações opcionais, datas do
seguro e da inspeção, fotografias, intervenções, valores em cêntimos, texto lido
das faturas e os documentos originais associados. Os ficheiros partilhados por
vários registos são incluídos uma única vez.

No Chrome, a mensagem **Transferência da cópia iniciada** indica que o ficheiro
foi enviado para o navegador. Confirma-o na pasta de transferências ou no destino
escolhido pelo navegador. A app não consegue confirmar a conclusão da gravação no
disco. Foi corrigida a mensagem indevida de cancelamento que podia aparecer
apesar de o ficheiro ter sido descarregado corretamente.
No telemóvel, utiliza o local disponibilizado pelo seletor do sistema. A app
distingue a gravação confirmada de um cancelamento. Cancelar não altera a garagem.

Se faltar uma fotografia ou fatura referenciada, a exportação apresenta uma
mensagem e não produz uma cópia incompleta. Corrige a referência em causa antes
de repetir. A cópia abrange os registos confirmados; não inclui formulários por
guardar nem seleções de fotografias interrompidas.

## Restaurar ou transferir para outro dispositivo

1. Guarda primeiro uma cópia da garagem que pretendes conservar.
2. Abre **Escolher cópia** e seleciona o ficheiro `.pendura.json`.
3. Confirma a data, os veículos e os números de intervenções, fotografias e
   documentos apresentados na pré-visualização.
4. Escolhe **Restaurar esta cópia**. Lê a confirmação de substituição.
5. Confirma em **Substituir e restaurar** para aplicar a cópia inteira.

Selecionar um ficheiro não modifica a garagem. O restauro substitui a garagem
atual; não junta listas de veículos. Uma cópia vazia tem uma indicação explícita
antes de esvaziar a garagem.

Se a garagem atual não conseguir abrir, o botão de cópias continua disponível
para permitir o restauro. A exportação fica indisponível até recuperar a garagem,
para não produzir uma cópia vazia por engano.

A mesma cópia pode ser usada noutro dispositivo com esta versão da app. As
preferências de aspeto, o nome personalizado da garagem e o cenário de entrada
mantêm a configuração do dispositivo de destino.

## Integridade e gravação

O ficheiro contém uma soma SHA-256 do conteúdo, para detetar alterações
acidentais. A app valida o formato e a versão, os dados dos veículos e
intervenções, as referências dos ficheiros, os tamanhos e os tipos dos documentos.
Uma cópia inválida é recusada antes de escrever no armazenamento.

Os ficheiros restaurados recebem novos identificadores. A lista completa dos
veículos só é gravada depois de todos os ficheiros estarem preparados. Se uma
gravação falhar antes da confirmação da lista, as cópias novas são removidas e
os registos e ficheiros atuais são mantidos. A limpeza dos ficheiros antigos
ocorre depois da gravação bem-sucedida.

Se a app for interrompida durante a preparação ou uma limpeza falhar, podem ficar
ficheiros locais sem referência; isso não elimina os ficheiros da garagem atual.

Limites desta primeira versão: ficheiro de cópia até **50 MB**, fotografias e
documentos até **32 MB** no total, até **500 veículos** e **10 000 intervenções**.
Mantêm-se os limites individuais das fotografias (512 KB) e dos documentos
(10 MB). A cópia não é encriptada nem protegida por palavra-passe: guarda-a num
local de confiança. A exportação não configura sincronização automática.

## Verificar

Foi corrigida uma espera nos testes de interface que podia parar na mensagem
"Só elimina os ficheiros antigos depois de confirmar o restauro". Esses testes
usam agora o mesmo codificador dentro do ambiente de testes; a app mantém a
exportação em segundo plano. A validação de integridade e dos dados é a mesma.
Se tinhas os testes parados, interrompe com **Ctrl + C**, atualiza os ficheiros e
executa primeiro:

```powershell
flutter test test/copias_seguranca_page_test.dart
flutter test
flutter analyze
```

O ZIP inclui testes do formato, integridade, ficheiros em falta, referências,
restauro completo, cancelamento, substituição, cópias vazias e falhas de gravação
com recuperação. Os testes Flutter e a análise têm de correr no teu PC.

Para o teste manual, exporta a garagem, confirma que o ficheiro existe e volta
a selecioná-lo. Confirma primeiro a pré-visualização. Depois do restauro,
reinicia a app e verifica uma fotografia e uma fatura no histórico. Mantém a
cópia exportada até terminares estes passos.

Android e iOS precisam de verificação do seletor e do restauro nos dispositivos.
Não são necessárias novas permissões gerais de acesso aos ficheiros.

Referências dos pacotes utilizados:
https://pub.dev/packages/file_picker/versions/13.4.0
https://pub.dev/packages/crypto/versions/3.0.8
