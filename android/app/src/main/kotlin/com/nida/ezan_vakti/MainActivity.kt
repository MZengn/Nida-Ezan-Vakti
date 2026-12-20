package com.nida.ezan_vakti

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

class MainActivity : FlutterActivity() {

    private val channelName = "com.nida.ezan_vakti/bildirim_widget"
    private val deleteAction = "com.nida.ezan_vakti.ACTION_BILDIRIM_SILINDI"

    private var sonBildirimId: Int = 8801
    private var sonKanalId: String = "nida_kalici_vakit_sayaci_v32"
    private var sonKanalAdi: String = "Vakit Sayaç Şeridi"
    private var sonIkonAdi: String = "ic_cami_siluet"
    private var sonKalanDakika: Int = -1
    private var sonKalanSure: String = ""
    private var sonSehir: String = "Nida"
    private var sonAktifVakit: String = ""
    private var sonAktifRenkArgb: Int = Color.parseColor("#FBBF24")
    private var sonVakitler: JSONArray = JSONArray()
    private var bildirimAktifMi: Boolean = false
    private var receiverKayitliMi: Boolean = false

    private val bildirimSilmeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == deleteAction && bildirimAktifMi) {
                bildirimVakitSeridiniGoster(
                    sonBildirimId,
                    sonKanalId,
                    sonKanalAdi,
                    sonIkonAdi,
                    sonKalanDakika,
                    sonKalanSure,
                    sonSehir,
                    sonAktifVakit,
                    sonAktifRenkArgb,
                    sonVakitler,
                    kaydet = false
                )
            }
        }
    }

    override fun onStart() {
        super.onStart()
        if (!receiverKayitliMi) {
            val filter = IntentFilter(deleteAction)
            ContextCompat.registerReceiver(
                this,
                bildirimSilmeReceiver,
                filter,
                ContextCompat.RECEIVER_NOT_EXPORTED
            )
            receiverKayitliMi = true
        }
    }

    override fun onStop() {
        if (receiverKayitliMi) {
            try {
                unregisterReceiver(bildirimSilmeReceiver)
            } catch (_: Exception) {
            }
            receiverKayitliMi = false
        }
        super.onStop()
    }

    private fun haritadanJsonDiziOlustur(vakitler: List<*>): JSONArray {
        val arr = JSONArray()
        for (item in vakitler) {
            val map = item as? Map<*, *> ?: continue
            val obj = JSONObject()
            obj.put("ad", (map["ad"] as? String) ?: "")
            obj.put("sayac", (map["sayac"] as? String) ?: "")
            obj.put("aktif", (map["aktif"] as? String) ?: "0")
            arr.put(obj)
        }
        return arr
    }

    private fun kalanSureyiMilisaniyeyeCevir(kalanSure: String, kalanDakika: Int): Long {
        val parcalar = kalanSure.trim().split(":")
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
        return if (kalanDakika > 0) kalanDakika * 60_000L else 0L
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "kaliciVakitBildirimiGuncelle") {
                    try {
                        val args = call.arguments as? Map<*, *>
                        val bildirimId = (args?.get("bildirimId") as? Int) ?: 8801
                        val kanalId = (args?.get("kanalId") as? String)
                            ?: "nida_kalici_vakit_sayaci_v32"
                        val kanalAdi = (args?.get("kanalAdi") as? String)
                            ?: "Vakit Sayaç Şeridi"
                        val ikonAdi = (args?.get("ikonAdi") as? String)
                            ?: "ic_cami_siluet"
                        val kalanDakika = (args?.get("kalanDakika") as? Number)?.toInt() ?: -1
                        val kalanSure = (args?.get("kalanSure") as? String) ?: ""
                        val sehir = (args?.get("sehir") as? String) ?: "Nida"
                        val aktifVakit = (args?.get("aktifVakit") as? String) ?: ""
                        val aktifRenkArgb = (args?.get("aktifRenkArgb") as? Number)?.toInt()
                            ?: Color.parseColor("#FBBF24")
                        val vakitlerListesi = (args?.get("vakitler") as? List<*>) ?: emptyList<Any>()
                        val vakitlerArr = haritadanJsonDiziOlustur(vakitlerListesi)

                        bildirimAktifMi = true
                        bildirimVakitSeridiniGoster(
                            bildirimId,
                            kanalId,
                            kanalAdi,
                            ikonAdi,
                            kalanDakika,
                            kalanSure,
                            sehir,
                            aktifVakit,
                            aktifRenkArgb,
                            vakitlerArr,
                            kaydet = true
                        )
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("BILDIRIM_HATASI", e.message, null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun bildirimVakitSeridiniGoster(
        bildirimId: Int,
        kanalId: String,
        kanalAdi: String,
        ikonAdi: String,
        kalanDakika: Int,
        kalanSure: String,
        sehir: String,
        aktifVakit: String,
        aktifRenkArgb: Int,
        vakitler: JSONArray,
        kaydet: Boolean = true
    ) {
        if (kaydet) {
            sonBildirimId = bildirimId
            sonKanalId = kanalId
            sonKanalAdi = kanalAdi
            sonIkonAdi = ikonAdi
            sonKalanDakika = kalanDakika
            sonKalanSure = kalanSure
            sonSehir = sehir
            sonAktifVakit = aktifVakit
            sonAktifRenkArgb = aktifRenkArgb
            sonVakitler = vakitler
        }

        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            if (manager.getNotificationChannel(kanalId) == null) {
                val channel = NotificationChannel(
                    kanalId,
                    kanalAdi,
                    NotificationManager.IMPORTANCE_DEFAULT
                )
                channel.description = "Vakit adı ve canlı sayaç şeridi"
                channel.setShowBadge(false)
                channel.enableVibration(false)
                channel.setSound(null, null)
                channel.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                manager.createNotificationChannel(channel)
            }
        }

        val layoutId = resources.getIdentifier("bildirim_vakit_seridi", "layout", packageName)
        if (layoutId == 0) return

        val resolvedIcon = resources.getIdentifier(ikonAdi, "drawable", packageName)
        val smallIconId = if (resolvedIcon != 0) resolvedIcon else {
            resources.getIdentifier("ic_cami_siluet", "drawable", packageName)
        }

        val views = RemoteViews(packageName, layoutId)
        val vakitParca = if (aktifVakit.isNotEmpty()) aktifVakit else "Vakitler"

        val baslikId = resources.getIdentifier("bildirimBaslikText", "id", packageName)
        if (baslikId != 0) {
            views.setTextViewText(baslikId, "$sehir • $vakitParca")
            views.setTextColor(baslikId, Color.parseColor("#E2E8F0"))
        }

        val kalanMs = kalanSureyiMilisaniyeyeCevir(kalanSure, kalanDakika)
        val chronoId = resources.getIdentifier("bildirimSayacChronometer", "id", packageName)
        if (chronoId != 0) {
            val baseElapsed = SystemClock.elapsedRealtime() + kalanMs
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                views.setChronometerCountDown(chronoId, true)
            }
            views.setChronometer(chronoId, baseElapsed, null, kalanMs > 0L)
            views.setTextColor(chronoId, aktifRenkArgb)
        }

        val pasifZemin = Color.parseColor("#1E293B")
        val pasifAdRenk = Color.parseColor("#CBD5E1")
        val pasifSayacRenk = Color.parseColor("#94A3B8")
        val aktifYaziRenk = Color.parseColor("#090D16")

        for (i in 0 until 6) {
            val sutunId = resources.getIdentifier("sutun$i", "id", packageName)
            val adId = resources.getIdentifier("vakitAd$i", "id", packageName)
            val sayacId = resources.getIdentifier("sayac$i", "id", packageName)

            val itemObj = vakitler.optJSONObject(i)
            val ad = itemObj?.optString("ad", "") ?: ""
            val sayac = itemObj?.optString("sayac", "") ?: ""
            val aktifMi = itemObj?.optString("aktif", "0") == "1" ||
                (ad.isNotEmpty() && ad.equals(aktifVakit, ignoreCase = true))

            if (adId != 0 && ad.isNotEmpty()) {
                views.setTextViewText(adId, ad)
            }
            if (sayacId != 0 && sayac.isNotEmpty()) {
                views.setTextViewText(sayacId, sayac)
            }

            if (aktifMi) {
                if (sutunId != 0) views.setInt(sutunId, "setBackgroundColor", aktifRenkArgb)
                if (adId != 0) views.setTextColor(adId, aktifYaziRenk)
                if (sayacId != 0) views.setTextColor(sayacId, aktifYaziRenk)
            } else {
                if (sutunId != 0) views.setInt(sutunId, "setBackgroundColor", pasifZemin)
                if (adId != 0) views.setTextColor(adId, pasifAdRenk)
                if (sayacId != 0) views.setTextColor(sayacId, pasifSayacRenk)
            }
        }

        val pendingFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }

        val launchIntent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val contentPendingIntent = launchIntent?.let {
            PendingIntent.getActivity(this, bildirimId, it, pendingFlags)
        }

        val deleteIntent = Intent(deleteAction).apply {
            setPackage(packageName)
        }
        val deletePendingIntent = PendingIntent.getBroadcast(
            this,
            bildirimId,
            deleteIntent,
            pendingFlags
        )

        val kilitMetni = if (kalanSure.isNotEmpty()) {
            "$vakitParca vaktine kalan süre: $kalanSure"
        } else {
            "$vakitParca vakti sayacı"
        }

        val builder = NotificationCompat.Builder(this, kanalId)
            .setSmallIcon(smallIconId)
            .setContentTitle("$sehir • Nida")
            .setContentText(kilitMetni)
            .setCustomContentView(views)
            .setCustomBigContentView(views)
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setDeleteIntent(deletePendingIntent)
            .setPriority(NotificationCompat.PRIORITY_DEFAULT)

        if (contentPendingIntent != null) {
            builder.setContentIntent(contentPendingIntent)
        }

        manager.notify(bildirimId, builder.build())
    }
}