package com.nida.ezanvakti

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.util.Calendar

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
            val mgr = AppWidgetManager.getInstance(context)
            val ids = mgr.getAppWidgetIds(ComponentName(context, EzanWidgetProvider::class.java))
            val prefs = HomeWidgetPlugin.getData(context)
            onUpdate(context, mgr, ids, prefs)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        val pkg = context.packageName
        val sehir = widgetData.getString("sehir", "İstanbul") ?: "İstanbul"
        val tumVakitlerJson = widgetData.getString("tum_vakitler_json", "{}") ?: "{}"

        val bgColor = parseColorSafe(widgetData.getString("tema_bg_hex", null), Color.parseColor("#0F172A"))
        val cardColor = parseColorSafe(widgetData.getString("tema_card_hex", null), Color.parseColor("#1E293B"))
        val accentColor = parseColorSafe(widgetData.getString("tema_accent_hex", null), Color.parseColor("#FBBF24"))
        val textColor = parseColorSafe(widgetData.getString("tema_text_hex", null), Color.WHITE)

        val jsonObj = try {
            JSONObject(tumVakitlerJson)
        } catch (_: Exception) {
            JSONObject()
        }

        // Vakit bittiyse uygulama kapalı olsa bile yeni aktif vakti ve yeni hedef sayacı anlık hesapla
        val durum = hesaplaCanliVakitDurumu(jsonObj)
        val aktifVakit = durum.aktifVakit.ifEmpty { widgetData.getString("aktif_vakit", "") ?: "" }
        val sonrakiVakit = durum.sonrakiVakit.ifEmpty { widgetData.getString("sonraki_vakit", "İmsak") ?: "İmsak" }
        val hedefEpochMs = if (durum.hedefEpochMs > 0L) {
            durum.hedefEpochMs
        } else {
            widgetData.getLong("hedef_epoch_ms", 0L)
        }

        val kalanMs = if (hedefEpochMs > System.currentTimeMillis()) {
            hedefEpochMs - System.currentTimeMillis()
        } else {
            0L
        }
        val baseElapsed = SystemClock.elapsedRealtime() + kalanMs

        // 1) Ana Ekran / Kilit Ekranı Widget Güncellemesi
        val layoutId = resId(context, "ezan_widget", "layout", pkg)
        if (layoutId != 0 && appWidgetIds.isNotEmpty()) {
            val rootId = resId(context, "widget_root", "id", pkg)
            val baslikId = resId(context, "widget_sehir_baslik", "id", pkg)
            val rozetId = resId(context, "widget_aktif_rozet", "id", pkg)
            val chronoId = resId(context, "widget_chronometer", "id", pkg)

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
                if (rozetId != 0) {
                    views.setTextViewText(rozetId, if (aktifVakit.isEmpty()) "Vakit" else aktifVakit)
                    views.setTextColor(rozetId, bgColor)
                    views.setInt(rozetId, "setBackgroundColor", accentColor)
                }
                if (chronoId != 0) {
                    views.setTextColor(chronoId, accentColor)
                    views.setChronometer(chronoId, baseElapsed, null, true)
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

        // 2) Kilit Ekranı ve Bildirim Merkezi Özel Kart Güncellemesi (6 Vakit Tek Bakışta)
        bildirimKartiniGuncelle(
            context = context,
            pkg = pkg,
            sehir = sehir,
            sonrakiVakit = sonrakiVakit,
            aktifVakit = aktifVakit,
            baseElapsed = baseElapsed,
            jsonObj = jsonObj,
            bgColor = bgColor,
            cardColor = cardColor,
            accentColor = accentColor,
            textColor = textColor
        )

        // 3) Bir sonraki vakit girdiğinde otomatik renk geçişi için alarm kur
        if (hedefEpochMs > System.currentTimeMillis()) {
            vakitGecisAlarmiKur(context, hedefEpochMs + 1000L)
        }
    }

    private fun bildirimKartiniGuncelle(
        context: Context,
        pkg: String,
        sehir: String,
        sonrakiVakit: String,
        aktifVakit: String,
        baseElapsed: Long,
        jsonObj: JSONObject,
        bgColor: Int,
        cardColor: Int,
        accentColor: Int,
        textColor: Int
    ) {
        val customLayoutId = resId(context, "custom_vakit_notification", "layout", pkg)
        if (customLayoutId == 0) return

        val remoteViews = RemoteViews(pkg, customLayoutId)
        val nRootId = resId(context, "notif_root", "id", pkg)
        val nBaslikId = resId(context, "notif_baslik", "id", pkg)
        val nChronoId = resId(context, "notif_chronometer", "id", pkg)

        if (nRootId != 0) remoteViews.setInt(nRootId, "setBackgroundColor", bgColor)
        if (nBaslikId != 0) {
            remoteViews.setTextViewText(nBaslikId, "$sehir • $sonrakiVakit Vaktine")
            remoteViews.setTextColor(nBaslikId, textColor)
        }
        if (nChronoId != 0) {
            remoteViews.setTextColor(nChronoId, accentColor)
            remoteViews.setChronometer(nChronoId, baseElapsed, null, true)
        }

        val notifSatirlar = listOf(
            VakitSatir("İmsak", "n_row_imsak", "n_lbl_imsak", "n_val_imsak"),
            VakitSatir("Güneş", "n_row_gunes", "n_lbl_gunes", "n_val_gunes"),
            VakitSatir("Öğle", "n_row_ogle", "n_lbl_ogle", "n_val_ogle"),
            VakitSatir("İkindi", "n_row_ikindi", "n_lbl_ikindi", "n_val_ikindi"),
            VakitSatir("Akşam", "n_row_aksam", "n_lbl_aksam", "n_val_aksam"),
            VakitSatir("Yatsı", "n_row_yatsi", "n_lbl_yatsi", "n_val_yatsi"),
        )

        for (satir in notifSatirlar) {
            val rowId = resId(context, satir.rowName, "id", pkg)
            val lblId = resId(context, satir.lblName, "id", pkg)
            val valId = resId(context, satir.valName, "id", pkg)
            val saat = jsonObj.optString(satir.ad, "--:--")
            val aktifMi = satir.ad.equals(aktifVakit, ignoreCase = true)

            if (valId != 0) remoteViews.setTextViewText(valId, saat)

            if (aktifMi) {
                // İçinde olunan vakit: Seçilen temanın vurgu rengiyle tam dolu kutu olarak öne çıkar
                if (rowId != 0) remoteViews.setInt(rowId, "setBackgroundColor", accentColor)
                if (lblId != 0) remoteViews.setTextColor(lblId, bgColor)
                if (valId != 0) remoteViews.setTextColor(valId, bgColor)
            } else {
                if (rowId != 0) remoteViews.setInt(rowId, "setBackgroundColor", cardColor)
                if (lblId != 0) remoteViews.setTextColor(lblId, textColor)
                if (valId != 0) remoteViews.setTextColor(valId, textColor)
            }
        }

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Canlı Ezan Vakti Kartı",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                setShowBadge(false)
                enableVibration(false)
                setSound(null, null)
            }
            nm.createNotificationChannel(channel)
        }

        val launchIntent = context.packageManager.getLaunchIntentForPackage(pkg)
        val contentIntent = if (launchIntent != null) {
            PendingIntent.getActivity(
                context,
                0,
                launchIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
        } else null

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setColor(accentColor)
            .setCustomContentView(remoteViews)
            .setCustomBigContentView(remoteViews)
            .setContentIntent(contentIntent)
            .build()

        nm.notify(NOTIF_ID, notification)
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

        // Yatsı geçtiyse hedef yarının İmsak vakti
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
        const val CHANNEL_ID = "nida_custom_vakit_kart_kanali"
        const val NOTIF_ID = 889
        const val ACTION_VAKIT_GECIS_YENILE = "com.nida.ezanvakti.ACTION_VAKIT_GECIS_YENILE"
    }
}