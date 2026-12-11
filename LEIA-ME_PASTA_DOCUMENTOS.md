# Pasta de documentos por veículo

## Atualizar o projeto

1. Para a app no terminal onde corre o Flutter, premindo `q`. Se a iniciaste com F5 no VS Code, usa Shift+F5.
2. Extrai o conteúdo deste ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros com o mesmo nome. Mantém os restantes ficheiros do projeto.
3. No terminal, dentro da pasta do projeto, executa um comando de cada vez:

```powershell
flutter pub get
flutter analyze
flutter test
flutter run -d chrome --web-port 5050
```

Não são necessárias novas dependências. Mantém a versão de `pdfrx` já instalada no projeto.

## Usar a pasta

No cartão do veículo, abre **⋮ → Pasta de documentos → Adicionar documento**.

- Escolhe um ficheiro PDF, JPG ou PNG com até 10 MB.
- Define um nome e uma categoria: Seguro, Inspeção, Documento do veículo ou Outros.
- Podes indicar a validade e observações.
- Guarda para copiar o ficheiro para o armazenamento local da app.

A pasta permite filtrar por categoria, abrir os ficheiros, editar os dados, substituir o ficheiro e eliminar um documento após confirmação. As fotografias podem ser ampliadas.

A validade fica visível na pasta e é assinalada quando termina. Os avisos de seguro, inspeção e manutenção continuam a usar as datas e preferências configuradas nessas funcionalidades; a validade dos documentos não cria novos agendamentos.

## Cópias de segurança

Os documentos da pasta são incluídos na exportação e no restauro. O limite global existente da cópia mantém-se: 32 MB de fotografias/documentos e 50 MB para o ficheiro de cópia.

Garagens e cópias antigas continuam a abrir; os veículos sem esta informação começam com uma pasta vazia. Cópias que incluam a nova pasta devem ser restauradas com esta versão ou posterior.

Os ficheiros anteriores só são removidos depois de guardar a alteração. Se um ficheiro também estiver associado a uma intervenção, conserva-se enquanto tiver essa referência.

## Teste no PC

1. Adiciona uma apólice PDF e uma fotografia de um comprovativo de inspeção.
2. Abre os dois documentos, filtra a categoria e edita o nome de um deles.
3. Fecha e volta a abrir a app no mesmo endereço e porta; confirma que ficaram guardados.
4. Cria uma cópia de segurança e confirma os documentos na pré-visualização do restauro.
5. Testa a substituição e a eliminação de um documento de demonstração.

Os ficheiros são guardados no dispositivo; no Chrome ficam associados ao perfil do navegador e ao endereço da app. Quando puderes, repete a verificação no OPPO.
