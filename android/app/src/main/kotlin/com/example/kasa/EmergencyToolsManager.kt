package com.example.kasa

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.EventChannel
import java.util.Locale
import kotlin.math.atan2
import kotlin.math.cos
import kotlin.math.sin

class EmergencyToolsManager(private val context: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())

    // --- Flashlight (Torch) ---
    private val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
    private var torchEnabled = false

    fun hasTorch(): Boolean = findFlashCameraId() != null

    fun setTorch(enabled: Boolean): Boolean {
        val cameraId = findFlashCameraId()
            ?: throw IllegalStateException("Bu cihazda flaş / fener bulunamadı.")
        cameraManager.setTorchMode(cameraId, enabled)
        torchEnabled = enabled
        return torchEnabled
    }

    private fun findFlashCameraId(): String? {
        var fallbackId: String? = null
        for (id in cameraManager.cameraIdList) {
            val chars = cameraManager.getCameraCharacteristics(id)
            val hasFlash = chars.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
            if (!hasFlash) continue
            val facing = chars.get(CameraCharacteristics.LENS_FACING)
            if (facing == CameraCharacteristics.LENS_FACING_BACK) {
                return id
            }
            if (fallbackId == null) {
                fallbackId = id
            }
        }
        return fallbackId
    }

    // --- Emergency Rescue Whistle (Real Audio via MediaPlayer) ---
    private var whistlePlayer: MediaPlayer? = null
    private val whistleLock = Any()

    fun setWhistle(enabled: Boolean): Boolean {
        synchronized(whistleLock) {
            if (enabled) {
                if (whistlePlayer?.isPlaying == true) return true
                stopWhistleLocked()

                val afd = context.resources.openRawResourceFd(R.raw.rescue_whistle)
                val player = MediaPlayer()
                try {
                    player.setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_ALARM)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    player.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
                    afd.close()
                    player.isLooping = true
                    player.setVolume(1.0f, 1.0f)
                    player.prepare()
                    player.start()
                    whistlePlayer = player
                    return true
                } catch (e: Throwable) {
                    try {
                        afd.close()
                    } catch (_: Throwable) {
                    }
                    try {
                        player.release()
                    } catch (_: Throwable) {
                    }
                    throw e
                }
            } else {
                stopWhistleLocked()
                return false
            }
        }
    }

    private fun stopWhistleLocked() {
        val player = whistlePlayer ?: return
        whistlePlayer = null
        try {
            if (player.isPlaying) {
                player.stop()
            }
        } catch (_: Throwable) {
        }
        try {
            player.reset()
            player.release()
        } catch (_: Throwable) {
        }
    }

    // --- Real-Time Hardware Compass ---
    private val sensorManager = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var compassSink: EventChannel.EventSink? = null
    private var compassRegistered = false
    private var useRotationVector = false
    private var lastCompassEmitMs = 0L
    private var currentAccuracy = SensorManager.SENSOR_STATUS_ACCURACY_MEDIUM

    private val accelReading = FloatArray(3)
    private val magnetReading = FloatArray(3)
    private var hasAccel = false
    private var hasMagnet = false

    private var smoothedSin = 0.0
    private var smoothedCos = 1.0
    private var hasSmoothed = false

    private val compassListener = object : SensorEventListener {
        override fun onSensorChanged(event: SensorEvent) {
            val rotationMatrix = FloatArray(9)
            val orientation = FloatArray(3)

            val valid = when (event.sensor.type) {
                Sensor.TYPE_ROTATION_VECTOR -> {
                    SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                    true
                }
                Sensor.TYPE_ACCELEROMETER -> {
                    System.arraycopy(event.values, 0, accelReading, 0, 3)
                    hasAccel = true
                    if (hasMagnet) {
                        SensorManager.getRotationMatrix(rotationMatrix, null, accelReading, magnetReading)
                    } else {
                        false
                    }
                }
                Sensor.TYPE_MAGNETIC_FIELD -> {
                    System.arraycopy(event.values, 0, magnetReading, 0, 3)
                    hasMagnet = true
                    if (hasAccel) {
                        SensorManager.getRotationMatrix(rotationMatrix, null, accelReading, magnetReading)
                    } else {
                        false
                    }
                }
                else -> false
            }

            if (!valid) return

            SensorManager.getOrientation(rotationMatrix, orientation)
            val rawAzimuthRad = orientation[0].toDouble()
            val pitchDeg = Math.toDegrees(orientation[1].toDouble())
            val rollDeg = Math.toDegrees(orientation[2].toDouble())

            val sinVal = sin(rawAzimuthRad)
            val cosVal = cos(rawAzimuthRad)
            if (!hasSmoothed) {
                smoothedSin = sinVal
                smoothedCos = cosVal
                hasSmoothed = true
            } else {
                val alpha = 0.18
                smoothedSin += alpha * (sinVal - smoothedSin)
                smoothedCos += alpha * (cosVal - smoothedCos)
            }

            var headingDeg = Math.toDegrees(atan2(smoothedSin, smoothedCos))
            if (headingDeg < 0.0) headingDeg += 360.0

            val now = System.currentTimeMillis()
            if (now - lastCompassEmitMs < 33L) return
            lastCompassEmitMs = now

            val payload = mapOf(
                "heading" to headingDeg,
                "pitch" to pitchDeg,
                "roll" to rollDeg,
                "accuracy" to currentAccuracy,
                "hasSensor" to true,
            )
            mainHandler.post {
                compassSink?.success(payload)
            }
        }

        override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
            if (sensor?.type == Sensor.TYPE_MAGNETIC_FIELD ||
                sensor?.type == Sensor.TYPE_ROTATION_VECTOR
            ) {
                currentAccuracy = accuracy
            }
        }
    }

    fun startCompass(sink: EventChannel.EventSink?) {
        stopCompass()
        compassSink = sink
        hasSmoothed = false
        hasAccel = false
        hasMagnet = false
        lastCompassEmitMs = 0L

        val rotSensor = sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
        if (rotSensor != null) {
            useRotationVector = true
            compassRegistered = sensorManager.registerListener(
                compassListener,
                rotSensor,
                SensorManager.SENSOR_DELAY_UI,
            )
            return
        }

        val accel = sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
        val magnet = sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)
        if (accel != null && magnet != null) {
            useRotationVector = false
            val r1 = sensorManager.registerListener(
                compassListener,
                accel,
                SensorManager.SENSOR_DELAY_UI,
            )
            val r2 = sensorManager.registerListener(
                compassListener,
                magnet,
                SensorManager.SENSOR_DELAY_UI,
            )
            compassRegistered = r1 && r2
            return
        }

        mainHandler.post {
            compassSink?.success(
                mapOf(
                    "heading" to 0.0,
                    "pitch" to 0.0,
                    "roll" to 0.0,
                    "accuracy" to 0,
                    "hasSensor" to false,
                )
            )
        }
    }

    fun stopCompass() {
        if (compassRegistered) {
            sensorManager.unregisterListener(compassListener)
            compassRegistered = false
        }
        compassSink = null
    }

    // --- Text-To-Speech (Emergency Phrasebook) ---
    private var tts: TextToSpeech? = null
    @Volatile
    private var ttsReady = false
    @Volatile
    private var ttsInitFailed = false
    private var pendingSpeech: Pair<String, String>? = null

    fun warmUpTts() {
        ensureTtsInitialized()
    }

    private fun ensureTtsInitialized() {
        if (tts != null) return
        ttsInitFailed = false
        tts = TextToSpeech(context) { status ->
            if (status == TextToSpeech.SUCCESS) {
                ttsReady = true
                tts?.setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_MEDIA)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                        .build()
                )
                tts?.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(utteranceId: String?) {}
                    override fun onDone(utteranceId: String?) {}
                    @Deprecated("Deprecated in Java")
                    override fun onError(utteranceId: String?) {}
                })
                val pending = pendingSpeech
                pendingSpeech = null
                if (pending != null) {
                    speakInternal(pending.first, pending.second)
                }
            } else {
                ttsReady = false
                ttsInitFailed = true
                pendingSpeech = null
            }
        }
    }

    fun speak(text: String, localeTag: String): Map<String, Any> {
        ensureTtsInitialized()
        if (ttsInitFailed) {
            return mapOf("status" to "error", "locale" to localeTag)
        }
        if (!ttsReady) {
            pendingSpeech = Pair(text, localeTag)
            return mapOf("status" to "initializing", "locale" to localeTag)
        }
        return speakInternal(text, localeTag)
    }

    private fun speakInternal(text: String, localeTag: String): Map<String, Any> {
        val engine = tts ?: return mapOf("status" to "error", "locale" to localeTag)
        val locale = Locale.forLanguageTag(localeTag)
        val langResult = engine.setLanguage(locale)
        engine.setSpeechRate(0.90f)
        engine.setPitch(1.0f)

        val status = when (langResult) {
            TextToSpeech.LANG_MISSING_DATA -> "missing_data"
            TextToSpeech.LANG_NOT_SUPPORTED -> "not_supported"
            else -> "ok"
        }

        engine.speak(
            text,
            TextToSpeech.QUEUE_FLUSH,
            null,
            "kasa_tts_${System.currentTimeMillis()}",
        )
        return mapOf("status" to status, "locale" to localeTag)
    }

    fun stopSpeaking() {
        tts?.stop()
    }

    fun dispose() {
        stopCompass()
        setWhistle(false)
        if (torchEnabled) {
            try {
                setTorch(false)
            } catch (_: Throwable) {
            }
        }
        try {
            tts?.stop()
            tts?.shutdown()
        } catch (_: Throwable) {
        }
        tts = null
        ttsReady = false
    }
}
