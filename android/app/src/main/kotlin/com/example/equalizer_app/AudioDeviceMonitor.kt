package com.example.equalizer_app

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothClass
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.pm.PackageManager
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Log

/**
 * Bağlı ve eşleştirilmiş ses çıkış cihazlarını [AudioManager.registerAudioDeviceCallback]
 * üzerinden izler (SPEC §2.1-3, K3).
 *
 * - Bağlı cihaz algılama çalışma zamanı izni gerektirmez.
 * - Bağlı olmayan ancak daha önce eşleştirilmiş Bluetooth ses cihazlarını da
 *   listelemek için Android 12+ cihazlarda `BLUETOOTH_CONNECT` izni kontrol edilir.
 */
object AudioDeviceMonitor {
    private const val TAG = "AudioDeviceMonitor"

    data class DetectedDevice(
        val deviceId: String,
        val deviceName: String,
        val kind: String, // "bluetooth" | "wired" | "usb" | "speaker" | "other"
        val isConnected: Boolean,
        val priority: Int,
    ) {
        fun toMap(): Map<String, Any> = mapOf(
            "deviceId" to deviceId,
            "deviceName" to deviceName,
            "kind" to kind,
            "isConnected" to isConnected,
        )
    }

    interface Listener {
        fun onDevicesChanged(snapshot: Map<String, Any?>, connectedDeviceId: String?)
    }

    private var appContext: Context? = null
    private var audioManager: AudioManager? = null
    private var callback: AudioDeviceCallback? = null
    private var registered = false
    private val listeners = LinkedHashSet<Listener>()
    private var lastKnownConnectedIds: Set<String> = emptySet()

    private val mainHandler = Handler(Looper.getMainLooper())

    @Synchronized
    fun start(context: Context) {
        if (registered) return
        val ctx = context.applicationContext
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        appContext = ctx
        audioManager = am
        lastKnownConnectedIds = readConnectedDevices(am).map { it.deviceId }.toSet()

        val cb = object : AudioDeviceCallback() {
            override fun onAudioDevicesAdded(addedDevices: Array<out AudioDeviceInfo>) {
                handleDeviceChange(addedDevices.toList(), isAddition = true)
            }

            override fun onAudioDevicesRemoved(removedDevices: Array<out AudioDeviceInfo>) {
                handleDeviceChange(emptyList(), isAddition = false)
            }
        }
        callback = cb
        am.registerAudioDeviceCallback(cb, mainHandler)
        registered = true
    }

    @Synchronized
    fun addListener(context: Context, listener: Listener) {
        start(context)
        listeners.add(listener)
    }

    @Synchronized
    fun removeListener(listener: Listener) {
        listeners.remove(listener)
        if (listeners.isEmpty() && !AudioEngine.isServiceRunning) {
            stop()
        }
    }

    @Synchronized
    fun stop() {
        if (!registered) return
        callback?.let { runCatching { audioManager?.unregisterAudioDeviceCallback(it) } }
        callback = null
        registered = false
    }

