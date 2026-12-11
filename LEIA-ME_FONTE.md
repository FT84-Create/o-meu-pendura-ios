# Manrope em toda a aplicação

Esta atualização aplica a fonte Manrope à app nos temas claro e escuro:

| Elemento | Peso |
| --- | --- |
| Frase principal das boas-vindas | 700 — negrito |
| Títulos e nomes dos veículos | 600 — seminegrito |
| Textos e descrições | 400 — normal |
| Botões | 600 — seminegrito |

Inclui também o peso 500, utilizado por alguns componentes do sistema. Os quatro
ficheiros TTF estão no projeto, com os pesos corretos. A fonte funciona sem
descarregamentos em tempo de execução. A opção de texto aumentado continua
disponível.

## Atualizar o projeto existente

1. Para a app com **Shift + F5** e guarda os ficheiros abertos.
2. Extrai todo o ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
   Inclui as pastas `lib`, `test`, `tool` e `assets`.
3. No terminal da pasta do projeto, executa um comando de cada vez:

```powershell
Set-Location "G:\Projetos\o_meu_pendura"
dart run tool/preparar_fonte.dart
flutter pub get
flutter analyze
flutter test
```

4. Abre com **F5**. A fonte aparece nas boas-vindas, na garagem, nos formulários,
   nas intervenções e nos botões.

O comando regista a família e a licença no `pubspec.yaml` e guarda uma cópia em
`pubspec.yaml.antes_fonte`. Mantém as imagens, modelos OCR, dependências e outras
famílias de fontes já existentes. Pode ser repetido sem duplicar as entradas.
Não acrescenta pacotes. Mantém `pdfrx` na versão exata **2.6.6**, sem `^`.

Se ainda não tinhas o histórico e as cópias instalados, segue também
`LEIA-ME_HISTORICO.md` e `LEIA-ME_COPIAS_SEGURANCA.md` para essas funcionalidades.

## Confirmar o resultado

Verifica o título das boas-vindas, um cartão com fotografia e um formulário.
Experimenta os temas claro e escuro e a opção de texto aumentado. Os tamanhos
e a ampliação do texto continuam a ser determinados pelo tema da app.

## Configuração manual

Se o comando recusar o formato do YAML, mantém o conteúdo atual e acrescenta
esta entrada à lista `assets:` existente dentro de `flutter:`:

```yaml
    - assets/fonts/manrope/OFL.txt
```

Acrescenta esta família à lista `fonts:` existente. Se ainda não existir uma
lista `fonts:`, acrescenta o bloco inteiro dentro de `flutter:`:

```yaml
  fonts:
    - family: Manrope
      fonts:
        - asset: assets/fonts/manrope/Manrope-Regular.ttf
          weight: 400
        - asset: assets/fonts/manrope/Manrope-Medium.ttf
          weight: 500
        - asset: assets/fonts/manrope/Manrope-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/manrope/Manrope-Bold.ttf
          weight: 700
```

Depois executa `flutter pub get` e reinicia a app.

## Origem e licença

Ficheiros estáticos obtidos da API oficial do Google Fonts, sem alterações:
https://fonts.googleapis.com/css?family=Manrope:400,500,600,700&display=swap

Projeto da fonte: https://github.com/googlefonts/manrope
Página da família: https://fonts.google.com/specimen/Manrope

A licença SIL Open Font License 1.1 e os avisos de autoria acompanham os
ficheiros em `assets/fonts/manrope/OFL.txt`. A licença é incluída também na
aplicação e registada no catálogo de licenças do Flutter.

Os testes de configuração e os testes de aspeto estão incluídos. A análise e os
testes Flutter completos têm de ser executados no teu PC.
