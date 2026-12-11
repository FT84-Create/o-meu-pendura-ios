# Teste público: limite de uma viatura — BETA TEST 0.2.1

Esta revisão aplica o limite de uma viatura por garagem de conta, e apresenta na entrada, na garagem e nas informações o aviso:

> Esta versão é um teste público e permite adicionar apenas 1 veículo.
> Na versão final haverá a possibilidade de adicionar mais veículos,
> consoante o plano.

## Aplicar

Extrai o ZIP completo para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
Para gerar o APK atualizado, executa:

```powershell
dart run tool/criar_apk_beta.dart
```

O comando reutiliza a assinatura privada existente e incrementa a compilação.
Se a última compilação aprovada foi a 2, o próximo APK será a compilação 3.
O APK já criado anteriormente não recebe alterações só por atualizares o projeto.

Para atualizar também o site, volta a compilar e publicar a Web como descrito
em `LEIA-ME_PUBLICAR_WEB.md`.

## Comportamento

- A primeira viatura pode ser adicionada normalmente.
- Tentar acrescentar outra apresenta o limite e a informação sobre a versão final.
- Editar e remover a viatura continuam disponíveis.
- O restauro de uma cópia com várias viaturas é recusado antes de gravar ficheiros
  ou substituir a garagem. A cópia original continua intacta.
- A transferência da garagem de convidado para uma conta respeita o mesmo limite.
- As viaturas de garagens anteriores são conservadas. Podem continuar a ser
  consultadas, editadas, removidas e exportadas; a garagem não pode aumentar.
- A exportação não elimina nem omite viaturas antigas, para permitir recuperar
  os dados numa versão futura.

O limite é configurado na interface e nos serviços de restauro usados pela app.
O formato de armazenamento e de cópias continua a ler garagens antigas. Os
testes das funcionalidades para garagens maiores podem configurar explicitamente
o modo sem limite; a app arranca por omissão com o limite de uma viatura.

## Validade da BETA

A BETA exige conta e confirmação online para alterar dados. Está prevista
até 31 de janeiro de 2027, inclusive; a configuração Firebase permite suspender
ou prolongar o teste. Após o fecho permite consulta, exportação e eliminação
de conta, sem apagar os dados automaticamente. A recuperação de dados de
convidado é apenas para consulta/exportação; numa conta vazia e com acesso
ativo pode selecionar-se um veículo para copiar, preservando os originais.

Antes de compilar, segue `LEIA-ME_BETA_ACESSO.md` para publicar as regras e
criar a configuração. O APK antigo não recebe estas restrições retroativamente.

## Validação

Foram acrescentados testes do limite, da adição do primeiro veículo, da recusa
do segundo, do aviso e do bloqueio de restauros/transferências com várias viaturas.
As regras de crescimento foram verificadas em Dart. Os testes Flutter completos
e a compilação serão executados no teu PC pelo comando de geração.
