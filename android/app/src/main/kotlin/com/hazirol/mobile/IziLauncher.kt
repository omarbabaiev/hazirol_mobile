package com.hazirol.mobile

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log

class IziIconReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        // A delayed alarm, reboot or upgrade can skip several expressions.
        try {
            IziLauncher.refresh(context)
        } catch (error: RuntimeException) {
            Log.w("IziLauncher", "Could not refresh launcher icon", error)
        }
    }
}

object IziLauncher {
    private val moods = listOf("IziSad", "IziAngry", "IziSpooky")
    private val names = listOf("IziClassic", "IziWink", "IziStar", "IziCool") + moods

    private fun scheduleStore(context: Context) =
        context.getSharedPreferences("izi_icon_schedule", Context.MODE_PRIVATE)

    private fun pending(context: Context) = PendingIntent.getBroadcast(
        context, 0, Intent(context, IziIconReceiver::class.java), PendingIntent.FLAG_IMMUTABLE
    )

    fun showActive(context: Context, name: String) {
        if (scheduleStore(context).all.isNotEmpty()) schedule(context, emptyMap<String, Long>())
        setLauncherIcon(context, name)
    }

    fun schedule(context: Context, deadlines: Map<*, *>) {
        val editor = scheduleStore(context).edit().clear()
        for (name in moods) {
            val timestamp = deadlines[name] as? Number ?: continue
            editor.putLong(name, timestamp.toLong())
        }
        editor.apply()
        refresh(context)
    }

    fun refresh(context: Context) {
        val store = scheduleStore(context)
        val now = System.currentTimeMillis()
        val deadlines = moods.mapNotNull { name ->
            val at = store.getLong(name, 0L)
            if (at > 0) name to at else null
        }.sortedBy { it.second }

        // A single non-waking, inexact alarm. Never depend on notification
        // permission, study reminders or a running Flutter engine.
        val alarms = context.getSystemService(AlarmManager::class.java)
        val alarm = pending(context)
        val next = deadlines.firstOrNull { it.second > now }
        if (next == null) alarms.cancel(alarm)
        else alarms.set(AlarmManager.RTC, next.second, alarm)

        val due = deadlines.lastOrNull { it.second <= now } ?: return
        setLauncherIcon(context, due.first)
    }

    private fun setLauncherIcon(context: Context, name: String) {
        require(name in names)
        val pm = context.packageManager
        // Enable the destination first on devices without atomic component updates.
        val changes = names.sortedBy { it != name }.mapNotNull { alias ->
            val component = ComponentName(context, "${context.packageName}.$alias")
            val state = pm.getComponentEnabledSetting(component)
            val enabled = state == PackageManager.COMPONENT_ENABLED_STATE_ENABLED ||
                (state == PackageManager.COMPONENT_ENABLED_STATE_DEFAULT && alias == "IziClassic")
            val selected = alias == name
            if (enabled == selected) return@mapNotNull null
            component to if (selected) PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                         else PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }
        if (changes.isEmpty()) return
        if (Build.VERSION.SDK_INT >= 33) {
            pm.setComponentEnabledSettings(changes.map { (component, state) ->
                PackageManager.ComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
            })
        } else {
            for ((component, state) in changes) {
                pm.setComponentEnabledSetting(component, state, PackageManager.DONT_KILL_APP)
            }
        }
    }
}
