# Estrelas e realce dos cartões

Esta atualização acrescenta dois efeitos discretos:

- As estrelas do céu das boas-vindas cintilam lentamente, em ritmos diferentes.
  A posição acompanha o corte da fotografia em cada tamanho de ecrã.
- Os cartões ganham contorno na cor escolhida, sombra e um ligeiro aumento
  ao passar o rato ou ao focar as opções com o teclado. Ao tocar, fazem um
  pequeno movimento de pressão e recuperam o tamanho ao largar.

A fotografia continua a preencher o cartão. Os botões, menus e textos
selecionáveis mantêm as suas funções. Os efeitos respeitam a preferência do
sistema para desativar/reduzir animações: o céu fica estático e o realce do
cartão aparece sem movimento. O relógio das estrelas para em segundo plano,
fora de vista e quando se entra na garagem.

## Aplicar no projeto existente

1. Para a execução no VS Code com **Shift + F5**.
2. Extrai este ZIP para `G:\Projetos\o_meu_pendura`, substituindo os ficheiros.
   Não apagues os restantes ficheiros do teu projeto.
3. No terminal dessa pasta, executa:

```powershell
flutter analyze
flutter test
```

4. Executa a app com **F5**. Não é necessário instalar pacotes novos nem
   executar novamente os scripts de preparação.
5. Observa o céu durante alguns segundos. Na garagem, passa o rato pelos
   cartões e experimenta o menu de opções. Num telemóvel, experimenta tocar.

As estrelas só aparecem na parte do céu que fica visível no corte da imagem.
Numa janela muito larga, o céu pode ficar quase todo fora da imagem.

## Verificação

Os testes de navegação das boas-vindas ativam a preferência de reduzir
animações, para não ficarem à espera de uma animação contínua terminar.
`test/dinamismo_test.dart` verifica separadamente a pausa e o retomar do céu,
a entrada por toque, as interações dos cartões, o teclado e a redução de
animações. Os testes de fotografias continuam a verificar o tamanho do cartão,
o preenchimento da imagem e o contraste do menu nos dois temas.

Esta alteração não modifica os dados guardados nem o formato das cópias.
