package com.basira.basira_ai

import android.content.Context
import android.media.AudioRecord
import org.tensorflow.lite.support.audio.TensorAudio
import org.tensorflow.lite.task.audio.classifier.AudioClassifier
import java.util.Timer
import java.util.TimerTask

/** On-device sound classification with YAMNet (TensorFlow Lite Task Library). Runs only while started. */
class SoundMonitor(private val ctx: Context) {
    private var classifier: AudioClassifier? = null
    private var record: AudioRecord? = null
    private var timer: Timer? = null

    @Volatile
    var last: String = ""

    fun start(): Boolean {
        if (timer != null) return true
        return try {
            val c = AudioClassifier.createFromFile(ctx, "yamnet.tflite")
            val tensor: TensorAudio = c.createInputTensorAudio()
            val r = c.createAudioRecord()
            r.startRecording()
            classifier = c
            record = r
            val t = Timer()
            t.scheduleAtFixedRate(object : TimerTask() {
                override fun run() {
                    try {
                        tensor.load(r)
                        val out = c.classify(tensor)
                        val cats = out[0].categories.filter { it.score > 0.3f }.sortedByDescending { it.score }.take(4)
                        last = cats.joinToString(";") { it.label + ":" + (it.score * 100).toInt() }
                    } catch (e: Exception) {
                    }
                }
            }, 0, 700)
            timer = t
            true
        } catch (e: Exception) {
            false
        }
    }

    fun stop() {
        timer?.cancel()
        timer = null
        try {
            record?.stop()
        } catch (e: Exception) {
        }
        record = null
        classifier = null
        last = ""
    }
}
