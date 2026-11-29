# Treino do modelo (Fases 2 e 3)

Esta pasta guarda o pipeline de treino e exportação do detector. Ela não entra no app.

## Passos planejados

1. Tire fotos dos itens em situações reais (luz, ângulo, distância diferentes).
2. Anote as caixas (por exemplo, com Roboflow ou CVAT).
3. Separe os dados em treino, validação e teste.
4. Treine um YOLO pequeno.
5. Exporte para TFLite em FP32 e em INT8.
6. Meça a precisão dos dois modelos no conjunto de teste.
7. Copie o modelo escolhido para o app.

## Regras

- Não versione datasets nem pesos `.pt` (veja o `.gitignore`).
- Registre a origem das fotos e a licença de cada dataset público.
- Registre as métricas de cada modelo exportado num arquivo `ml/resultados.md`.
