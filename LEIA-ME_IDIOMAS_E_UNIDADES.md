# O Meu Pendura — BETA TESTER V1 · PT / EN / ES

Atualização de 2 de dezembro de 2026, baseada no código da BETA APK testada. Inclui as ferramentas existentes para criar APK e AAB. O nome da app continua a ser **O Meu Pendura**, apresentado pela **TriniSat Solutions**.

## Instalar esta atualização no projeto

Extrai o conteúdo sobre o projeto existente em `G:\Projetos\o_meu_pendura`, como nas atualizações anteriores. Este ZIP contém a atualização de código e recursos; não substitui o projeto Flutter nativo, o teu `pubspec.yaml`, a configuração Firebase nem a chave de assinatura privada.

Para validar e criar o APK no PowerShell, na pasta do projeto:

```powershell
dart run tool/criar_apk_beta.dart
```

Para criar o AAB destinado à Google Play:

```powershell
dart run tool/criar_aab_beta.dart
```

Os scripts mantêm as verificações de análise e testes antes da compilação e reutilizam a configuração de assinatura existente.

## Idiomas

- Português de Portugal, inglês do Reino Unido e espanhol de Espanha.
- O botão de idioma está na primeira apresentação dos termos e no ecrã de entrada. Pode ser usado antes de criar conta.
- Na garagem: **Personalizar aspeto** → **Idioma da app** → **Aplicar**.
- A escolha fica guardada neste dispositivo/navegador e mantém-se ao reiniciar.
- Nomes, matrículas, notas, descrições introduzidas, documentos e texto original reconhecido nas faturas mantêm o conteúdo do utilizador.
- Os documentos legais da app, as páginas HTML e os relatórios acompanham o idioma selecionado.

## Unidades

Na garagem: **Personalizar aspeto** → **Unidades de distância e consumo** → **Aplicar**. A escolha é independente do idioma.

| Perfil | Distância e odómetro | Consumo de combustível | Quantidade abastecida | Consumo elétrico |
| --- | --- | --- | --- | --- |
| Métrico | km | L/100 km | litros | kWh/100 km |
| Reino Unido | mi | MPG (UK), galão imperial | litros | kWh/100 mi |

As horas de utilização e os consumos por hora mantêm-se em h, L/h ou kWh/h. Os valores monetários continuam em euros; não há conversão cambial.

Os dados antigos continuam em quilómetros no armazenamento. Escolher milhas converte a apresentação e a introdução das leituras, preservando o histórico. As novas leituras em milhas são guardadas com precisão até seis casas decimais em km. Guardar um formulário sem editar a leitura conserva o valor original, evitando acumular arredondamentos. As médias são calculadas pelos totais dos ciclos antes de serem apresentadas em MPG.

As cópias antigas podem ser lidas nesta atualização. Para restaurar cópias com novas leituras fracionárias noutro dispositivo, usa também esta atualização nesse dispositivo. Uma versão antiga pode não reconhecer essas leituras.

A leitura automática só converte milhas quando o documento indica explicitamente a unidade. Confirma sempre as sugestões da fatura. Os recursos de OCR existentes continuam a ser os do projeto; não foi acrescentado um motor OCR espanhol.

## Serviços e regras da BETA

A pesquisa de centros de inspeção e os recalls da ACAP continuam identificados como serviços de Portugal. Não foram criadas regras de MOT britânicas nem integrações de ITV espanholas.

Mantêm-se o limite de uma viatura, a conta obrigatória na BETA pública, a confirmação online, o fecho previsto em 31/01/2027 e o acesso posterior de consulta/exportação e eliminação da conta. A contagem opcional e as regras de retenção mantêm-se. Esta atualização não ativa compras nem publicidade.

## Manter as traduções

Os catálogos editáveis são `lib/l10n/app_pt.arb`, `app_en.arb` e `app_es.arb`. Depois de os editar:

```powershell
dart run tool/gerar_idiomas.dart
```

O gerador verifica a presença dos textos e a conservação dos argumentos de substituição. O ficheiro Dart gerado já está incluído neste ZIP e a tradução não depende de um serviço externo durante a utilização da app.

As versões HTML traduzidas estão em `web/en/` e `web/es/`; as versões Markdown estão em `docs/en/` e `docs/es/`. O comando habitual `dart run tool/preparar_documentos_legais.dart` atualiza os três idiomas.

## Verificações desta atualização

Foram executados a análise estática com as APIs de Flutter e os testes dos modelos, conversões, PDFs e ferramentas de compilação. Também passaram as verificações de acesso BETA e de proteção V1. Foram gerados e extraídos relatórios PDF em inglês com milhas/MPG e em espanhol com km/L/100 km para conferir os valores e os nomes introduzidos pelo utilizador.

Este ambiente não dispõe do motor de testes de widgets nem da tua configuração Android privada. Os testes completos de Flutter e a criação/assinatura de APK/AAB devem ser executados no teu projeto pelos comandos acima. Estão incluídos testes de widgets para a seleção persistente do idioma e o ecrã pequeno.

Sugestão de teste no telemóvel: mudar PT → EN → ES, reiniciar, mudar km → mi → km e confirmar uma leitura e uma manutenção existentes; criar um abastecimento em litros; verificar o MPG; exportar um relatório e uma cópia; testar entrada e eliminação com uma conta de teste.
