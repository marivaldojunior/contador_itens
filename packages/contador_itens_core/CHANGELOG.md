## 0.3.0

- Base de câmera do App 2 (Fase 2): o `ConversorDeCoordenadas` cobre as rotações 0/90/180/270, o espelho da câmera frontal e os modos FILL_CENTER e FIT_CENTER. O `FrameDeDeteccoes` carrega o tamanho bruto, a rotação e a lente de cada frame. O `ContadorDeItens` conta as quebras de rastreio (troca de rotação ou de lente). Novos tipos: `Ponto`, `RotacaoDaImagem`, `ModoDeEscala`, `LenteDaCamera` e `ControleDaCamera`. A `Caixa` foi para `coordenadas/geometria.dart`.

## 0.2.0

- Fase 1 — Linha de base: contagem com o Object Detection do ML Kit (no frame, máximo e itens distintos por ID de rastreio).

## 0.1.0

- Fase 0: estrutura inicial.
