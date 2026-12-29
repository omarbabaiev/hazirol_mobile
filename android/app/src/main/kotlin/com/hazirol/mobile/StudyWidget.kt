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
    WELCOME(R.drawable.izi_map_wave, R.drawable.study_welcome, 0xFF602A13.toInt(), "İzi səni gözləyir!"),
    MORNING(R.drawable.streak_sun, R.drawable.study_morning, 0xFF622813.toInt(), "Bir sual həll edək?"),
    NOON(R.drawable.streak_wait, R.drawable.study_noon, 0xFF123B62.toInt(), "Məşq vaxtıdır!"),
    EVENING(R.drawable.streak_miss, R.drawable.study_evening, 0xFF601A34.toInt(), "Seriyanı qoru!"),
    NIGHT(R.drawable.streak_moon, R.drawable.study_night, 0xFFFFFFFF.toInt(), "Son bir sual?"),
    SLEEP(R.drawable.izi_map_sleep, R.drawable.study_sleep, 0xFFFFFFFF.toInt(), "Şirin yuxular!"),
    FOCUS(R.drawable.streak_read, R.drawable.study_focus, 0xFF064754.toInt(), "Davam edək!"),
    FINISH(R.drawable.streak_rush, R.drawable.study_finish, 0xFF67260A.toInt(), "Az qaldı!"),
    FIRST(R.drawable.izi_map_star, R.drawable.study_first, 0xFF0B4938.toInt(), "Seriya başladı!"),
    DONE(R.drawable.streak_cool, R.drawable.study_done, 0xFF074935.toInt(), "Hədəfə çatdın!"),
    MILESTONE(R.drawable.streak_cup, R.drawable.study_milestone, 0xFF662907.toInt(), "Möhtəşəm seriya!"),
}

private fun mood(hour: Int, solved: Int, goal: Int, streak: Int): Mood = when {
    goal == 0 -> Mood.WELCOME
    solved >= goal -> when {
        streak == 1 -> Mood.FIRST
        // Match the milestones shown on the in-app streak calendar.
        streak in listOf(7, 14, 30, 50, 100, 180, 365) ||
            (streak > 365 && streak % 100 == 0) -> Mood.MILESTONE
        else -> Mood.DONE
    }
    hour < 6 && solved == 0 -> Mood.SLEEP
    hour >= 22 && solved == 0 -> Mood.NIGHT
    solved > 0 -> if (goal - solved <= 2) Mood.FINISH else Mood.FOCUS
    hour < 12 -> Mood.MORNING
    hour < 18 || streak == 0 -> Mood.NOON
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
            protected -> 0xFF087DC0.toInt()
            checked -> 0xFFDB165F.toInt()
            else -> 0x6BFFFFFF
        }
        canvas.drawCircle(x, 94f, 34f, paint)
        paint.style = Paint.Style.STROKE
        paint.color = Color.WHITE
        if (protected) {
            paint.strokeWidth = 6f
            canvas.save()
            repeat(6) {
                canvas.drawLine(x, 94f, x, 73f, paint)
                canvas.drawLine(x - 7, 78f, x, 84f, paint)
                canvas.drawLine(x + 7, 78f, x, 84f, paint)
                canvas.rotate(60f, x, 94f)
            }
            canvas.restore()
        } else if (checked) {
            paint.strokeWidth = 9f
            canvas.drawPath(Path().apply {
                moveTo(x - 12, 94f)
                lineTo(x - 3, 103f)
                lineTo(x + 14, 85f)
            }, paint)
        }
        if (i == 6) {
            paint.strokeWidth = 5f
            canvas.drawCircle(x, 94f, 32f, paint)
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
        val left = goal - solved
        val title = if (solved > 0 && left in 1..2) "Son $left sual!" else style.message
        val visibility = if (goal > 0) View.VISIBLE else View.GONE
        views.setViewVisibility(R.id.study_flame, visibility)
        views.setViewVisibility(R.id.study_progress_row, visibility)
        if (goal > 0) {
            views.setProgressBar(R.id.study_progress, goal, solved.coerceIn(0, goal), false)
            views.setContentDescription(R.id.study_progress, "Gündəlik hədəf, $goal sualdan $solved")
            if (!small) {
                views.setTextViewText(R.id.study_count, "$solved/$goal")
                views.setTextColor(R.id.study_count, style.ink)
            }
        }
        views.setInt(R.id.study_root, "setBackgroundResource", style.background)
        views.setImageViewResource(R.id.study_art, style.art)
        views.setTextColor(R.id.study_title, style.ink)
        val accent = if (style.ink == Color.WHITE) 0xFFFF97D0.toInt() else 0xFFA50749.toInt()
        views.setTextColor(R.id.study_value, accent)
        views.setTextViewText(R.id.study_title, title)
        views.setTextViewText(R.id.study_value, if (goal == 0) "Daxil ol" else "$streak gün")
        if (!small) {
            views.setViewVisibility(R.id.study_week, visibility)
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
