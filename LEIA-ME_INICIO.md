# Ecrã de boas-vindas — O Meu Pendura

**Uma viatura no teste público:** consulta `LEIA-ME_LIMITE_TESTE_PUBLICO.md`
para aplicar o limite e o aviso e gerar uma nova compilação assinada.

**Correção do gerador Android:** se apareceu «Não encontrei o JDK», segue
`LEIA-ME_CORRECAO_JDK.md`. A deteção passa a consultar o Java indicado pelo Flutter.

**Teste público Android — BETA TEST 0.2.1:** começa por
`LEIA-ME_TESTE_PUBLICO_ANDROID.md`. Inclui o símbolo monocromático da
TriniSat na entrada, o logótipo completo nas informações legais e um comando
para gerar e verificar o APK de distribuição no teu PC.

**Diagnóstico das contas:** se o serviço continua indisponível depois de
preparar a configuração, segue `LEIA-ME_DIAGNOSTICO_CONTAS.md`.

**BETA TEST 0.2.1:** para preparar as contas e publicar online, segue
`LEIA-ME_PUBLICAR_WEB.md`.

**Atualização atual: Eliminar conta.** Para instalar esta entrega completa,
começa por `LEIA-ME_ELIMINAR_CONTA.md`.

**Atualização mais recente: guia prático e símbolo com telhado em toda a app.**
Para instalar esta entrega completa, começa por `LEIA-ME_GUIA.md`.
O guia para novos utilizadores está em `GUIA_UTILIZADOR.md` e dentro da app.

Para instalar em conjunto o novo ícone e o enquadramento no PC, segue
`LEIA-ME_ICONE.md`.

Para aplicar o enquadramento da app no PC, segue `LEIA-ME_PC.md`.

Para instalar o novo balão de ajuda e o formulário de opiniões/problemas,
segue primeiro `LEIA-ME_AJUDA.md`. Inclui a ativação do Firestore para receber
as mensagens.

Para ativar as novas contas opcionais e o modo convidado no projeto existente,
segue `LEIA-ME_CONTAS.md`.

Para instalar a versão atual deste ZIP, segue primeiro `LEIA-ME_FONTE.md`.

Esta atualização acrescenta um ecrã de entrada com cinco imagens à escolha:
citadino, desportivo, jipe, moto e trotinete elétrica.

Esta versão do ZIP usa `material_ui`. Se já tinhas o ecrã de entrada e as
fotografias a funcionar, segue apenas `LEIA-ME_FLUTTER_350.md` para atualizar.

## Instalar no projeto existente

1. Para a aplicação no VS Code com **Shift + F5**.
2. Extrai **todo o conteúdo** do ZIP para `G:\Projetos\o_meu_pendura`,
   substituindo os ficheiros. Inclui as pastas `assets`, `lib`, `test` e `tool`.
3. No terminal da pasta do projeto, executa:

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
flutter pub add material_ui
dart run tool/preparar_inicio.dart
flutter pub get
flutter test
```

O primeiro comando Dart regista `assets/inicio/` no `pubspec.yaml` e guarda uma
cópia do ficheiro anterior em `pubspec.yaml.antes_inicio`. Mantém as dependências
do teu projeto. Podes voltar a executá-lo: não duplica a configuração.

O pacote `material_ui` fornece os componentes gráficos nesta versão do projeto.
Este ZIP atualiza o projeto Flutter existente;
não substitui as pastas Android, iOS ou web.

## Experimentar

Inicia com **F5** e escolhe **Entrar**. Dentro da garagem, abre a
paleta **Personalizar aspeto**, escolhe a **Imagem de entrada** e confirma em
**Aplicar**. A imagem escolhida aparece na próxima abertura da aplicação.

A imagem fica guardada com o restante aspeto. Também podes alterá-la na paleta da
garagem. A opção **Mostrar ao abrir** permite saltar este ecrã nas próximas
aberturas. O cenário é uma preferência visual independente dos veículos guardados.

## Configuração manual, se o comando não reconhecer o teu ficheiro

No `pubspec.yaml`, encontra a secção `flutter:` que já existe. Acrescenta a pasta à
lista `assets:` dessa secção; se já houver outras imagens, mantém essas entradas.
Não cries uma segunda secção `flutter:` nem uma segunda lista `assets:`.

```yaml
flutter:
  uses-material-design: true
  assets:
    - assets/inicio/
```

Mantém quaisquer outras definições existentes e executa `flutter pub get`.

## Validação

O conjunto inclui os testes anteriores, testes do ecrã de entrada e testes da
configuração das imagens. O Flutter não está instalado no ambiente onde esta
atualização foi preparada, pelo que os testes têm de ser executados no teu PC.
