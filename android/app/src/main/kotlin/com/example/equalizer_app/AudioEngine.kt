package com.example.equalizer_app

import android.media.audiofx.AudioEffect
import android.media.audiofx.BassBoost
import android.media.audiofx.DynamicsProcessing
import android.media.audiofx.Equalizer
import android.media.audiofx.Virtualizer
import android.os.Build
import android.util.Log
import androidx.annotation.RequiresApi
import kotlin.math.ln
import kotlin.math.log10
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * Global ses oturumu (session 0) üzerinde gerçek zamanlı ekolayzer ve ses
 * efektlerini yöneten tekil (singleton) motor.
 *
 * - Android 9+ (API 28+): Gerçek 10 bant + Preamp + Sol/Sağ Kanal Dengesi için
 *   [DynamicsProcessing] (yalnızca preEq ve inputGain; kompresör/limiter kapalı,
 *   SPEC §2.3 kapsam sınırı korunur).
 * - Eski cihazlarda veya donanım desteklemiyorsa: klasik [Equalizer] yedeği.
 * - Bas Güçlendirme: [BassBoost], Sanallaştırıcı: [Virtualizer].
 */
@Suppress("DEPRECATION")
object AudioEngine {
    private const val TAG = "AudioEngine"
    private const val SESSION_GLOBAL = 0
    private const val BAND_COUNT = 10
    private const val MUTE_ATTENUATION_DB = -96.0f

    // SPEC §2.1-1: 32 Hz – 16 kHz arası 10 merkez frekans (Hz)
    private val centerFrequencies = floatArrayOf(
        32f, 64f, 125f, 250f, 500f, 1000f, 2000f, 4000f, 8000f, 16000f
    )

    // DynamicsProcessing.EqBand üst kesim frekansları (komşu merkezlerin geometrik ortalaması)
    private val upperCutoffs: FloatArray = FloatArray(BAND_COUNT) { i ->
        if (i < BAND_COUNT - 1) {
            sqrt((centerFrequencies[i] * centerFrequencies[i + 1]).toDouble()).toFloat()
        } else {
            20000f
        }
    }

    data class State(
        val enabled: Boolean = false,
        val bands: FloatArray = FloatArray(BAND_COUNT) { 0f },
        val bassBoost: Int = 0,
        val virtualizer: Int = 0,
        val preamp: Float = 0f,
        val balance: Float = 0f,
        val profileName: String = "Özel Ayar",
        val keepAliveInBackground: Boolean = true,
    )

    data class AutoSwitchRule(
        val profileId: String,
        val profileName: String,
        val bands: FloatArray,
        val bassBoost: Int,
        val virtualizer: Int,
        val preamp: Float,
        val balance: Float,
    )

    @Volatile
    var currentState: State = State()
        private set

    @Volatile
    var isServiceRunning: Boolean = false

    // Activity kapalıyken arka plan servisi profil değiştirdiyse Flutter geri
    // döndüğünde senkronize etmek için tutulur.
    @Volatile
    var pendingProfileId: String? = null

    @Volatile
    var pendingDeviceId: String? = null

    private var autoSwitchRules: Map<String, AutoSwitchRule> = emptyMap()

    private var dynamicsProcessing: Any? = null // API 28+ DynamicsProcessing
    private var legacyEqualizer: Equalizer? = null
    private var bassBoostEffect: BassBoost? = null
    private var virtualizerEffect: Virtualizer? = null

    private var backend: String = "idle"
    private var hardwareBandCount: Int = 0
    private var supportsPreamp: Boolean = false
    private var supportsBalance: Boolean = false
    private var supportsBassBoost: Boolean = false
    private var supportsVirtualizer: Boolean = false
    private var lastMessage: String? = null
    private var initialized: Boolean = false

    @Synchronized
    fun applyState(newState: State): Map<String, Any?> {
        currentState = newState.copy(
            bands = normalizeBands(newState.bands),
            bassBoost = newState.bassBoost.coerceIn(0, 100),
            virtualizer = newState.virtualizer.coerceIn(0, 100),
            preamp = newState.preamp.coerceIn(-12f, 12f),
            balance = newState.balance.coerceIn(-1f, 1f),
        )

        if (currentState.enabled) {
            ensureInitialized()
            pushAllParameters()
            setEffectsEnabled(true)
        } else if (initialized) {
            pushAllParameters()
            setEffectsEnabled(false)
        }
        return getStatus()
    }

    @Synchronized
    fun setEnabled(enabled: Boolean, profileName: String?, keepAlive: Boolean?): Map<String, Any?> {
        currentState = currentState.copy(
            enabled = enabled,
            profileName = profileName ?: currentState.profileName,
            keepAliveInBackground = keepAlive ?: currentState.keepAliveInBackground,
        )
        if (enabled) {
            ensureInitialized()
            pushAllParameters()
            setEffectsEnabled(true)
        } else if (initialized) {
            setEffectsEnabled(false)
        }
        return getStatus()
    }

