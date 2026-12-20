package com.nida.ezan_vakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.Path
import android.graphics.PorterDuff
import android.graphics.PorterDuffXfermode
import android.graphics.Rect
import android.graphics.RectF
import android.graphics.Typeface
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.ceil

class CamiMiniWidgetProvider : HomeWidgetProvider() {

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_MINI_YENILE) {
            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(
                    ComponentName(context, CamiMiniWidgetProvider::class.java)
                )
                val prefs = HomeWidgetPlugin.getData(context)
                if (ids.isNotEmpty()) {
                    onUpdate(context, mgr, ids, prefs)
                }
            } catch (_: Exception) {}
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        try {
            val pkg = context.packageName
            val tumVakitlerJson = widgetData.getString("tum_vakitler_json", "{}") ?: "{}"
            val jsonObj = try {
                JSONObject(tumVakitlerJson)
            } catch (_: Exception) {
                JSONObject()
            }

            val nowMs = System.currentTimeMillis()
            val hedefMs = hesaplaSonrakiHedefMs(
                jsonObj,
                widgetData.getLong("hedef_epoch_ms", 0L),
                nowMs
            )
            val kayitliSure = widgetData.getString("kalan_sure", "") ?: ""
            val kayitliDakika = widgetData.getInt("kalan_dakika", -1)

            val kalanMs = when {
                hedefMs > nowMs -> hedefMs - nowMs
                kayitliSure.isNotEmpty() -> sureMetniniMilisaniyeyeCevir(kayitliSure, kayitliDakika)
                kayitliDakika > 0 -> kayitliDakika * 60_000L
                else -> 0L
            }
            val baseElapsed = SystemClock.elapsedRealtime() + kalanMs

            val kalanDakika = if (kalanMs > 0L) {
                ceil(kalanMs / 60000.0).toInt()
            } else if (kayitliDakika >= 0) {
                kayitliDakika
            } else {
                0
            }

            val dolulukOrani = (kalanDakika.coerceIn(0, 60) / 60f)
            val camiBitmap = camiIcDolumBitmapOlustur(
                genislikPx = 160,
                yukseklikPx = 140,
                dolulukOrani = dolulukOrani,
                kalanDakika = kalanDakika
            )

            val layoutId = context.resources.getIdentifier("ezan_mini_widget", "layout", pkg)
            val rootId = context.resources.getIdentifier("mini_widget_root", "id", pkg)
            val gorselId = context.resources.getIdentifier("mini_cami_dolum_gorsel", "id", pkg)
            val ikonId = context.resources.getIdentifier("mini_cami_ikon", "id", pkg)
            val metinId = context.resources.getIdentifier("mini_dakika_metin", "id", pkg)
            val chronoId = context.resources.getIdentifier("mini_chronometer", "id", pkg)

            if (layoutId != 0 && appWidgetIds.isNotEmpty()) {
                for (id in appWidgetIds) {
                    val views = RemoteViews(pkg, layoutId)
                    if (rootId != 0) {
                        views.setViewVisibility(rootId, View.VISIBLE)
                    }
                    if (gorselId != 0) {
                        views.setViewVisibility(gorselId, View.VISIBLE)
                        views.setImageViewBitmap(gorselId, camiBitmap)
                    }
                    if (ikonId != 0) {
                        views.setViewVisibility(ikonId, View.GONE)
                    }
                    if (metinId != 0) {
                        views.setViewVisibility(metinId, View.GONE)
                    }
                    if (chronoId != 0) {
                        views.setViewVisibility(chronoId, View.VISIBLE)
                        views.setTextColor(chronoId, Color.parseColor("#FBBF24"))
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            views.setChronometerCountDown(chronoId, true)
                        }
                        views.setChronometer(chronoId, baseElapsed, null, kalanMs > 0L)
                    }
                    appWidgetManager.updateAppWidget(id, views)
                }
            }

            if (hedefMs > nowMs) {
                dakikalikAlarmKur(context, (nowMs + 60_000L).coerceAtMost(hedefMs))
            }
        } catch (_: Exception) {}
    }

    private fun sureMetniniMilisaniyeyeCevir(sure: String, yedekDakika: Int): Long {
        val parcalar = sure.trim().split(":")
        if (parcalar.size == 3) {
            val s = parcalar[0].toLongOrNull() ?: 0L
            val d = parcalar[1].toLongOrNull() ?: 0L
            val sn = parcalar[2].toLongOrNull() ?: 0L
            val toplamMs = ((s * 3600L) + (d * 60L) + sn) * 1000L
            if (toplamMs > 0L) return toplamMs
        } else if (parcalar.size == 2) {
            val d = parcalar[0].toLongOrNull() ?: 0L
            val sn = parcalar[1].toLongOrNull() ?: 0L
            val toplamMs = ((d * 60L) + sn) * 1000L
            if (toplamMs > 0L) return toplamMs
        }
        return if (yedekDakika > 0) yedekDakika * 60_000L else 0L
    }

    private fun camiIcDolumBitmapOlustur(
        genislikPx: Int,
        yukseklikPx: Int,
        dolulukOrani: Float,
        kalanDakika: Int
    ): Bitmap {
        val bitmap = Bitmap.createBitmap(genislikPx, yukseklikPx, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val w = genislikPx.toFloat()
        val h = yukseklikPx.toFloat()

        val camiYolu = Path().apply {
            val tabanY = h * 0.92f
            val govdeUstY = h * 0.55f
            val solMinareX = w * 0.14f
            val sagMinareX = w * 0.86f
            val minareGenislik = w * 0.06f

            moveTo(w * 0.06f, tabanY)
            lineTo(w * 0.94f, tabanY)
            lineTo(w * 0.94f, tabanY - h * 0.06f)

            lineTo(sagMinareX + minareGenislik, tabanY - h * 0.06f)
            lineTo(sagMinareX + minareGenislik, h * 0.24f)
            lineTo(sagMinareX, h * 0.10f)
            lineTo(sagMinareX - minareGenislik, h * 0.24f)
            lineTo(sagMinareX - minareGenislik, govdeUstY)

            lineTo(w * 0.72f, govdeUstY)
            cubicTo(w * 0.72f, h * 0.38f, w * 0.58f, h * 0.30f, w * 0.50f, h * 0.25f)
            cubicTo(w * 0.42f, h * 0.30f, w * 0.28f, h * 0.38f, w * 0.28f, govdeUstY)

            lineTo(solMinareX + minareGenislik, govdeUstY)
            lineTo(solMinareX + minareGenislik, h * 0.24f)
            lineTo(solMinareX, h * 0.10f)
            lineTo(solMinareX - minareGenislik, h * 0.24f)
            lineTo(solMinareX - minareGenislik, tabanY - h * 0.06f)
            lineTo(w * 0.06f, tabanY - h * 0.06f)
            close()
        }

        // Zemin: koyu lacivert-siyah, doluluk oranına göre altın/beyaz dolum
        val bosDolgu = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.parseColor("#1E293B")
            style = Paint.Style.FILL
        }
        canvas.drawPath(camiYolu, bosDolgu)

        val oran = dolulukOrani.coerceIn(0f, 1f)
        val icUstY = h * 0.25f
        val icAltY = h * 0.92f
        val icYukseklik = icAltY - icUstY
        val dolumBaslangicY = icAltY - (icYukseklik * oran)

        if (oran > 0f) {
            canvas.save()
            canvas.clipPath(camiYolu)

            val doluAlanPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#FBBF24")
                style = Paint.Style.FILL
            }
            canvas.drawRect(
                RectF(0f, dolumBaslangicY, w, icAltY),
                doluAlanPaint
            )

            val ayiriciCizgi = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                strokeWidth = 3.5f
                style = Paint.Style.STROKE
                xfermode = PorterDuffXfermode(PorterDuff.Mode.SRC_OVER)
            }
            canvas.drawLine(w * 0.14f, dolumBaslangicY, w * 0.86f, dolumBaslangicY, ayiriciCizgi)

            canvas.restore()
        }

        // Cami dış çerçevesi
        val beyazCerceve = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = 4.0f
            strokeJoin = Paint.Join.ROUND
        }
        canvas.drawPath(camiYolu, beyazCerceve)

        // Silüet içi sayaç (dakika)
        val guvenliDakika = kalanDakika.coerceAtLeast(0)
        val icMetin = "$guvenliDakika"
        val yaziBoyutu = when {
            guvenliDakika >= 100 -> h * 0.24f
            guvenliDakika >= 10 -> h * 0.30f
            else -> h * 0.33f
        }
        val metinMerkezX = w * 0.50f
        val metinMerkezY = h * 0.70f

        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = yaziBoyutu
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            style = Paint.Style.STROKE
            strokeWidth = 8.5f
            strokeJoin = Paint.Join.ROUND
            color = Color.parseColor("#05070C")
        }

        val fillPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = yaziBoyutu
            typeface = Typeface.create(Typeface.SANS_SERIF, Typeface.BOLD)
            textAlign = Paint.Align.CENTER
            style = Paint.Style.FILL
            color = Color.WHITE
        }

        val textBounds = Rect()
        fillPaint.getTextBounds(icMetin, 0, icMetin.length, textBounds)
        val baselineY = metinMerkezY + (textBounds.height() / 2f) - textBounds.bottom

        canvas.save()
        canvas.clipPath(camiYolu)
        canvas.drawText(icMetin, metinMerkezX, baselineY, strokePaint)
        canvas.drawText(icMetin, metinMerkezX, baselineY, fillPaint)
        canvas.restore()

        return bitmap
    }

    private fun hesaplaSonrakiHedefMs(jsonObj: JSONObject, yedekHedefMs: Long, nowMs: Long): Long {
        val sirali = listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
        val zamanlar = mutableListOf<Long>()

        for (ad in sirali) {
            val parts = jsonObj.optString(ad, "").split(":")
            if (parts.size >= 2) {
                val h = parts[0].trim().toIntOrNull()
                val m = parts[1].trim().toIntOrNull()
                if (h != null && m != null) {
                    val cal = Calendar.getInstance().apply {
                        set(Calendar.HOUR_OF_DAY, h)
                        set(Calendar.MINUTE, m)
                        set(Calendar.SECOND, 0)
                        set(Calendar.MILLISECOND, 0)
                    }
                    zamanlar.add(cal.timeInMillis)
                }
            }
        }

        if (zamanlar.isNotEmpty()) {
            for (ms in zamanlar) {
                if (ms > nowMs) return ms
            }
            return zamanlar.first() + 24L * 60L * 60L * 1000L
        }
        return yedekHedefMs
    }

    private fun dakikalikAlarmKur(context: Context, triggerAtMs: Long) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, CamiMiniWidgetProvider::class.java).apply {
            action = ACTION_MINI_YENILE
        }
        val pi = PendingIntent.getBroadcast(
            context,
            902,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            } else {
                am.set(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
            }
        } catch (_: Exception) {}
    }

    companion object {
        const val ACTION_MINI_YENILE = "com.nida.ezan_vakti.ACTION_MINI_YENILE"
    }
}