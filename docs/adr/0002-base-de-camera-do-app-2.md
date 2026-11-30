# ADR 0002 — Copiar a base de câmera da Fase 2 do App 2

- **Status:** aceito
- **Data:** 2026-11-29

## Contexto

A Fase 1 deste app usou a base de câmera antiga do App 2 (tradutor_visual). Essa base tinha 3 problemas:

- O Kotlin trocava a largura com a altura na rotação 90/270 e enviava só o tamanho "em pé".
- O app não acompanhava o giro do aparelho: o `targetRotation` dos use cases ficava o do primeiro vínculo.
- O `CameraController` tinha um só contador para o vínculo do preview e para a abertura da câmera.

A Fase 2 do App 2 (commit `45552e8`) corrigiu as coordenadas em todas as rotações. A decisão e as alternativas descartadas estão no `docs/adr/0002-coordenadas-no-dart.md` do `tradutor_visual`. Este ADR não repete essa explicação. Ele registra a cópia e o que muda aqui.

## Decisão

1. Copiar a base do App 2 sem mudar a regra:
   - Kotlin: `CameraController` (com `DisplayListener`, `InfoDoVinculo`, `AnalisadorDeCamera`, `usarLenteFrontal` e os contadores `vinculoAtual` e `abertura`) e `CameraPreviewFactory` (com o `scaleType` guardado na fábrica).
   - Pigeon: os campos crus no `FrameDeObjetosMsg`, o `ModoDeEscalaMsg`, `usarLenteFrontal` e `usarModoDeEscala`.
   - `_core`: `Ponto`, `RotacaoDaImagem`, `ModoDeEscala`, `LenteDaCamera`, `ControleDaCamera` e o `ConversorDeCoordenadas` com `paraFrame`, com os testes em tabela.
   - App: `PintorDeDepuracao`, `PainelDeDepuracao` e o campo `ferramentasDeDepuracao` do `Ambiente` (só no flavor `dev`).
2. Adaptar os nomes ao domínio deste app. A `Caixa` (2 cantos) fica no lugar do `Retangulo` (posição e tamanho), porque o IoU e o `Rect` do ML Kit usam os cantos. A `Caixa` foi para `coordenadas/geometria.dart`.
3. **Os 2 modos de análise.** O `AnalisadorComModos` e os 2 analisadores implementam o `AnalisadorDeCamera`.
   - O modo de objetos envia os fatos crus do frame, como o OCR do App 2.
   - O modo de códigos **não** muda de protocolo. A `LeituraDeCodigoMsg` não tem coordenadas, porque este modo não desenha caixas. A rotação e a lente não servem para nada no Dart. O `DetectorDeAparicao` compara o valor do código, então o giro do display não conta o mesmo código 2 vezes.
   - O `args['modo']` do `creationParams` continua. O modo muda antes de o preview novo vincular a câmera.
4. **A traseira é o padrão.** O Kotlin começa na traseira, e só o Dart troca a lente. A tela de objetos tem o botão de troca de lente, porque ele sai quase de graça com o `ControleDaCamera`. O Kotlin guarda a lente entre as telas. Por isso a tela de códigos pede a traseira e o `FILL_CENTER` ao abrir: a frontal costuma ter foco fixo e não lê códigos perto da lente. A tela de objetos manda a escolha dela de novo ao abrir.
5. **O rastreio entre frames.** Os "distintos" usam o `trackingId` do ML Kit. Este app **não** corrige a contagem na troca de rotação ou de lente. Ele só mede o risco: o `ContadorDeItens.quebrasDeRastreio` conta quantas vezes a rotação ou a lente mudou entre 2 frames seguidos. O painel de depuração mostra esse número.

## Alternativas descartadas

- **Manter o tamanho "em pé" no protocolo e só copiar o `DisplayListener`:** a conta da frontal e de 180° continuaria errada, e as 2 cópias (App 2 e App 4) ficariam diferentes.
- **Mudar a `LeituraDeCodigoMsg` para enviar os mesmos campos crus:** nenhum código Dart usaria esses campos. Uma fase futura que desenhar o contorno do código copia os campos do `FrameDeObjetosMsg`.
- **Corrigir o rastreio agora, por IoU no referencial do buffer bruto:** o buffer bruto não "pula" quando o display gira, então dá para ligar o ID novo ao ID antigo. Isso é o estudo de rastreio por IoU da Fase 4. Fazer agora misturaria a cópia com uma fase nova, sem um teste no aparelho que mostre o problema.
- **Deixar a lente fora deste app (só traseira):** o botão custa pouco com o `ControleDaCamera`, e a frontal ajuda a conferir o espelho na depuração.

## Consequências

- Os testes em tabela do `_core` cobrem as 4 rotações, com e sem espelho, nos 2 modos (`dart test`, sem aparelho).
- Limite conhecido do rastreio: depois de cada quebra, o ML Kit pode dar IDs novos aos mesmos objetos, e os distintos contam esses objetos de novo. Com `quebrasDeRastreio = 0`, a contagem não tem esse erro. Na troca de lente não há correção possível: a outra lente vê outra cena.
- Em `FILL_CENTER`, o detector vê objetos na área cortada. Eles entram na contagem "Agora", mas as caixas ficam fora da tela. O painel de depuração mostra quantos objetos ficaram fora da tela. Use o `FIT_CENTER` para ver tudo o que a análise vê.
- O `CameraController.kt` deste app e o do App 2 precisam ficar iguais. Uma correção numa cópia vale para a outra.
- Pré-requisito que continua valendo: o preview e a análise têm a mesma proporção (4:3).

## Fontes

- `tradutor_visual/docs/adr/0002-coordenadas-no-dart.md` (a decisão original e as alternativas).
- CameraX, rotação: https://developer.android.com/media/camera/camerax/orientation-rotation
- ML Kit Object Detection, `trackingId` no modo stream: https://developers.google.com/ml-kit/vision/object-detection/android
