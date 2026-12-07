package com.afterburners.rapidrx

import android.Manifest
import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.SmsManager
import android.util.Log
import androidx.core.content.ContextCompat
import org.json.JSONArray

/**
 * The caretaker's SMS at +75, sent by the phone itself so it works with the
 * app closed. At fire time the receiver reads the dose log straight from the
 * app's shared_preferences file and sends nothing if the slot was fully taken.
 */
object CaretakerSms {
    const val CHANNEL = "rapidrx/caretaker_sms"
    private const val TAG = "CaretakerSms"
    private const val SLOTS = 4

    fun canSend(context: Context) =
        ContextCompat.checkSelfPermission(context, Manifest.permission.SEND_SMS) ==
            PackageManager.PERMISSION_GRANTED

    /** A full replace, like the dose alarms: every slot's alert is cancelled first. */
    fun schedule(context: Context, phone: String?, alerts: List<Map<String, Any>>): Boolean {
        val am = context.getSystemService(AlarmManager::class.java)
        for (id in 0 until SLOTS) am.cancel(intent(context, id, null))
        if (phone.isNullOrBlank()) return false
        for (a in alerts) {
            val id = (a["id"] as Number).toInt()
            val at = (a["at"] as Number).toLong()
            val pi = intent(context, id, Intent(context, CaretakerSmsReceiver::class.java).apply {
                putExtra("phone", phone)
                putExtra("key", a["key"] as String)
                putExtra("text", a["text"] as String)
            })
            val exact = Build.VERSION.SDK_INT < 31 || am.canScheduleExactAlarms()
            if (exact) am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
            else am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
        return canSend(context)
    }

    private fun intent(context: Context, id: Int, extras: Intent?): PendingIntent =
        PendingIntent.getBroadcast(
            context, 7500 + id,
            extras ?: Intent(context, CaretakerSmsReceiver::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

    /** True when the dose log says every medicine in this slot was taken. */
    fun fullyTaken(context: Context, key: String): Boolean {
        val (date, slot) = key.split("|").let { it[0] to it[1] }
        val raw = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getString("flutter.dose_logs", null) ?: return false
        return try {
            val logs = JSONArray(raw)
            (0 until logs.length()).any {
                val l = logs.getJSONObject(it)
                l.optString("date") == date && l.optString("slot") == slot &&
                    l.optBoolean("complete", true)
            }
        } catch (e: Exception) {
            Log.w(TAG, "dose log unreadable; sending the alert", e)
            false
        }
    }

    fun send(context: Context, phone: String, text: String) {
        val sms = if (Build.VERSION.SDK_INT >= 31) context.getSystemService(SmsManager::class.java)
        else @Suppress("DEPRECATION") SmsManager.getDefault()
        sms.sendMultipartTextMessage(phone, null, sms.divideMessage(text), null, null)
    }
}

class CaretakerSmsReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val phone = intent.getStringExtra("phone") ?: return
        val key = intent.getStringExtra("key") ?: return
        val text = intent.getStringExtra("text") ?: return
        if (CaretakerSms.fullyTaken(context, key)) return
        if (!CaretakerSms.canSend(context)) {
            Log.w("CaretakerSms", "SEND_SMS not granted; alert for $key not sent")
            return
        }
        try {
            CaretakerSms.send(context, phone, text)
        } catch (e: Exception) {
            Log.e("CaretakerSms", "SMS for $key failed", e)
        }
    }
}
