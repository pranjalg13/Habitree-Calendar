package io.github.pranjalg13.habitree

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.SizeF
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import java.time.LocalDate
import org.json.JSONException
import org.json.JSONObject

/**
 * Shows today's progress and the tree. Every word and number was prepared by the app, for
 * today and the days after it (see lib/services/home_widget.dart), so nothing is worked out
 * here and the widget is right after midnight even if the app is never opened.
 */
class HabitreeWidget : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == Intent.ACTION_TIME_CHANGED ||
            intent.action == Intent.ACTION_TIMEZONE_CHANGED
        ) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, HabitreeWidget::class.java))
            onUpdate(context, manager, ids)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        for (id in appWidgetIds) {
            appWidgetManager.updateAppWidget(id, draw(context, appWidgetManager, id, widgetData))
        }
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        val data = HomeWidgetPlugin.getData(context)
        appWidgetManager.updateAppWidget(
            appWidgetId,
            draw(context, appWidgetManager, appWidgetId, data),
        )
    }

    private fun draw(
        context: Context,
        manager: AppWidgetManager,
        id: Int,
        data: SharedPreferences,
    ): RemoteViews {
        val drawer = Drawer(context, data)
        // From Android 12 the launcher holds every size and switches between them itself.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val sizes = mutableMapOf(
                SizeF(110f, 110f) to drawer.small(),
                SizeF(220f, 110f) to drawer.wide(),
            )
            if (drawer.hasNames) {
                for (rows in 2..7) sizes[SizeF(200f, tallHeight(rows).toFloat())] = drawer.tall(rows)
            }
            return RemoteViews(sizes)
        }
        val options = manager.getAppWidgetOptions(id)
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250)
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 110)
        return when {
            drawer.hasNames && width >= 200 && height >= tallHeight(2) ->
                drawer.tall((height - TALL_FRAME) / ROW)
            width >= 220 -> drawer.wide()
            else -> drawer.small()
        }
    }

    private companion object {
        const val ROW = 48
        const val TALL_FRAME = 10 + 36 + 48
        fun tallHeight(rows: Int) = TALL_FRAME + rows * ROW
    }
}

private class Drawer(private val context: Context, private val data: SharedPreferences) {
    private val today = LocalDate.now().toEpochDay()
    private val plan: JSONObject? = try {
        data.getString("plan", null)?.let(::JSONObject)
    } catch (e: JSONException) {
        null
    }

    /** Null before the first use, or when the prepared days have run out. */
    private val day: JSONObject? = plan?.optJSONObject("days")?.optJSONObject("$today")
    private val habits = day?.optJSONArray("habits")
    private val done = day?.optInt("done") ?: 0
    private val total = day?.optInt("total") ?: 0
    private val line = day?.optString("line") ?: context.getString(R.string.widget_open)
    private val stage = day?.optString("stage") ?: ""

    val hasNames get() = habits != null && habits.length() > 0

    private val openToday: PendingIntent = HomeWidgetLaunchIntent.getActivity(
        context,
        MainActivity::class.java,
        Uri.parse("habitree://today"),
    )

    private fun start(layout: Int) = RemoteViews(context.packageName, layout).apply {
        setOnClickPendingIntent(android.R.id.background, openToday)
    }

    fun small() = start(R.layout.widget_small).apply {
        setTextViewText(R.id.line, if (total > 0) "$done/$total" else line)
        if (total == 0) setFloat(R.id.line, "setTextSize", 15f)
        setContentDescription(android.R.id.background, "$line. $stage")
        tree(this)
    }

    fun wide() = start(R.layout.widget_wide).apply {
        setTextViewText(R.id.line, line)
        setTextViewText(R.id.stage, stage)
        leaves(this)
        tree(this)
    }

    fun tall(rows: Int) = start(R.layout.widget_tall).apply {
        setTextViewText(R.id.line, line)
        setTextViewText(R.id.more, plan?.optString("more"))
        leaves(this)
        removeAllViews(R.id.habits)
        var all = List(habits!!.length()) { habits.getJSONObject(it) }
        // When they do not all fit, the ones still to do come first.
        if (all.size > rows) all = all.sortedBy { it.getBoolean("done") }
        for (habit in all.take(rows)) addView(R.id.habits, habitRow(habit))
    }

    private fun habitRow(habit: JSONObject): RemoteViews {
        val name = habit.getString("name")
        val isDone = habit.getBoolean("done")
        val uri = Uri.Builder().scheme("habitree").authority("tick")
            .appendQueryParameter("id", habit.getString("id"))
            .appendQueryParameter("day", "$today")
            .appendQueryParameter("done", if (isDone) "0" else "1")
            .build()
        val state = context.getString(if (isDone) R.string.widget_done else R.string.widget_not_done)
        return RemoteViews(context.packageName, R.layout.widget_habit).apply {
            setTextViewText(R.id.name, name)
            setImageViewResource(
                R.id.box,
                if (isDone) R.drawable.widget_box_on else R.drawable.widget_box_off,
            )
            setContentDescription(R.id.habit, "$name, $state")
            setOnClickPendingIntent(
                R.id.habit,
                HomeWidgetBackgroundIntent.getBroadcast(context, uri),
            )
        }
    }

    private fun leaves(views: RemoteViews) {
        views.removeAllViews(R.id.leaves)
        val show = total in 1..7
        views.setViewVisibility(R.id.leaves, if (show) View.VISIBLE else View.GONE)
        if (!show) return
        for (i in 0 until total) {
            val leaf = RemoteViews(context.packageName, R.layout.widget_leaf)
            leaf.setImageViewResource(
                R.id.leaf,
                if (i < done) R.drawable.widget_leaf_on else R.drawable.widget_leaf_off,
            )
            views.addView(R.id.leaves, leaf)
        }
    }

    private val light by lazy { picture("tree-light") }
    private val dark by lazy { picture("tree-dark") }

    private fun picture(key: String) =
        data.getString(key, null)?.let(BitmapFactory::decodeFile)

    private fun tree(views: RemoteViews) {
        val day = light ?: return
        val night = dark ?: day
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            views.setIcon(
                R.id.tree,
                "setImageIcon",
                Icon.createWithBitmap(day),
                Icon.createWithBitmap(night),
            )
        } else {
            val mode = context.resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
            views.setImageViewBitmap(
                R.id.tree,
                if (mode == Configuration.UI_MODE_NIGHT_YES) night else day,
            )
        }
    }
}
