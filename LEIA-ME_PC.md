# Enquadramento da app no PC

Este ZIP inclui também o ícone de instalação. Para aplicar as duas alterações
em conjunto, segue `LEIA-ME_ICONE.md`.

A aplicação passa a ter uma largura máxima de **1120 píxeis lógicos**. Quando a
janela é maior, a app fica centrada, com um fundo discreto e uma sombra nas
laterais. O início, a garagem, a barra superior, os botões, a ajuda e as páginas
abertas usam o mesmo enquadramento.

Em janelas mais pequenas e no telemóvel, a app continua a usar toda a largura
disponível. A altura acompanha a janela e os ecrãs mantêm a sua deslocação
vertical. A ampliação do texto e as áreas reservadas ao teclado são mantidas.

Ao redimensionar a janela, a navegação e os formulários abertos mantêm o estado.
A largura comunicada aos ecrãs corresponde à área real da app, para os diálogos
e menus ficarem posicionados dentro do enquadramento.

A vista mais ampla de gestão de frotas PRO fica para uma fase posterior, como
combinado. Esta revisão não acrescenta limites, preços ou pagamentos.

## Aplicar à versão que já tens a funcionar

Pára a app com **Shift + F5**. Copia apenas estes ficheiros do ZIP para as mesmas
pastas no teu projeto `G:\Projetos\o_meu_pendura`:

- `lib/main.dart`
- `lib/enquadramento_app.dart`
- `test/enquadramento_app_test.dart`

Os dois últimos são novos. Não são necessárias dependências adicionais nem
alterações na configuração Firebase. Ao copiar apenas estes ficheiros, manténs
a ligação às opções Web/Android que já configuraste.

Se optares por substituir todo o conteúdo do ZIP, volta a executar
`dart run tool/preparar_contas.dart` antes de iniciar a app, para repor a ligação
às opções reais do teu projeto.

Depois executa:

```powershell
flutter analyze
flutter test
```

Abre com F5 no Chrome e experimenta maximizar e reduzir a janela. Confirma o
início, a garagem, o balão de ajuda e o formulário de adicionar veículo. Verifica
também a opção de texto aumentado e os temas claro/escuro.

## Publicar depois de testar

```powershell
flutter build web
firebase.cmd deploy --only hosting --project o-meu-pendura --config firebase.hosting.json
```

Para incluir a revisão num novo APK de teste:

```powershell
flutter build apk --debug
```

## Validação

Incluem-se testes de navegação com janela de 1920 px, redimensionamento para
390/1000/1920 px conservando o rascunho e posição dos diálogos. Foram verificadas
a sintaxe Dart e as importações locais. Os novos testes Flutter ainda não foram
executados neste ambiente; corre `flutter analyze` e `flutter test` no teu PC.
