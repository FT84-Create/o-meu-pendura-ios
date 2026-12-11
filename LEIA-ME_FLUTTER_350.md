# Atualização para Flutter 3.50

Para instalar a versão atual deste ZIP, segue primeiro `LEIA-ME_FONTE.md`.

O Flutter 3.50 apresenta avisos quando o projeto usa os antigos componentes
de `package:flutter/material.dart`. Os componentes passam a ser fornecidos pelo
pacote oficial `material_ui`.

## Aplicar esta atualização

1. No VS Code, para a aplicação com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai o conteúdo deste ZIP para `G:\Projetos\o_meu_pendura`, substituindo os
   ficheiros existentes. Mantém as pastas `lib`, `test`, `tool` e `assets` na raiz
   do projeto, sem criar uma pasta adicional entre elas e o projeto.
3. No terminal da pasta do projeto, executa os comandos abaixo, um de cada vez:

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
flutter pub add material_ui
flutter analyze
flutter test
```

O primeiro comando Flutter instala o pacote e obtém as dependências.
Não é necessário repetir a preparação das imagens ou das fotografias se já
estavam a funcionar.

4. Inicia com **F5**. Confirma a entrada na garagem, a abertura do calendário
   em português, os menus dos veículos e a personalização do aspeto.

## O que foi adaptado

- As importações da app e dos testes passam a usar
  `package:material_ui/material_ui.dart`.
- As traduções continuam configuradas para português de Portugal, através de
  `GlobalMaterialLocalizations.delegates` do novo pacote.
- Os testes procuram os botões com dicas de texto pelo `Tooltip` do novo pacote.
  Os 108 testes existentes mantêm-se no conjunto.

O ZIP atualiza o projeto Flutter existente. O `pubspec.yaml`, o ficheiro de
dependências e as pastas nativas são mantidos no teu computador.

## Verificação

As importações e a integridade do ZIP foram verificadas ao preparar esta versão.
O Flutter não está instalado no ambiente de preparação, pelo que
`flutter analyze` e `flutter test` têm de ser executados no teu PC.

Se o VS Code continuar a mostrar avisos já corrigidos depois de instalar o
pacote, abre a paleta com **Ctrl + Shift + P** e executa
**Dart: Restart Analysis Server**. Se surgirem outros avisos ou erros, copia o
resultado do `flutter analyze` para podermos corrigir a mensagem concreta.

Referência oficial:
https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui
