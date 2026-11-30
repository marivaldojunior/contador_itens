package com.contadoritens.contador_itens_native

import androidx.camera.core.ExperimentalGetImage
import androidx.camera.core.ImageProxy
import com.google.mlkit.vision.common.InputImage
import com.google.mlkit.vision.objects.ObjectDetection
import com.google.mlkit.vision.objects.defaults.ObjectDetectorOptions

/**
 * Linha de base da Fase 1: o detector genérico do ML Kit.
 *
 * Limites conhecidos (eles motivam o modelo próprio das Fases 2 a 5):
 *
 * - O detector encontra **no máximo 5 objetos** por frame. Uma prateleira com
 *   20 caixas vai contar no máximo 5.
 * - As categorias são genéricas ("Home good", "Food", "Fashion good",
 *   "Place", "Plant"). Ele não sabe o que é "garrafa" ou "parafuso".
 *
 * `STREAM_MODE` mantém o mesmo `trackingId` para o mesmo objeto entre frames
 * seguidos. O Dart usa esse ID para contar itens distintos durante a sessão.
 * O rastreio compara frames seguidos da imagem em pé. Quando a rotação do
 * frame muda (o display girou) ou a lente muda, a imagem em pé "pula", e o
 * ML Kit pode dar IDs novos aos mesmos objetos. Veja o `ContadorDeItens` no
 * `_core`.
 *
 * Coordenadas: este analisador **não** faz conta nenhuma. Ele envia ao Dart
 * os fatos do frame:
 * - o tamanho bruto do buffer (`ImageProxy.width/height`, no referencial do
 *   sensor, que costuma ficar "deitado");
 * - a `rotationDegrees` do frame;
 * - a lente e a resolução do Preview (de [InfoDoVinculo]).
 *
 * As caixas, porém, já vêm "em pé": o ML Kit recebe a rotação e devolve as
 * caixas na imagem girada. Passar rotação 0 ao ML Kit para receber caixas
 * brutas não serve: o detector vê os objetos deitados, e o rastreio e a
 * classificação pioram.
 */
@androidx.annotation.OptIn(markerClass = [ExperimentalGetImage::class])
internal class AnalisadorDeObjetos(
    private val emitir: (FrameDeObjetosMsg) -> Unit,
) : AnalisadorDeCamera {

    @Volatile var pausado: Boolean = false

    private val detector = ObjectDetection.getClient(
        ObjectDetectorOptions.Builder()
            .setDetectorMode(ObjectDetectorOptions.STREAM_MODE)
            .enableMultipleObjects()
            .enableClassification()
            .build(),
    )

    override fun analisar(imagem: ImageProxy, info: InfoDoVinculo) {
        val mediaImage = imagem.image
        if (pausado || mediaImage == null) {
            imagem.close()
            return
        }
        // Lidos aqui, na thread de análise: o ImageProxy fecha antes de o
        // Dart receber o frame.
        val rotacao = imagem.imageInfo.rotationDegrees
        val largura = imagem.width
        val altura = imagem.height
        val resolucaoPreview = info.resolucaoPreview

        detector.process(InputImage.fromMediaImage(mediaImage, rotacao))
            .addOnSuccessListener { objetos ->
                if (pausado) return@addOnSuccessListener
                emitir(
                    FrameDeObjetosMsg(
                        larguraBruta = largura.toLong(),
                        alturaBruta = altura.toLong(),
                        rotacaoGraus = rotacao.toLong(),
                        lenteFrontal = info.lenteFrontal,
                        larguraPreview = resolucaoPreview?.width?.toLong(),
                        alturaPreview = resolucaoPreview?.height?.toLong(),
                        objetos = objetos.map { objeto ->
                            val caixa = objeto.boundingBox
                            // O rótulo com a maior confiança, quando existe.
                            val rotulo = objeto.labels.maxByOrNull { it.confidence }
                            ObjetoDetectadoMsg(
                                retangulo = RetanguloMsg(
                                    esquerda = caixa.left.toDouble(),
                                    topo = caixa.top.toDouble(),
                                    direita = caixa.right.toDouble(),
                                    base = caixa.bottom.toDouble(),
                                ),
                                idDeRastreio = objeto.trackingId?.toLong(),
                                rotulo = rotulo?.text,
                                confianca = rotulo?.confidence?.toDouble(),
                            )
                        },
                        timestampMs = System.currentTimeMillis(),
                    ),
                )
            }
            // O ImageProxy só fecha depois da detecção: o InputImage usa o mesmo buffer.
            .addOnCompleteListener { imagem.close() }
    }

    fun fechar() = detector.close()
}
