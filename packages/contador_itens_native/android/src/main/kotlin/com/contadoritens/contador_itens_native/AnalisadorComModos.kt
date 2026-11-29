package com.contadoritens.contador_itens_native

import androidx.camera.core.ImageAnalysis
import androidx.camera.core.ImageProxy

/** O que o preview analisa. O Dart escolhe o modo ao criar o preview. */
internal enum class ModoDeAnalise { OBJETOS, CODIGOS }

/**
 * Um único `ImageAnalysis.Analyzer` que repassa cada frame para o analisador
 * do modo atual.
 *
 * Decisão: 1 câmera e 1 analisador com modos, em vez de 2 câmeras. O CameraX
 * só mantém um conjunto de casos de uso por câmera ao mesmo tempo, e o
 * `bindToLifecycle` de um preview novo desliga o anterior. Com modos, a
 * câmera continua igual e só a análise muda.
 */
internal class AnalisadorComModos(
    private val objetos: AnalisadorDeObjetos,
    private val codigos: AnalisadorDeCodigos,
) : ImageAnalysis.Analyzer {

    @Volatile var modo: ModoDeAnalise = ModoDeAnalise.OBJETOS

    var pausado: Boolean
        get() = objetos.pausado
        set(valor) {
            objetos.pausado = valor
            codigos.pausado = valor
        }

    override fun analyze(imageProxy: ImageProxy) = when (modo) {
        ModoDeAnalise.OBJETOS -> objetos.analyze(imageProxy)
        ModoDeAnalise.CODIGOS -> codigos.analyze(imageProxy)
    }

    fun fechar() {
        objetos.fechar()
        codigos.fechar()
    }
}