    @Synchronized
    fun setBand(index: Int, gainDb: Float) {
        if (index !in 0 until BAND_COUNT) return
        val updated = currentState.bands.copyOf()
        updated[index] = gainDb.coerceIn(-12f, 12f)
        currentState = currentState.copy(bands = updated)
        if (!initialized) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && dynamicsProcessing != null) {
            applyDynamicsBand(index, updated[index])
        } else if (legacyEqualizer != null) {
            applyLegacyEqualizerBands()
        }
    }

    @Synchronized
    fun setBassBoost(strengthPct: Int) {
        val clamped = strengthPct.coerceIn(0, 100)
        currentState = currentState.copy(bassBoost = clamped)
        if (!initialized) return
        applyBassBoostValue(clamped)
    }

    @Synchronized
    fun setVirtualizer(strengthPct: Int) {
        val clamped = strengthPct.coerceIn(0, 100)
        currentState = currentState.copy(virtualizer = clamped)
        if (!initialized) return
        applyVirtualizerValue(clamped)
    }

    @Synchronized
    fun setPreampAndBalance(preampDb: Float, balance: Float) {
        currentState = currentState.copy(
            preamp = preampDb.coerceIn(-12f, 12f),
            balance = balance.coerceIn(-1f, 1f),
        )
        if (!initialized) return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && dynamicsProcessing != null) {
            applyDynamicsPreampAndBalance()
        } else if (legacyEqualizer != null) {
            applyLegacyEqualizerBands()
        }
    }

    @Synchronized
    fun updateKeepAlive(keepAlive: Boolean, profileName: String?) {
        currentState = currentState.copy(
            keepAliveInBackground = keepAlive,
            profileName = profileName ?: currentState.profileName,
        )
    }

    @Synchronized
    fun setAutoSwitchRules(rules: Map<String, AutoSwitchRule>) {
        autoSwitchRules = rules
    }

    /**
     * Flutter arayüzü kapalıyken bir cihaz bağlandığında servis tarafından
     * çağrılır; ilgili kural varsa doğrudan ses motoruna uygular.
     */
    @Synchronized
    fun applyAutoSwitchIfMatched(deviceId: String): Boolean {
        pendingDeviceId = deviceId
        val rule = autoSwitchRules[deviceId] ?: return false
        pendingProfileId = rule.profileId
        applyState(
            currentState.copy(
                bands = rule.bands,
                bassBoost = rule.bassBoost,
                virtualizer = rule.virtualizer,
                preamp = rule.preamp,
                balance = rule.balance,
                profileName = rule.profileName,
            )
        )
        return true
    }

    @Synchronized
    fun consumePendingSync(): Map<String, String?> {
        val result = mapOf(
            "profileId" to pendingProfileId,
            "deviceId" to pendingDeviceId,
        )
        pendingProfileId = null
        pendingDeviceId = null
        return result
    }

    @Synchronized
    fun getStatus(): Map<String, Any?> = mapOf(
        "backend" to backend,
        "hardwareBandCount" to hardwareBandCount,
        "supportsPreamp" to supportsPreamp,
        "supportsBalance" to supportsBalance,
        "supportsBassBoost" to supportsBassBoost,
        "supportsVirtualizer" to supportsVirtualizer,
        "serviceRunning" to isServiceRunning,
        "message" to lastMessage,
    )

    @Synchronized
    fun release() {
        runCatching {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                (dynamicsProcessing as? DynamicsProcessing)?.release()
            }
        }
        runCatching { legacyEqualizer?.release() }
        runCatching { bassBoostEffect?.release() }
        runCatching { virtualizerEffect?.release() }

        dynamicsProcessing = null
        legacyEqualizer = null
        bassBoostEffect = null
        virtualizerEffect = null
        initialized = false
        backend = "idle"
        hardwareBandCount = 0
        supportsPreamp = false
        supportsBalance = false
        supportsBassBoost = false
        supportsVirtualizer = false
        lastMessage = null
    }

    // ------------------------------------------------------------ Başlatma

    private fun ensureInitialized() {
        if (initialized && backend != "unavailable") return
        release()

        val notes = mutableListOf<String>()

        // 1. Önce Android 9+ DynamicsProcessing (gerçek 10 bant + preamp + denge)
        var eqReady = false
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            eqReady = tryInitDynamicsProcessing()
        }

        // 2. Olmazsa klasik Equalizer yedeği
        if (!eqReady) {
            eqReady = tryInitLegacyEqualizer()
            if (eqReady) {
                notes.add(
                    "Cihaz klasik $hardwareBandCount bantlı ekolayzer kullanıyor; " +
                        "10 bant en yakın frekanslara eşlendi, kanal dengesi desteklenmiyor."
                )
            } else {
                backend = "unavailable"
                notes.add("Bu cihazda/emülatörde sistem geneli ekolayzer başlatılamadı.")
            }
        }

        // 3. BassBoost
        try {
            val bb = BassBoost(0, SESSION_GLOBAL)
            bassBoostEffect = bb
            supportsBassBoost = bb.strengthSupported
        } catch (t: Throwable) {
            Log.w(TAG, "BassBoost başlatılamadı: ${t.message}")
            bassBoostEffect = null
            supportsBassBoost = false
        }

        // 4. Virtualizer
        try {
            val virt = Virtualizer(0, SESSION_GLOBAL)
            virtualizerEffect = virt
            supportsVirtualizer = virt.strengthSupported
        } catch (t: Throwable) {
            Log.w(TAG, "Virtualizer başlatılamadı: ${t.message}")
            virtualizerEffect = null
            supportsVirtualizer = false
        }

        lastMessage = if (notes.isEmpty()) null else notes.joinToString(" ")
        initialized = true
    }

    @RequiresApi(Build.VERSION_CODES.P)
    private fun tryInitDynamicsProcessing(): Boolean {
        return try {
            val preEq = DynamicsProcessing.Eq(true, true, BAND_COUNT)
            for (i in 0 until BAND_COUNT) {
                preEq.setBand(i, DynamicsProcessing.EqBand(true, upperCutoffs[i], 0f))
            }
            // Yalnızca preEq (10 bant) + inputGain (preamp/denge).
            // Kompresör (mbc), postEq ve limiter kapalı (SPEC §2.3).
            val config = DynamicsProcessing.Config.Builder(
                DynamicsProcessing.VARIANT_FAVOR_FREQUENCY_RESOLUTION,
                2,
                true, BAND_COUNT,
                false, 0,
                false, 0,
                false
            )
                .setPreEqAllChannelsTo(preEq)
                .build()

            val dp = DynamicsProcessing(0, SESSION_GLOBAL, config)
            val channels = runCatching { dp.channelCount }.getOrDefault(2)
            dynamicsProcessing = dp
            backend = "dynamics_processing"
            hardwareBandCount = BAND_COUNT
            supportsPreamp = true
            supportsBalance = channels >= 2
            Log.i(TAG, "DynamicsProcessing başlatıldı (kanal sayısı: $channels)")
            true
        } catch (t: Throwable) {
            Log.w(TAG, "DynamicsProcessing başlatılamadı, yedeğe geçiliyor: ${t.message}")
            dynamicsProcessing = null
            false
        }
    }

    private fun tryInitLegacyEqualizer(): Boolean {
        return try {
            val eq = Equalizer(0, SESSION_GLOBAL)
            val count = eq.numberOfBands.toInt()
            if (count <= 0) {
                eq.release()
                return false
            }
            legacyEqualizer = eq
            backend = "legacy_equalizer"
            hardwareBandCount = count
            supportsPreamp = true // Bant kazançlarına ofset olarak uygulanır
            supportsBalance = false
            Log.i(TAG, "Klasik Equalizer başlatıldı (bant sayısı: $count)")
            true
        } catch (t: Throwable) {
            Log.w(TAG, "Klasik Equalizer başlatılamadı: ${t.message}")
            legacyEqualizer = null
            false
        }
    }

    // --------------------------------------------------------- Parametreler

    private fun pushAllParameters() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P && dynamicsProcessing != null) {
            for (i in 0 until BAND_COUNT) {
                applyDynamicsBand(i, currentState.bands[i])
            }
            applyDynamicsPreampAndBalance()
        } else if (legacyEqualizer != null) {
            applyLegacyEqualizerBands()
        }
        applyBassBoostValue(currentState.bassBoost)
        applyVirtualizerValue(currentState.virtualizer)
    }

    private fun setEffectsEnabled(enabled: Boolean) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            (dynamicsProcessing as? DynamicsProcessing)?.let { dp ->
                runCatching {
                    val res = dp.setEnabled(enabled)
                    if (res != AudioEffect.SUCCESS && enabled) {
                        Log.w(TAG, "DynamicsProcessing etkinleştirme kodu: $res")
                    }
                }.onFailure { Log.w(TAG, "DynamicsProcessing setEnabled hatası: ${it.message}") }
            }
        }
        legacyEqualizer?.let { eq ->
            runCatching { eq.setEnabled(enabled) }
                .onFailure { Log.w(TAG, "Equalizer setEnabled hatası: ${it.message}") }
        }
        bassBoostEffect?.let { bb ->
            runCatching { bb.setEnabled(enabled && currentState.bassBoost > 0) }
                .onFailure { Log.w(TAG, "BassBoost setEnabled hatası: ${it.message}") }
        }
        virtualizerEffect?.let { virt ->
            runCatching { virt.setEnabled(enabled && currentState.virtualizer > 0) }
                .onFailure { Log.w(TAG, "Virtualizer setEnabled hatası: ${it.message}") }
        }
    }

    @RequiresApi(Build.VERSION_CODES.P)
    private fun applyDynamicsBand(index: Int, gainDb: Float) {
        val dp = dynamicsProcessing as? DynamicsProcessing ?: return
        runCatching {
            dp.setPreEqBandAllChannelsTo(
                index,
                DynamicsProcessing.EqBand(true, upperCutoffs[index], gainDb)
            )
        }.onFailure { Log.w(TAG, "Bant $index güncellenemedi: ${it.message}") }
    }

    @RequiresApi(Build.VERSION_CODES.P)
    private fun applyDynamicsPreampAndBalance() {
        val dp = dynamicsProcessing as? DynamicsProcessing ?: return
        val preamp = currentState.preamp
        val balance = currentState.balance

        val leftAtten = if (balance > 0f) attenuationDb(1f - balance) else 0f
        val rightAtten = if (balance < 0f) attenuationDb(1f + balance) else 0f

        runCatching {
            if (supportsBalance) {
                dp.setInputGainbyChannel(0, preamp + leftAtten)
                dp.setInputGainbyChannel(1, preamp + rightAtten)
            } else {
                dp.setInputGainAllChannelsTo(preamp)
            }
        }.onFailure { Log.w(TAG, "Preamp/denge güncellenemedi: ${it.message}") }
    }

    private fun applyLegacyEqualizerBands() {
        val eq = legacyEqualizer ?: return
        runCatching {
            val range = eq.bandLevelRange
            val minMb = range[0].toInt()
            val maxMb = range[1].toInt()
            val count = eq.numberOfBands.toInt()
            for (b in 0 until count) {
                val freqHz = (eq.getCenterFreq(b.toShort()) / 1000f).coerceAtLeast(1f)
                val interpolatedDb = interpolateGainDb(freqHz, currentState.bands) + currentState.preamp
                val mb = (interpolatedDb * 100f).roundToInt().coerceIn(minMb, maxMb).toShort()
                eq.setBandLevel(b.toShort(), mb)
            }
        }.onFailure { Log.w(TAG, "Klasik EQ bantları güncellenemedi: ${it.message}") }
    }

    private fun applyBassBoostValue(strengthPct: Int) {
        val bb = bassBoostEffect ?: return
        runCatching {
            if (bb.strengthSupported) {
                bb.setStrength((strengthPct * 10).coerceIn(0, 1000).toShort())
            }
            bb.setEnabled(currentState.enabled && strengthPct > 0)
        }.onFailure { Log.w(TAG, "BassBoost güncellenemedi: ${it.message}") }
    }

    private fun applyVirtualizerValue(strengthPct: Int) {
        val virt = virtualizerEffect ?: return
        runCatching {
            if (virt.strengthSupported) {
                virt.setStrength((strengthPct * 10).coerceIn(0, 1000).toShort())
            }
            virt.setEnabled(currentState.enabled && strengthPct > 0)
        }.onFailure { Log.w(TAG, "Virtualizer güncellenemedi: ${it.message}") }
    }

    private fun attenuationDb(linear: Float): Float {
        if (linear <= 0.001f) return MUTE_ATTENUATION_DB
        return (20.0 * log10(linear.toDouble())).toFloat().coerceAtLeast(MUTE_ATTENUATION_DB)
    }

    /** 10 bantlı eğriden verilen frekans için logaritmik enterpolasyonla dB hesaplar. */
    private fun interpolateGainDb(freqHz: Float, bands: FloatArray): Float {
        if (freqHz <= centerFrequencies.first()) return bands.first()
        if (freqHz >= centerFrequencies.last()) return bands.last()
        val logF = ln(freqHz.toDouble())
        for (i in 0 until BAND_COUNT - 1) {
            val f0 = centerFrequencies[i]
            val f1 = centerFrequencies[i + 1]
            if (freqHz in f0..f1) {
                val t = ((logF - ln(f0.toDouble())) / (ln(f1.toDouble()) - ln(f0.toDouble()))).toFloat()
                return bands[i] + (bands[i + 1] - bands[i]) * t
            }
        }
        return 0f
    }

    private fun normalizeBands(raw: FloatArray): FloatArray =
        FloatArray(BAND_COUNT) { i ->
            if (i < raw.size) raw[i].coerceIn(-12f, 12f) else 0f
        }
}
