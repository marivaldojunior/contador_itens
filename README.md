# Contador de itens com modelo próprio

App 4 do plano de estudos de Flutter com visão computacional e IA. O app conta caixas numa prateleira, garrafas num engradado ou peças numa bandeja, com um detector treinado por você. O experimento central responde a uma pergunta de arquitetura: a inferência deve rodar no Dart ou no Kotlin?

**Fase atual:** Fase 1 — Linha de base: contagem com o Object Detection do ML Kit (no frame, máximo e itens distintos por ID de rastreio). Extra: contagem cega por código de barras e QR Code, para auditoria, e caixas alinhadas em todas as rotações (base de câmera do App 2).

**Próximo passo:** Fase 2 — Dataset e treino: fotos próprias, anotação e treino de um YOLO pequeno (pasta `ml/`).

Módulos do `scanner-vc-ia-rfid` estudados neste app: `vision-objects`, `vision-labels`.

## Arquitetura

```
contador_itens/
├── app/                                 # Flutter: UI, estado (Riverpod), adaptadores
├── packages/
│   ├── contador_itens_core/          # Dart puro: domínio, regras, interfaces, fakes
│   └── contador_itens_native/        # Plugin Android: Kotlin + ponte Pigeon
│       └── pigeons/plataforma_api.dart  # Contrato da ponte (fonte do código gerado)
├── ml/                                 # Treino e exportação do modelo (Python)
├── docs/adr/                            # Decisões técnicas
└── pubspec.yaml                         # Pub workspace + scripts do Melos
```

| Dart (Flutter) | Kotlin (plugin) |
| --- | --- |
| NMS, tracking e contagem | Preview e análise com CameraX |
| Opção A: `camera` + `tflite_flutter` num `Isolate` | Opção B: LiteRT no plugin |
| Overlay das caixas detectadas | Conversão YUV → RGB nativa (opção B) |
| Tela de benchmark (FPS, latência) | — |

## Requisitos

- Flutter 3.50 (Dart 3.14) ou mais novo.
- JDK 17 ou mais novo.
- Um aparelho Android físico.

## Como rodar

1. Instale as dependências na raiz do monorepo:

   ```powershell
   flutter pub get
   ```

2. Conecte o aparelho Android com a depuração USB ligada.

3. Rode o app no flavor dev:

   ```powershell
   cd app; flutter run --flavor dev
   ```

## Comandos

| Comando | O que faz |
| --- | --- |
| `dart run melos run analyze` | Análise estática em todos os pacotes. |
| `dart run melos run test` | Todos os testes. |
| `dart run melos run pigeon` | Gera de novo o código da ponte depois de mudar `pigeons/plataforma_api.dart`. |
| `flutter run --flavor prod --release` | Roda o flavor prod (rode dentro de `app/`). |

## Flavors

| Flavor | Nome no aparelho | Diferenças |
| --- | --- | --- |
| `dev` | Contador DEV | Faixa "DEV" e ferramentas de depuração. Flavor padrão. |
| `prod` | Contador de itens | Sem ferramentas de depuração. |

O release ainda assina com a chave de debug. Configure uma chave de release antes de publicar.

## Contagem por código (auditoria)

Além da contagem por objetos (ML Kit Object Detection), o app faz uma **contagem cega** por código de barras e QR Code, para simular uma auditoria de estoque.

| Parte | O que faz |
| --- | --- |
| `AnalisadorDeCodigos` (Kotlin) | Lê EAN-13, EAN-8, UPC-A, UPC-E, Code 128, Code 39, ITF, QR Code e Data Matrix. |
| `DetectorDeAparicao` (Kotlin) | Envia cada código uma vez por aparição: o item precisa sair da câmera para contar de novo. |
| `AnalisadorComModos` (Kotlin) | 1 câmera e 1 analisador; o preview escolhe o modo (`objetos` ou `codigos`) pelo `creationParams`. |
| `ContagemPorCodigo` (`_core`) | Soma 1 por aparição, aceita ajuste +/− e exporta CSV com `;`. |

- **Contagem cega:** a tela não mostra a quantidade esperada, porque ver o número do sistema influencia quem conta.
- **Vínculo da câmera:** o `CameraController` devolve um número a cada vínculo. O `dispose` atrasado de um preview antigo não desliga a câmera de um preview novo.

## Coordenadas em todas as rotações

O app usa a mesma base de câmera da Fase 2 do [tradutor_visual](https://github.com/marivaldojunior/tradutor_visual) (ADR 0002 deste repositório).

- O `targetRotation` do Preview e da ImageAnalysis segue o display, com um `DisplayListener`.
- O Kotlin envia o tamanho bruto da imagem, a `rotationDegrees` e a lente. O `ConversorDeCoordenadas` do `_core` faz a conta para as rotações 0/90/180/270, com espelho e FILL ou FIT.
- A tela de objetos tem a troca de lente e o modo FILL/FIT. A tela de códigos sempre usa a câmera traseira.
- No flavor dev, um modo de depuração desenha a grade e os cantos da imagem.
- Limite: depois de um giro ou de uma troca de lente, o ML Kit pode dar IDs novos aos mesmos objetos, e os "distintos" podem contar esses objetos 2 vezes. O painel de depuração mostra as quebras de rastreio.

## Roadmap

- [x] **Fase 0 — Estrutura:** monorepo, flavors, CI e ponte mínima com o Kotlin.
- [x] **Fase 1 — Linha de base:** contagem com o detector genérico do ML Kit (Object Detection).
- [ ] **Fase 2 — Dataset e treino:** fotos próprias, anotação e treino de um YOLO pequeno (pasta `ml/`).
- [ ] **Fase 3 — Exportação:** modelo em TFLite com quantização INT8 e comparação com o FP32.
- [ ] **Fase 4 — Opção A:** inferência no Dart, com `Isolate` e overlay das caixas.
- [ ] **Fase 5 — Opção B:** inferência no Kotlin, com a mesma UI e o mesmo pós-processamento.
- [ ] **Fase 6 — Benchmark:** FPS, latência por frame, memória e temperatura, com delegates de CPU e GPU.
