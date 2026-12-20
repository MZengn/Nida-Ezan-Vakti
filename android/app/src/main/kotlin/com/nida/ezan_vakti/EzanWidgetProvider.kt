package com.nida.ezan_vakti

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Build
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.util.Calendar
import kotlin.math.ceil

class EzanWidgetProvider : HomeWidgetProvider() {

    private data class VakitSatir(
        val ad: String,
        val rowName: String,
        val lblName: String,
        val valName: String
    )

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_VAKIT_GECIS_YENILE) {
            try {
                val mgr = AppWidgetManager.getInstance(context)
                val ids = mgr.getAppWidgetIds(
                    ComponentName(context, EzanWidgetProvider::class.java)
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
            val sehir = widgetData.getString("sehir", "Malatya") ?: "Malatya"
            val tumVakitlerJson = widgetData.getString("tum_vakitler_json", "{}") ?: "{}"

            val bgColor = parseColorSafe(
                widgetData.getString("tema_bg_hex", null),
                Color.parseColor("#0F172A")
            )
            val cardColor = parseColorSafe(
                widgetData.getString("tema_card_hex", null),
                Color.parseColor("#1E293B")
            )
            val accentColor = parseColorSafe(
                widgetData.getString("tema_accent_hex", null),
                Color.parseColor("#FBBF24")
            )
            val textColor = parseColorSafe(
                widgetData.getString("tema_text_hex", null),
                Color.WHITE
            )

            val jsonObj = try {
                JSONObject(tumVakitlerJson)
            } catch (_: Exception) {
                JSONObject()
            }

            val durum = hesaplaCanliVakitDurumu(jsonObj)
            val aktifVakit = durum.aktifVakit.ifEmpty {
                widgetData.getString("aktif_vakit", "") ?: ""
            }
            val sonrakiVakit = durum.sonrakiVakit.ifEmpty {
                widgetData.getString("sonraki_vakit", "İmsak") ?: "İmsak"
            }
            val hedefEpochMs = if (durum.hedefEpochMs > 0L) {
                durum.hedefEpochMs
            } else {
                widgetData.getLong("hedef_epoch_ms", 0L)
            }

            val nowMs = System.currentTimeMillis()
            val kayitliSure = widgetData.getString("kalan_sure", "") ?: ""
            val kayitliDakika = widgetData.getInt("kalan_dakika", -1)

            val kalanMs = when {
                hedefEpochMs > nowMs -> hedefEpochMs - nowMs
                kayitliSure.isNotEmpty() -> sureMetniniMilisaniyeyeCevir(kayitliSure, kayitliDakika)
                kayitliDakika > 0 -> kayitliDakika * 60_000L
                else -> 0L
            }
            val baseElapsed = SystemClock.elapsedRealtime() + kalanMs

            val hesaplananDakika = if (kalanMs > 0L) {
                ceil(kalanMs / 60000.0).toInt()
            } else {
                0
            }
            val kalanDakika = if (kalanMs > 0L || hedefEpochMs > 0L) {
                hesaplananDakika
            } else if (kayitliDakika >= 0) {
                kayitliDakika
            } else {
                0
            }

            val son60DkAktif =
                kalanDakika in 0..60 && (kalanMs > 0L || hedefEpochMs > 0L || kayitliDakika >= 0)
            val kayitliEtiket = widgetData.getString("kalan_dakika_etiketi", "") ?: ""
            val dakikaEtiketi = if (kalanMs > 0L || hedefEpochMs > 0L || kayitliDakika < 0) {
                dakikaEtiketiOlustur(kalanDakika)
            } else {
                kayitliEtiket.ifEmpty { dakikaEtiketiOlustur(kalanDakika) }
            }

            val layoutId = resId(context, "ezan_widget", "layout", pkg)
            if (layoutId != 0 && appWidgetIds.isNotEmpty()) {
                val rootId = resId(context, "widget_root", "id", pkg)
                val baslikId = resId(context, "widget_sehir_baslik", "id", pkg)
                val dakikaRozetId = resId(context, "widget_dakika_rozet", "id", pkg)
                val rozetId = resId(context, "widget_aktif_rozet", "id", pkg)
                val chronoId = resId(context, "widget_chronometer", "id", pkg)
                val cami60DkId = resId(context, "widget_cami_60dk", "id", pkg)

                val satirlar = listOf(
                    VakitSatir("İmsak", "row_imsak", "lbl_imsak", "val_imsak"),
                    VakitSatir("Güneş", "row_gunes", "lbl_gunes", "val_gunes"),
                    VakitSatir("Öğle", "row_ogle", "lbl_ogle", "val_ogle"),
                    VakitSatir("İkindi", "row_ikindi", "lbl_ikindi", "val_ikindi"),
                    VakitSatir("Akşam", "row_aksam", "lbl_aksam", "val_aksam"),
                    VakitSatir("Yatsı", "row_yatsi", "lbl_yatsi", "val_yatsi"),
                )

                for (appWidgetId in appWidgetIds) {
                    val views = RemoteViews(pkg, layoutId)
                    if (rootId != 0) views.setInt(rootId, "setBackgroundColor", bgColor)
                    if (baslikId != 0) {
                        views.setTextViewText(baslikId, "$sehir • $sonrakiVakit Vaktine")
                        views.setTextColor(baslikId, textColor)
                    }
                    if (dakikaRozetId != 0) {
                        if (son60DkAktif) {
                            views.setViewVisibility(dakikaRozetId, View.VISIBLE)
                            views.setTextViewText(dakikaRozetId, dakikaEtiketi)
                            views.setTextColor(dakikaRozetId, bgColor)
                            views.setInt(dakikaRozetId, "setBackgroundColor", accentColor)
                        } else {
                            views.setViewVisibility(dakikaRozetId, View.GONE)
                        }
                    }
                    if (rozetId != 0) {
                        views.setTextViewText(
                            rozetId,
                            if (aktifVakit.isEmpty()) "Vakit" else aktifVakit
                        )
                        views.setTextColor(rozetId, bgColor)
                        views.setInt(rozetId, "setBackgroundColor", accentColor)
                    }
                    if (chronoId != 0) {
                        views.setViewVisibility(chronoId, View.VISIBLE)
                        views.setTextColor(chronoId, accentColor)
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                            views.setChronometerCountDown(chronoId, true)
                        }
                        views.setChronometer(chronoId, baseElapsed, null, kalanMs > 0L)
                    }
                    if (cami60DkId != 0) {
                        views.setViewVisibility(
                            cami60DkId,
                            if (son60DkAktif) View.VISIBLE else View.GONE
                        )
                    }

                    for (satir in satirlar) {
                        val rowId = resId(context, satir.rowName, "id", pkg)
                        val lblId = resId(context, satir.lblName, "id", pkg)
                        val valId = resId(context, satir.valName, "id", pkg)
                        val saat = jsonObj.optString(satir.ad, "--:--")
                        val aktifMi = satir.ad.equals(aktifVakit, ignoreCase = true)

                        if (valId != 0) views.setTextViewText(valId, saat)
                        if (aktifMi) {
                            if (rowId != 0) views.setInt(rowId, "setBackgroundColor", accentColor)
                            if (lblId != 0) views.setTextColor(lblId, bgColor)
                            if (valId != 0) views.setTextColor(valId, bgColor)
                        } else {
                            if (rowId != 0) views.setInt(rowId, "setBackgroundColor", cardColor)
                            if (lblId != 0) views.setTextColor(lblId, textColor)
                            if (valId != 0) views.setTextColor(valId, textColor)
                        }
                    }
                    appWidgetManager.updateAppWidget(appWidgetId, views)
                }
            }

            if (hedefEpochMs > System.currentTimeMillis()) {
                vakitGecisAlarmiKur(context, hedefEpochMs + 1000L)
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

    private fun dakikaEtiketiOlustur(kalanDakika: Int): String {
        val guvenli = if (kalanDakika < 0) 0 else kalanDakika
        if (guvenli < 60) return "$guvenli dk"
        val saat = guvenli / 60
        val dk = guvenli % 60
        return if (dk == 0) "$saat sa" else "$saat sa $dk dk"
    }

    private fun vakitGecisAlarmiKur(context: Context, triggerAtMs: Long) {
        val am = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, EzanWidgetProvider::class.java).apply {
            action = ACTION_VAKIT_GECIS_YENILE
        }
        val pi = PendingIntent.getBroadcast(
            context,
            901,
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

    private data class VakitDurum(
        val aktifVakit: String,
        val sonrakiVakit: String,
        val hedefEpochMs: Long
    )

    private fun hesaplaCanliVakitDurumu(jsonObj: JSONObject): VakitDurum {
        val siraliAdlar = listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
        val now = System.currentTimeMillis()
        val bugunZamanlar = mutableListOf<Pair<String, Long>>()

        for (ad in siraliAdlar) {
            val saatStr = jsonObj.optString(ad, "")
            val parts = saatStr.split(":")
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
                    bugunZamanlar.add(ad to cal.timeInMillis)
                }
            }
        }

        if (bugunZamanlar.isEmpty()) return VakitDurum("", "", 0L)

        var aktif = bugunZamanlar.last().first
        for ((ad, ms) in bugunZamanlar) {
            if (now >= ms) {
                aktif = ad
            } else {
                return VakitDurum(aktif, ad, ms)
            }
        }

        val yarinImsakMs = bugunZamanlar.first().second + 24L * 60L * 60L * 1000L
        return VakitDurum("Yatsı", bugunZamanlar.first().first, yarinImsakMs)
    }

    private fun resId(context: Context, name: String, defType: String, pkg: String): Int {
        return context.resources.getIdentifier(name, defType, pkg)
    }

    private fun parseColorSafe(hex: String?, fallback: Int): Int {
        if (hex.isNullOrBlank()) return fallback
        return try {
            Color.parseColor(hex)
        } catch (_: Exception) {
            fallback
        }
    }

    companion object {
        const val ACTION_VAKIT_GECIS_YENILE = "com.nida.ezan_vakti.ACTION_VAKIT_GECIS_YENILE"
    }
}