package ear.buds.tray

import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import kotlin.math.roundToInt
import skip.foundation.ProcessInfo

private const val SAMPLE_RATE = 48000
private const val FRAME_BYTES = 4

class AudioOutput {
    private val manager =
        ProcessInfo.processInfo.androidContext.getSystemService(AudioManager::class.java)
    private val attributes = AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build()
    private val focus =
        AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
            .setAudioAttributes(attributes)
            .setOnAudioFocusChangeListener { if (it < 0) stop() }
            .build()
    private val removal =
        object : AudioDeviceCallback() {
            override fun onAudioDevicesRemoved(removedDevices: Array<AudioDeviceInfo>) {
                if (removedDevices.any { it.id == track?.preferredDevice?.id }) stop()
            }
        }
    private var track: AudioTrack? = null

    val isPlaying: Boolean
        get() = track != null

    fun play(address: String, samples: ByteArray, isLooping: Boolean): Boolean {
        stop()
        val device = output(address) ?: return false
        val format =
            AudioFormat.Builder()
                .setSampleRate(SAMPLE_RATE)
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                .build()
        val track =
            AudioTrack.Builder()
                .setAudioAttributes(attributes)
                .setAudioFormat(format)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .setBufferSizeInBytes(samples.size)
                .build()
        track.write(samples, 0, samples.size)
        if (isLooping) track.setLoopPoints(0, samples.size / FRAME_BYTES, -1)
        track.setPreferredDevice(device)
        manager.requestAudioFocus(focus)
        manager.registerAudioDeviceCallback(removal, null)
        track.play()
        this.track = track
        return true
    }

    fun stop() {
        val playing = track ?: return
        track = null
        manager.unregisterAudioDeviceCallback(removal)
        manager.abandonAudioFocusRequest(focus)
        playing.release()
    }

    fun volume(address: String): Double? {
        output(address) ?: return null
        val level = manager.getStreamVolume(AudioManager.STREAM_MUSIC).toDouble()
        return level / manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
    }

    fun setVolume(level: Double) {
        val max = manager.getStreamMaxVolume(AudioManager.STREAM_MUSIC)
        manager.setStreamVolume(AudioManager.STREAM_MUSIC, (level * max).roundToInt(), 0)
    }

    private fun output(address: String) =
        manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).firstOrNull {
            it.type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP &&
                it.address.equals(address.replace('-', ':'), ignoreCase = true)
        }
}
