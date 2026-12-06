package com.example.equalizer_app

import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val METHOD_CHANNEL = "com.example.equalizer_app/audio"
        private const val DEVICE_EVENT_CHANNEL = "com.example.equalizer_app/devices"
        private const val REQ_BLUETOOTH_CONNECT = 2001
        private const val REQ_POST_NOTIFICATIONS = 2002
    }

    private var eventSink: EventChannel.EventSink? = null
    private var deviceListener: AudioDeviceMonitor.Listener? = null
    private var pendingBtResult: MethodChannel.Result? = null
    private var askedNotificationPermission = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result -> handleMethod(call, result) }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, DEVICE_EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    eventSink = events
                    val listener = object : AudioDeviceMonitor.Listener {
                        override fun onDevicesChanged(
                            snapshot: Map<String, Any?>,
                            connectedDeviceId: String?,
                        ) {
                            val payload = HashMap(snapshot)
                            payload["event"] = "devicesChanged"
                            payload["connectedDeviceId"] = connectedDeviceId
                            runOnUiThread { eventSink?.success(payload) }
                        }
                    }
                    deviceListener = listener
                    AudioDeviceMonitor.addListener(applicationContext, listener)
                }

                override fun onCancel(arguments: Any?) {
                    deviceListener?.let { AudioDeviceMonitor.removeListener(it) }
                    deviceListener = null
                    eventSink = null
                }
            })
    }

    override fun onDestroy() {
        deviceListener?.let { AudioDeviceMonitor.removeListener(it) }
        deviceListener = null
        eventSink = null

        val state = AudioEngine.currentState
        if (isFinishing && !(state.enabled && state.keepAliveInBackground)) {
            EqualizerForegroundService.stop(applicationContext)
            AudioEngine.release()
            AudioDeviceMonitor.stop()
        }
        super.onDestroy()
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_BLUETOOTH_CONNECT) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingBtResult?.success(granted)
            pendingBtResult = null

            val snapshot = HashMap(AudioDeviceMonitor.getSnapshot(applicationContext))
            snapshot["event"] = "devicesChanged"
            snapshot["connectedDeviceId"] = null
            eventSink?.success(snapshot)
        }
    }

    private fun handleMethod(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "applyState" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val bands = parseBands(call.argument<List<*>>("bands"))
                val bassBoost = (call.argument<Number>("bassBoost") ?: 0).toInt()
                val virtualizer = (call.argument<Number>("virtualizer") ?: 0).toInt()
                val preamp = (call.argument<Number>("preamp") ?: 0.0).toFloat()
                val balance = (call.argument<Number>("balance") ?: 0.0).toFloat()
                val profileName = call.argument<String>("profileName") ?: "Özel Ayar"
                val keepAlive = call.argument<Boolean>("keepAliveInBackground") ?: true

                AudioEngine.applyState(
                    AudioEngine.State(
                        enabled = enabled,
                        bands = bands,
                        bassBoost = bassBoost,
                        virtualizer = virtualizer,
                        preamp = preamp,
                        balance = balance,
                        profileName = profileName,
                        keepAliveInBackground = keepAlive,
                    )
                )
                if (enabled && keepAlive) maybeRequestNotificationPermission()
                EqualizerForegroundService.sync(
                    applicationContext,
                    shouldRun = enabled && keepAlive,
                    profileName = profileName,
                )
                result.success(AudioEngine.getStatus())
            }

            "setEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val profileName = call.argument<String>("profileName")
                val keepAlive = call.argument<Boolean>("keepAliveInBackground")
                AudioEngine.setEnabled(enabled, profileName, keepAlive)
                val st = AudioEngine.currentState
                if (st.enabled && st.keepAliveInBackground) maybeRequestNotificationPermission()
                EqualizerForegroundService.sync(
                    applicationContext,
                    shouldRun = st.enabled && st.keepAliveInBackground,
                    profileName = st.profileName,
                )
                result.success(AudioEngine.getStatus())
            }

            "setBand" -> {
                val index = (call.argument<Number>("index") ?: -1).toInt()
                val gain = (call.argument<Number>("gain") ?: 0.0).toFloat()
                AudioEngine.setBand(index, gain)
                result.success(null)
            }

            "setBassBoost" -> {
                val strength = (call.argument<Number>("strength") ?: 0).toInt()
                AudioEngine.setBassBoost(strength)
                result.success(null)
            }

            "setVirtualizer" -> {
                val strength = (call.argument<Number>("strength") ?: 0).toInt()
                AudioEngine.setVirtualizer(strength)
                result.success(null)
            }

            "setPreampAndBalance" -> {
                val preamp = (call.argument<Number>("preamp") ?: 0.0).toFloat()
                val balance = (call.argument<Number>("balance") ?: 0.0).toFloat()
                AudioEngine.setPreampAndBalance(preamp, balance)
                result.success(null)
            }

            "setKeepAlive" -> {
                val keepAlive = call.argument<Boolean>("keepAlive") ?: true
                val enabled = call.argument<Boolean>("enabled") ?: AudioEngine.currentState.enabled
                val profileName = call.argument<String>("profileName")
                    ?: AudioEngine.currentState.profileName
                AudioEngine.updateKeepAlive(keepAlive, profileName)
                if (enabled && keepAlive) maybeRequestNotificationPermission()
                val running = EqualizerForegroundService.sync(
                    applicationContext,
                    shouldRun = enabled && keepAlive,
                    profileName = profileName,
                )
                result.success(running)
            }

            "getStatus" -> {
                result.success(AudioEngine.getStatus())
            }

            "consumePendingSync" -> {
                result.success(AudioEngine.consumePendingSync())
            }

            "getAudioDevices" -> {
                result.success(AudioDeviceMonitor.getSnapshot(applicationContext))
            }

            "requestBluetoothPermission" -> {
                if (Build.VERSION.SDK_INT < Build.VERSION_CODES.S ||
                    !AudioDeviceMonitor.needsBluetoothPermission(applicationContext)
                ) {
                    result.success(true)
                    return
                }
                pendingBtResult?.success(false)
                pendingBtResult = result
                requestPermissions(
                    arrayOf(Manifest.permission.BLUETOOTH_CONNECT),
                    REQ_BLUETOOTH_CONNECT,
                )
            }

            "syncAutoSwitchRules" -> {
                val rawRules = call.argument<Map<*, *>>("rules") ?: emptyMap<Any, Any>()
                val parsed = LinkedHashMap<String, AudioEngine.AutoSwitchRule>()
                for ((k, v) in rawRules) {
                    val deviceId = k as? String ?: continue
                    val map = v as? Map<*, *> ?: continue
                    val profileId = map["profileId"] as? String ?: continue
                    val profileName = map["profileName"] as? String ?: "Özel Ayar"
                    parsed[deviceId] = AudioEngine.AutoSwitchRule(
                        profileId = profileId,
                        profileName = profileName,
                        bands = parseBands(map["bands"] as? List<*>),
                        bassBoost = ((map["bassBoost"] as? Number) ?: 0).toInt(),
                        virtualizer = ((map["virtualizer"] as? Number) ?: 0).toInt(),
                        preamp = ((map["preamp"] as? Number) ?: 0.0).toFloat(),
                        balance = ((map["balance"] as? Number) ?: 0.0).toFloat(),
                    )
                }
                AudioEngine.setAutoSwitchRules(parsed)
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    private fun maybeRequestNotificationPermission() {
        if (askedNotificationPermission) return
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return
        if (checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return
        }
        askedNotificationPermission = true
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQ_POST_NOTIFICATIONS)
    }

    private fun parseBands(raw: List<*>?): FloatArray {
        val out = FloatArray(10) { 0f }
        if (raw == null) return out
        for (i in 0 until minOf(10, raw.size)) {
            out[i] = ((raw[i] as? Number) ?: 0.0).toFloat()
        }
        return out
    }
}
