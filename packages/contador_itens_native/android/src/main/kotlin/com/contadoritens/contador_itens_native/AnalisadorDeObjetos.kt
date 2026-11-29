package com.contadoritens.contador_itens_native

import androidx.camera.core.ExperimentalGetImage
import androidx.camera.core.ImageAnalysis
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
 */
@androidx.annotation.OptIn(markerClass = [ExperimentalGetImage::class])
internal class AnalisadorDeObjetos(
    private val emitir: (FrameDeObjetosMsg) -> Unit,
) : ImageAnalysis.Analyzer {

    @Volatile var pausado: Boolean = false

    private val detector = ObjectDetection.getClient(
        ObjectDetectorOptions.Builder()
            .setDetectorMode(ObjectDetectorOptions.STREAM_MODE)
            .enableMultipleObjects()
            .enableClassification()
            .build(),
    )

    override fun analyze(imageProxy: ImageProxy) {
        val mediaImage = imageProxy.image
        if (pausado || mediaImage == null) {
            imageProxy.close()
            return
        }
        // O ML Kit devolve as caixas na orientação "em pé": largura e altura
        // trocam de lugar quando o sensor está deitado (rotação 90 ou 270).
        val rotacao = imageProxy.imageInfo.rotationDegrees
        val emPe = rotacao == 90 || rotacao == 270
        val largura = if (emPe) imageProxy.height else imageProxy.width
        val altura = if (emPe) imageProxy.width else imageProxy.height

        detector.process(InputImage.fromMediaImage(mediaImage, rotacao))
            .addOnSuccessListener { objetos ->
                if (pausado) return@addOnSuccessListener
                emitir(
                    FrameDeObjetosMsg(
                        larguraImagem = largura.toLong(),
                        alturaImagem = altura.toLong(),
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
            .addOnCompleteListener { imageProxy.close() }
    }

    fun fechar() = detector.close()
}
