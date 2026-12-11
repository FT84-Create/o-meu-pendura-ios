# Ficha de cada veículo

## Atualizar o projeto

1. Para a app com `q` no terminal onde está a correr, ou Shift+F5 se a iniciaste pelo VS Code.
2. Extrai o conteúdo do ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros com o mesmo nome.
3. No terminal do projeto, executa um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

Não são necessárias novas dependências.

## Abrir e usar a ficha

Toca no nome, no corpo ou na indicação **Ver ficha** de um cartão na garagem.

A ficha reúne:

- Fotografia, nome, matrícula ou registo e tipo de veículo.
- VIN, número de chassis ou outra identificação, quando estiver preenchida.
- Últimos quilómetros e/ou horas registados e acesso à atualização da leitura.
- Datas de seguro e inspeção, com contagem dos dias restantes.
- Acesso ao plano de manutenção, histórico de intervenções, despesas e pasta de documentos.
- Destaque das manutenções com maior prioridade.
- Calendário, consulta de recalls e centros de inspeção para os tipos de veículo aplicáveis.

O botão do lápis permite editar os dados do veículo. O botão da fotografia permite adicionar, substituir ou remover a imagem através do editor existente.

Os menus dos cartões continuam disponíveis como atalhos. Ao usá-los, a ação escolhida abre diretamente, sem abrir a ficha.

## Resumos e gravações

Ao regressar de uma edição ou de outra página, a ficha recebe os dados atuais do veículo. A garagem, as notificações e as cópias de segurança continuam a usar a mesma gravação existente.

O resumo de despesas mostra o ano atual e soma os valores registados no histórico às despesas adicionais. Intervenções sem valor ficam assinaladas e não são tratadas como gratuitas. Para outros períodos, abre o ecrã de despesas.

As manutenções usam as mesmas regras e antecedências do plano existente. Quilómetros e horas dependem das leituras introduzidas pelo utilizador.

## Teste no PC

1. Abre a ficha de dois veículos diferentes e confirma os respetivos dados.
2. Atualiza a leitura e confirma o novo valor na ficha e no cartão da garagem.
3. Edita o nome ou a fotografia e confirma o cabeçalho ao regressar.
4. Acrescenta uma intervenção com um valor e verifica o resumo de despesas do mesmo ano.
5. Acrescenta um documento e confirma o contador da pasta na ficha.
6. Conclui uma manutenção de demonstração e confirma o plano e o histórico.
7. Redimensiona a janela para uma largura semelhante à de um telemóvel e testa também o tema claro/escuro e o texto maior.

Quando tiveres o OPPO disponível, repete estes passos no telemóvel.