    fun needsBluetoothPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S) return false
        return context.checkSelfPermission(Manifest.permission.BLUETOOTH_CONNECT) !=
            PackageManager.PERMISSION_GRANTED
    }

    fun getSnapshot(context: Context): Map<String, Any?> {
        val ctx = context.applicationContext
        val am = ctx.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val connected = if (am != null) readConnectedDevices(am) else emptyList()
        val byId = LinkedHashMap<String, DetectedDevice>()
        for (d in connected) {
            val prev = byId[d.deviceId]
            if (prev == null || d.priority > prev.priority) {
                byId[d.deviceId] = d
            }
        }

        // Eşleştirilmiş ancak şu an bağlı olmayan Bluetooth ses cihazlarını ekle (K3)
        for (bonded in readBondedBluetoothAudioDevices(ctx)) {
            if (!byId.containsKey(bonded.deviceId)) {
                byId[bonded.deviceId] = bonded
            }
        }

        val sorted = byId.values.sortedWith(
            compareByDescending<DetectedDevice> { it.isConnected }
                .thenByDescending { it.priority }
                .thenBy { it.deviceName.lowercase() }
        )

        val activeDeviceId = connected.maxByOrNull { it.priority }?.deviceId

        return mapOf(
            "devices" to sorted.map { it.toMap() },
            "activeDeviceId" to activeDeviceId,
            "needsBluetoothPermission" to needsBluetoothPermission(ctx),
        )
    }

    private fun handleDeviceChange(added: List<AudioDeviceInfo>, isAddition: Boolean) {
        val ctx = appContext ?: return
        val am = audioManager ?: return
        val connectedNow = readConnectedDevices(am)
        val connectedIds = connectedNow.map { it.deviceId }.toSet()

        val newlyConnectedId: String? = if (isAddition) {
            val mappedAdded = added.mapNotNull { mapAudioDevice(it) }
            val brandNew = mappedAdded.filter { it.deviceId !in lastKnownConnectedIds }
            brandNew.maxByOrNull { it.priority }?.deviceId
        } else {
            // Harici cihaz çıkarıldıysa ve yalnızca hoparlör kaldıysa hoparlörü bildir
            val hadExternal = lastKnownConnectedIds.any { it != "builtin_speaker" }
            val hasExternal = connectedIds.any { it != "builtin_speaker" }
            if (hadExternal && !hasExternal && "builtin_speaker" in connectedIds) {
                "builtin_speaker"
            } else {
                null
            }
        }

        lastKnownConnectedIds = connectedIds
        val snapshot = getSnapshot(ctx)

        val currentListeners: List<Listener>
        synchronized(this) {
            currentListeners = listeners.toList()
        }

        if (currentListeners.isNotEmpty()) {
            for (l in currentListeners) {
                l.onDevicesChanged(snapshot, newlyConnectedId)
            }
        } else if (newlyConnectedId != null && AudioEngine.isServiceRunning) {
            // Activity kapalıyken arka plan servisi otomatik profili uygular
            if (AudioEngine.applyAutoSwitchIfMatched(newlyConnectedId)) {
                EqualizerForegroundService.updateNotification(ctx)
            }
        }
    }

    private fun readConnectedDevices(am: AudioManager): List<DetectedDevice> {
        val raw = runCatching { am.getDevices(AudioManager.GET_DEVICES_OUTPUTS) }
            .getOrElse { return emptyList() }
        val result = LinkedHashMap<String, DetectedDevice>()
        for (info in raw) {
            val mapped = mapAudioDevice(info) ?: continue
            val existing = result[mapped.deviceId]
            if (existing == null || mapped.priority > existing.priority) {
                result[mapped.deviceId] = mapped
            }
        }
        return result.values.toList()
    }

    private fun mapAudioDevice(info: AudioDeviceInfo): DetectedDevice? {
        if (!info.isSink) return null
        val product = info.productName?.toString()?.trim().orEmpty()
        val address = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.address.trim()
        } else {
            ""
        }
        val validMac = address.isNotEmpty() && address != "00:00:00:00:00:00"

        return when (info.type) {
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_HEARING_AID -> {
                val id = if (validMac) "bt_${address.uppercase()}" else "bt_${slug(product, "a2dp")}"
                val name = product.ifEmpty { "Bluetooth Ses Cihazı" }
                DetectedDevice(id, name, "bluetooth", isConnected = true, priority = 90)
            }
            AudioDeviceInfo.TYPE_BLE_HEADSET,
            AudioDeviceInfo.TYPE_BLE_SPEAKER -> {
                val id = if (validMac) "bt_${address.uppercase()}" else "bt_${slug(product, "ble")}"
                val name = product.ifEmpty { "Bluetooth LE Ses Cihazı" }
                DetectedDevice(id, name, "bluetooth", isConnected = true, priority = 92)
            }
            AudioDeviceInfo.TYPE_WIRED_HEADPHONES,
            AudioDeviceInfo.TYPE_WIRED_HEADSET,
            AudioDeviceInfo.TYPE_LINE_ANALOG,
            AudioDeviceInfo.TYPE_LINE_DIGITAL -> {
                DetectedDevice(
                    deviceId = "wired_headphones",
                    deviceName = "Kablolu Kulaklık",
                    kind = "wired",
                    isConnected = true,
                    priority = 80,
                )
            }
            AudioDeviceInfo.TYPE_USB_HEADSET,
            AudioDeviceInfo.TYPE_USB_DEVICE,
            AudioDeviceInfo.TYPE_USB_ACCESSORY -> {
                val id = "usb_${slug(product, "audio")}"
                val name = if (product.isNotEmpty() && product != Build.MODEL) {
                    product
                } else {
                    "USB Kulaklık / Ses Cihazı"
                }
                DetectedDevice(id, name, "usb", isConnected = true, priority = 85)
            }
            AudioDeviceInfo.TYPE_HDMI,
            AudioDeviceInfo.TYPE_HDMI_ARC -> {
                val id = "hdmi_${slug(product, "out")}"
                val name = if (product.isNotEmpty() && product != Build.MODEL) product else "HDMI Ses Çıkışı"
                DetectedDevice(id, name, "other", isConnected = true, priority = 70)
            }
            AudioDeviceInfo.TYPE_BUILTIN_SPEAKER -> {
                DetectedDevice(
                    deviceId = "builtin_speaker",
                    deviceName = "Telefon Hoparlörü",
                    kind = "speaker",
                    isConnected = true,
                    priority = 10,
                )
            }
            else -> null
        }
    }

    @SuppressLint("MissingPermission")
    private fun readBondedBluetoothAudioDevices(context: Context): List<DetectedDevice> {
        if (needsBluetoothPermission(context)) return emptyList()
        return try {
            val bm = context.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
            val adapter = bm?.adapter ?: return emptyList()
            val bonded = adapter.bondedDevices ?: return emptyList()
            bonded.filter { isAudioBluetoothDevice(it) }.map { dev ->
                val addr = dev.address?.uppercase().orEmpty()
                val name = dev.name?.trim().orEmpty().ifEmpty { "Bluetooth Cihazı" }
                val id = if (addr.isNotEmpty()) "bt_$addr" else "bt_${slug(name, "bonded")}"
                DetectedDevice(id, name, "bluetooth", isConnected = false, priority = 50)
            }
        } catch (t: Throwable) {
            Log.w(TAG, "Eşleştirilmiş Bluetooth cihazları okunamadı: ${t.message}")
            emptyList()
        }
    }

    @SuppressLint("MissingPermission")
    private fun isAudioBluetoothDevice(device: BluetoothDevice): Boolean {
        val btClass = device.bluetoothClass ?: return false
        return btClass.majorDeviceClass == BluetoothClass.Device.Major.AUDIO_VIDEO ||
            btClass.hasService(BluetoothClass.Service.AUDIO) ||
            btClass.hasService(BluetoothClass.Service.RENDER)
    }

    private fun slug(value: String, fallback: String): String {
        val clean = value.lowercase().replace(Regex("[^a-z0-9]+"), "_").trim('_')
        return clean.ifEmpty { fallback }
    }
}
