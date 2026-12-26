package com.hazirol.mobile

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.Typeface
import android.view.View
import android.widget.RemoteViews

private enum class Mood(val art: Int, val background: Int, val ink: Int, val message: String) {
    MORNING(R.drawable.streak_sun, R.drawable.study_morning, 0xFF702D06.toInt(), "Günə bir sualla başlayaq?"),
    NOON(R.drawable.streak_wait, R.drawable.study_noon, 0xFF712804.toInt(), "Sənin üçün darıxdım!"),
    EVENING(R.drawable.streak_miss, R.drawable.study_evening, 0xFF621C28.toInt(), "Alovu qoruyaq?"),
    NIGHT(R.drawable.streak_moon, R.drawable.study_night, 0xFFFFFFFF.toInt(), "Sabah görüşərik!"),
    FOCUS(R.drawable.streak_read, R.drawable.study_focus, 0xFF05475C.toInt(), "Birlikdə daha bir sual?"),
    FINISH(R.drawable.streak_rush, R.drawable.study_finish, 0xFF762706.toInt(), "Bir az da irəli!"),
    DONE(R.drawable.streak_cool, R.drawable.study_done, 0xFF752801.toInt(), "Alov səndədir!"),
    MILESTONE(R.drawable.streak_cup, R.drawable.study_milestone, 0xFF743101.toInt(), "Bu gün sənin günündür!")
}

private fun mood(hour: Int, solved: Int, goal: Int, streak: Int): Mood = when {
    goal == 0 -> Mood.MORNING
    solved >= goal -> if (streak > 0 && streak % 7 == 0) Mood.MILESTONE else Mood.DONE
    hour < 6 || hour >= 22 -> if (solved == 0) Mood.NIGHT else Mood.FOCUS
    solved > 0 -> if (hour >= 18 || goal - solved <= 2) Mood.FINISH else Mood.FOCUS
    hour < 12 -> Mood.MORNING
    hour < 18 -> Mood.NOON
    else -> Mood.EVENING
}

// Render the seven markers as one RemoteViews image. Bit zero is today.
private fun calendar(today: Int, active: Int, frozen: Int, ink: Int): Bitmap {
    val days = listOf("B.e", "Ç.a", "Ç", "C.a", "C", "Ş", "B")
    val bitmap = Bitmap.createBitmap(560, 140, Bitmap.Config.ARGB_8888)
    val canvas = Canvas(bitmap)
    val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        typeface = Typeface.DEFAULT_BOLD
        textAlign = Paint.Align.CENTER
        textSize = 34f
        strokeCap = Paint.Cap.ROUND
        strokeJoin = Paint.Join.ROUND
    }
    for (i in 0..6) {
        val bit = 1 shl (6 - i)
        val x = i * 80f + 40f
        paint.style = Paint.Style.FILL
        paint.color = ink
        // Epoch day 0 was a Thursday.
        canvas.drawText(days[(today - 6 + i + 3) % 7], x, 38f, paint)
        val protected = frozen and bit != 0
        val checked = active and bit != 0
        paint.color = when {
            protected -> 0xFF139EE8.toInt()
            checked -> 0xFFEF196F.toInt()
            else -> 0x55FFFFFF
        }
        if (checked && !protected && i > 0 && (active and frozen.inv() and (bit shl 1)) != 0) {
            canvas.drawRect(x - 80f, 58f, x, 130f, paint)
        }
        canvas.drawCircle(x, 94f, 36f, paint)
    }
    paint.style = Paint.Style.STROKE
    paint.color = Color.WHITE
    for (i in 0..6) {
        val x = i * 80f + 40f
        if ((active or frozen) and (1 shl (6 - i)) != 0) {
            paint.strokeWidth = 9f
            canvas.drawPath(Path().apply {
                moveTo(x - 12, 94f)
                lineTo(x - 3, 103f)
                lineTo(x + 14, 85f)
            }, paint)
        } else if (i == 6) {
            paint.strokeWidth = 5f
            canvas.drawCircle(x, 94f, 33f, paint)
        }
    }
    return bitmap
}

class StreakWidget : StudyWidget()
class GoalWidget : StudyWidget()

open class StudyWidget : AppWidgetProvider() {
    companion object {
        private const val STORE = "study_widget"

        fun refresh(context: Context, values: Map<*, *>) {
            val editor = context.getSharedPreferences(STORE, 0).edit().clear()
            values.forEach { (key, value) -> editor.putInt(key as String, value as Int) }
            editor.apply()
            StreakWidget().redraw(context)
            GoalWidget().redraw(context)
        }
    }

    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_DATE_CHANGED, Intent.ACTION_TIME_CHANGED -> redraw(context)
            else -> super.onReceive(context, intent)
        }
    }

    internal fun redraw(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        onUpdate(context, manager, manager.getAppWidgetIds(ComponentName(context, javaClass)))
    }

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        if (ids.isEmpty()) return
        val data = context.getSharedPreferences(STORE, 0)
        val baku = System.currentTimeMillis() + 14400000L
        val today = (baku / 86400000L).toInt()
        val hour = (baku / 3600000L % 24).toInt()
        val current = today == data.getInt("day", -1)
        val solved = if (current) data.getInt("solved", 0) else 0
        val goal = data.getInt(if (current) "goal" else "nextGoal", 0)
        val small = this is StreakWidget
        val views = RemoteViews(context.packageName,
            if (small) R.layout.streak_widget else R.layout.goal_widget)
        val age = (today - data.getInt("day", today)).coerceAtLeast(0)
        val suffix = if (age == 0) "" else age.toString()
        val streak = data.getInt("streak$suffix", 0)
        val style = mood(hour, solved, goal, streak)
        val title = when {
            goal == 0 -> "İzi səni gözləyir!"
            solved in 1 until goal && (hour < 6 || hour >= 22) -> "Bu gün də alınır!"
            else -> style.message
        }
        views.setInt(R.id.study_root, "setBackgroundResource", style.background)
        views.setImageViewResource(R.id.study_art, style.art)
        views.setTextColor(R.id.study_title, style.ink)
        val accent = if (style == Mood.NIGHT) 0xFFFF97D0.toInt() else 0xFFBD0048.toInt()
        views.setTextColor(R.id.study_value, accent)
        views.setTextViewText(R.id.study_title, title)
        views.setTextViewText(R.id.study_value, if (goal == 0) "Daxil ol" else "$streak gün")
        if (!small) {
            views.setViewVisibility(R.id.study_week, if (goal == 0) View.GONE else View.VISIBLE)
            if (goal > 0) {
                val week = (data.getInt("week", 0) shl age.coerceAtMost(7)) and 127
                val frozen = data.getInt("frozen$suffix", 0)
                views.setImageViewBitmap(R.id.study_week, calendar(today, week, frozen, style.ink))
                views.setContentDescription(R.id.study_week,
                    "Son 7 gündə ${Integer.bitCount(week)} aktiv, ${Integer.bitCount(frozen)} qorunan gün")
            }
        }
        val launch = Intent.makeMainActivity(ComponentName(context, MainActivity::class.java))
        views.setOnClickPendingIntent(R.id.study_root,
            PendingIntent.getActivity(context, 0, launch, PendingIntent.FLAG_IMMUTABLE))
        manager.updateAppWidget(ids, views)
    }
}
