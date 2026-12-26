package com.nida.ezan_vakti

import android.app.AlarmManager
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.Color
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.os.SystemClock
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

class VakitAlarmReceiver : BroadcastReceiver() {

    override fun onReceive(context: Context?, intent: Intent?) {
        val ctx = context ?: return
        val prefs = ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val bildirimAktif = prefs.getBoolean("flutter.bildirimlerAktif", true)
        if (!bildirimAktif) return

        val sehir = prefs.getString("flutter.secilenSehir", null)
            ?: prefs.getString("flutter.sonSehir", "Elazığ")
            ?: "Elazığ"
        val aktifRenkArgb = prefs.getInt("flutter.sonAktifRenkArgb", Color.parseColor("#FBBF24"))
        val simdiMs = System.currentTimeMillis()

        val vakitMap = bugunVakitleriniOku(prefs, sehir)
        if (vakitMap.isEmpty()) {
            val sonVakitlerRaw = prefs.getString("flutter.sonVakitlerJson", null)
            val sonArr = if (sonVakitlerRaw != null) JSONArray(sonVakitlerRaw) else JSONArray()
            val sonHedef = prefs.getLong("flutter.sonHedefEpochMs", 0L)
            val kalanMs = (sonHedef - simdiMs).coerceAtLeast(0L)
            val kalanDakika = ((kalanMs + 59_999L) / 60_000L).toInt()
            bildirimVakitSeridiniGoster(
                context = ctx,
                bildirimId = 8801,
                kanalId = KALICI_KANAL_ID,
                kanalAdi = "Vakit Sayaç Şeridi",
                ikonAdi = "ic_cami_siluet",
                kalanDakika = kalanDakika,
                kalanSure = formatSure(kalanMs),
                hedefEpochMs = sonHedef,
                sehir = sehir,
                aktifVakit = prefs.getString("flutter.sonAktifVakit", "İmsak") ?: "İmsak",
                aktifRenkArgb = aktifRenkArgb,
                vakitler = sonArr
            )
            sonrakiAlarmiKur(ctx, simdiMs + 15 * 60_000L)
            return
        }

        val hesap = sonrakiVakitHesapla(vakitMap, simdiMs)
        val vakitlerArr = vakitListesiJsonOlustur(vakitMap, hesap.sonrakiVakit)

        if (intent?.action == ACTION_TETIK) {
            val girenVakit = oncekiVakitBul(vakitMap, simdiMs)
            val gunKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date(simdiMs))
            val bildirimKey = "${gunKey}_$girenVakit"
            val sonBildirilen = prefs.getString("flutter.sonGirenVakitBildirimi", "") ?: ""
            val sesAcik = prefs.getBoolean("flutter.bildirimSesiAktif", true)
            val seciliSesId = prefs.getString("flutter.bildirimSesiSecimi", "varsayilan") ?: "varsayilan"
            if (girenVakit.isNotEmpty() && sonBildirilen != bildirimKey) {
                prefs.edit().putString("flutter.sonGirenVakitBildirimi", bildirimKey).apply()
                vakitGirisBildirimiGonder(ctx, girenVakit, sesAcik, seciliSesId)
            }
        }

        durumKaydetVeAlarmKur(
            context = ctx,
            bildirimId = 8801,
            kanalId = KALICI_KANAL_ID,
            kanalAdi = "Vakit Sayaç Şeridi",
            ikonAdi = "ic_cami_siluet",
            kalanDakika = hesap.kalanDakika,
            kalanSure = hesap.kalanSure,
            hedefEpochMs = hesap.hedefEpochMs,
            sehir = sehir,
            aktifVakit = hesap.sonrakiVakit,
            aktifRenkArgb = aktifRenkArgb,
            vakitler = vakitlerArr
        )
    }

    private data class VakitHesap(
        val sonrakiVakit: String,
        val kalanSure: String,
        val kalanDakika: Int,
        val hedefEpochMs: Long
    )

    companion object {
        private const val KALICI_KANAL_ID = "nida_kalici_vakit_sayaci_v33"
        private const val KANAL_SURUMU = "v5"
        private const val ACTION_TETIK = "com.nida.ezan_vakti.ACTION_VAKIT_ALARM_TETIK"
        private const val ACTION_SILINDI = "com.nida.ezan_vakti.ACTION_BILDIRIM_SILINDI"
        private val SIRALI_VAKITLER = listOf("İmsak", "Güneş", "Öğle", "İkindi", "Akşam", "Yatsı")
        private val OZEL_SESLER = setOf("bildirimsesi1", "bildirimsesi2", "bildirimsesi3", "bildirimsesi4")

        fun durumKaydetVeAlarmKur(
            context: Context,
            bildirimId: Int,
            kanalId: String,
            kanalAdi: String,
            ikonAdi: String,
            kalanDakika: Int,
            kalanSure: String,
            hedefEpochMs: Long,
            sehir: String,
            aktifVakit: String,
            aktifRenkArgb: Int,
            vakitler: JSONArray
        ) {
            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            prefs.edit()
                .putString("flutter.sonSehir", sehir)
                .putString("flutter.sonAktifVakit", aktifVakit)
                .putLong("flutter.sonHedefEpochMs", hedefEpochMs)
                .putInt("flutter.sonAktifRenkArgb", aktifRenkArgb)
                .putString("flutter.sonVakitlerJson", vakitler.toString())
                .apply()

            bildirimVakitSeridiniGoster(
                context = context,
                bildirimId = bildirimId,
                kanalId = kanalId,
                kanalAdi = kanalAdi,
                ikonAdi = ikonAdi,
                kalanDakika = kalanDakika,
                kalanSure = kalanSure,
                hedefEpochMs = hedefEpochMs,
                sehir = sehir,
                aktifVakit = aktifVakit,
                aktifRenkArgb = aktifRenkArgb,
                vakitler = vakitler
            )

            val alarmZamani = if (hedefEpochMs > System.currentTimeMillis()) {
                hedefEpochMs
            } else {
                System.currentTimeMillis() + 15 * 60_000L
            }
            sonrakiAlarmiKur(context, alarmZamani)
        }

        fun sonrakiAlarmiKur(context: Context, triggerAtMs: Long) {
            try {
                val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
                val intent = Intent(context, VakitAlarmReceiver::class.java).apply {
                    action = ACTION_TETIK
                }
                val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                } else {
                    PendingIntent.FLAG_UPDATE_CURRENT
                }
                val pi = PendingIntent.getBroadcast(context, 8802, intent, flags)

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMs, pi)
                }
            } catch (_: SecurityException) {
            } catch (_: Exception) {
            }
        }

        fun bildirimVakitSeridiniGoster(
            context: Context,
            bildirimId: Int,
            kanalId: String,
            kanalAdi: String,
            ikonAdi: String,
            kalanDakika: Int,
            kalanSure: String,
            hedefEpochMs: Long,
            sehir: String,
            aktifVakit: String,
            aktifRenkArgb: Int,
            vakitler: JSONArray
        ) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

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

            val pkg = context.packageName
            val layoutId = context.resources.getIdentifier("bildirim_vakit_seridi", "layout", pkg)
            if (layoutId == 0) return

            val resolvedIcon = context.resources.getIdentifier(ikonAdi, "drawable", pkg)
            val smallIconId = if (resolvedIcon != 0) resolvedIcon else {
                context.resources.getIdentifier("ic_cami_siluet", "drawable", pkg)
            }

            val views = RemoteViews(pkg, layoutId)
            val vakitParca = if (aktifVakit.isNotEmpty()) aktifVakit else "Vakitler"

            val baslikId = context.resources.getIdentifier("bildirimBaslikText", "id", pkg)
            if (baslikId != 0) {
                views.setTextViewText(baslikId, "$sehir • $vakitParca")
                views.setTextColor(baslikId, Color.parseColor("#E2E8F0"))
            }

            val kalanMs = if (hedefEpochMs > 0L) {
                (hedefEpochMs - System.currentTimeMillis()).coerceAtLeast(0L)
            } else {
                kalanSureyiMilisaniyeyeCevir(kalanSure, kalanDakika)
            }

            val chronoId = context.resources.getIdentifier("bildirimSayacChronometer", "id", pkg)
            if (chronoId != 0) {
                if (kalanMs > 0L) {
                    val baseElapsed = SystemClock.elapsedRealtime() + kalanMs
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        views.setChronometerCountDown(chronoId, true)
                    }
                    views.setChronometer(chronoId, baseElapsed, null, true)
                } else {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        views.setChronometerCountDown(chronoId, false)
                    }
                    views.setChronometer(chronoId, SystemClock.elapsedRealtime(), "00:00", false)
                }
                views.setTextColor(chronoId, aktifRenkArgb)
            }

            val pasifZemin = Color.parseColor("#1E293B")
            val pasifAdRenk = Color.parseColor("#CBD5E1")
            val pasifSayacRenk = Color.parseColor("#94A3B8")
            val aktifYaziRenk = Color.parseColor("#090D16")

            for (i in 0 until 6) {
                val sutunId = context.resources.getIdentifier("sutun$i", "id", pkg)
                val adId = context.resources.getIdentifier("vakitAd$i", "id", pkg)
                val sayacId = context.resources.getIdentifier("sayac$i", "id", pkg)

                val itemObj = vakitler.optJSONObject(i)
                val ad = itemObj?.optString("ad", "") ?: ""
                val sayac = itemObj?.optString("sayac", "") ?: ""
                val aktifMi = itemObj?.optString("aktif", "0") == "1" ||
                    (ad.isNotEmpty() && ad.equals(aktifVakit, ignoreCase = true))

                if (adId != 0 && ad.isNotEmpty()) views.setTextViewText(adId, ad)
                if (sayacId != 0 && sayac.isNotEmpty()) views.setTextViewText(sayacId, sayac)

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

            val launchIntent = context.packageManager.getLaunchIntentForPackage(pkg)?.apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }
            val contentPendingIntent = launchIntent?.let {
                PendingIntent.getActivity(context, bildirimId, it, pendingFlags)
            }

            val deleteIntent = Intent(context, VakitAlarmReceiver::class.java).apply {
                action = ACTION_SILINDI
            }
            val deletePendingIntent = PendingIntent.getBroadcast(context, bildirimId, deleteIntent, pendingFlags)

            val gosterilenSure = if (kalanMs > 0L) formatSure(kalanMs) else "00:00:00"
            val builder = NotificationCompat.Builder(context, kanalId)
                .setSmallIcon(smallIconId)
                .setContentTitle("$sehir • Nida")
                .setContentText("$vakitParca vaktine kalan süre: $gosterilenSure")
                .setCustomContentView(views)
                .setCustomBigContentView(views)
                .setOngoing(true)
                .setAutoCancel(false)
                .setOnlyAlertOnce(true)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setDeleteIntent(deletePendingIntent)
                .setPriority(NotificationCompat.PRIORITY_DEFAULT)

            if (contentPendingIntent != null) builder.setContentIntent(contentPendingIntent)
            manager.notify(bildirimId, builder.build())
        }

        private fun oncekiVakitBul(vakitMap: Map<String, String>, nowMs: Long): String {
            val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
            var sonGiren = ""
            for (v in SIRALI_VAKITLER) {
                if (v == "Güneş") continue
                val saatStr = vakitMap[v] ?: continue
                val parcalar = saatStr.split(":")
                if (parcalar.size < 2) continue
                val sa = parcalar[0].trim().toIntOrNull() ?: continue
                val dk = parcalar[1].trim().toIntOrNull() ?: continue
                val vakitMs = (cal.clone() as Calendar).apply {
                    set(Calendar.HOUR_OF_DAY, sa)
                    set(Calendar.MINUTE, dk)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }.timeInMillis
                if (nowMs >= vakitMs && nowMs - vakitMs <= 10 * 60_000L) {
                    sonGiren = v
                }
            }
            return sonGiren
        }

        private fun vakitGirisBildirimiGonder(
            context: Context,
            vakitAdi: String,
            sesAcik: Boolean,
            seciliSesId: String
        ) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val ozelSesMi = sesAcik && OZEL_SESLER.contains(seciliSesId)
            val kanalId = when {
                !sesAcik -> "namaz_alarm_sessiz_$KANAL_SURUMU"
                ozelSesMi -> "namaz_alarm_${seciliSesId}_$KANAL_SURUMU"
                else -> "namaz_alarm_varsayilan_$KANAL_SURUMU"
            }
            val kanalAdi = when {
                !sesAcik -> "Namaz Alarmları (Sessiz)"
                ozelSesMi -> "Namaz Alarmları ($seciliSesId)"
                else -> "Namaz Alarmları (Cihaz Varsayılan Sesi)"
            }

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && manager.getNotificationChannel(kanalId) == null) {
                val importance = if (sesAcik) NotificationManager.IMPORTANCE_HIGH else NotificationManager.IMPORTANCE_DEFAULT
                val ch = NotificationChannel(kanalId, kanalAdi, importance).apply {
                    enableVibration(true)
                    enableLights(true)
                    if (!sesAcik) {
                        setSound(null, null)
                    } else if (ozelSesMi) {
                        val resId = context.resources.getIdentifier(seciliSesId, "raw", context.packageName)
                        val soundUri = if (resId != 0) {
                            Uri.parse("android.resource://${context.packageName}/$resId")
                        } else {
                            Uri.parse("android.resource://${context.packageName}/raw/$seciliSesId")
                        }
                        val attrs = AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                        setSound(soundUri, attrs)
                    }
                }
                manager.createNotificationChannel(ch)
            }

            val smallIconId = context.resources.getIdentifier("ic_cami_siluet", "drawable", context.packageName)
            val builder = NotificationCompat.Builder(context, kanalId)
                .setSmallIcon(if (smallIconId != 0) smallIconId else android.R.drawable.ic_dialog_info)
                .setContentTitle("$vakitAdi Vakti 🕌")
                .setContentText("$vakitAdi vakti girdi, Allah kabul etsin. 🕌")
                .setAutoCancel(true)
                .setCategory(NotificationCompat.CATEGORY_ALARM)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setPriority(if (sesAcik) NotificationCompat.PRIORITY_HIGH else NotificationCompat.PRIORITY_DEFAULT)

            manager.notify(vakitAdi.hashCode(), builder.build())
        }

        private fun kalanSureyiMilisaniyeyeCevir(kalanSure: String, kalanDakika: Int): Long {
            val parcalar = kalanSure.trim().split(":")
            if (parcalar.size == 3) {
                val s = parcalar[0].toLongOrNull() ?: 0L
                val d = parcalar[1].toLongOrNull() ?: 0L
                val sn = parcalar[2].toLongOrNull() ?: 0L
                val toplamMs = ((s * 3600L) + (d * 60L) + sn) * 1000L
                if (toplamMs > 0L) return toplamMs
            }
            return if (kalanDakika > 0) kalanDakika * 60_000L else 0L
        }

        private fun formatSure(ms: Long): String {
            val toplamSn = (ms / 1000L).coerceAtLeast(0L)
            val sa = toplamSn / 3600L
            val dk = (toplamSn % 3600L) / 60L
            val sn = toplamSn % 60L
            return String.format(Locale.US, "%02d:%02d:%02d", sa, dk, sn)
        }

        private fun bugunVakitleriniOku(
            prefs: android.content.SharedPreferences,
            sehir: String
        ): Map<String, String> {
            return try {
                val raw = prefs.getString("flutter.cokGunlukVakitlerCacheV1", null) ?: return emptyMap()
                val root = JSONObject(raw)
                val sehirObj = root.optJSONObject(sehir) ?: return emptyMap()
                val tarihKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
                val gunObj = sehirObj.optJSONObject(tarihKey) ?: return emptyMap()
                val vObj = gunObj.optJSONObject("vakitler") ?: return emptyMap()
                val out = linkedMapOf<String, String>()
                for (v in SIRALI_VAKITLER) {
                    val saat = vObj.optString(v, "")
                    if (saat.isNotEmpty()) out[v] = saat
                }
                out
            } catch (_: Exception) {
                emptyMap()
            }
        }

        private fun sonrakiVakitHesapla(vakitMap: Map<String, String>, nowMs: Long): VakitHesap {
            val cal = Calendar.getInstance().apply { timeInMillis = nowMs }
            for (v in SIRALI_VAKITLER) {
                val saatStr = vakitMap[v] ?: continue
                val parcalar = saatStr.split(":")
                if (parcalar.size < 2) continue
                val sa = parcalar[0].trim().toIntOrNull() ?: continue
                val dk = parcalar[1].trim().toIntOrNull() ?: continue
                val hedef = (cal.clone() as Calendar).apply {
                    set(Calendar.HOUR_OF_DAY, sa)
                    set(Calendar.MINUTE, dk)
                    set(Calendar.SECOND, 0)
                    set(Calendar.MILLISECOND, 0)
                }
                if (hedef.timeInMillis > nowMs) {
                    val kalanMs = hedef.timeInMillis - nowMs
                    return VakitHesap(
                        sonrakiVakit = v,
                        kalanSure = formatSure(kalanMs),
                        kalanDakika = ((kalanMs + 59_999L) / 60_000L).toInt(),
                        hedefEpochMs = hedef.timeInMillis
                    )
                }
            }

            val imsakParcalar = (vakitMap["İmsak"] ?: "05:00").split(":")
            val yarinImsak = (cal.clone() as Calendar).apply {
                add(Calendar.DAY_OF_YEAR, 1)
                set(Calendar.HOUR_OF_DAY, imsakParcalar.getOrNull(0)?.trim()?.toIntOrNull() ?: 5)
                set(Calendar.MINUTE, imsakParcalar.getOrNull(1)?.trim()?.toIntOrNull() ?: 0)
                set(Calendar.SECOND, 0)
                set(Calendar.MILLISECOND, 0)
            }
            val kalanMs = (yarinImsak.timeInMillis - nowMs).coerceAtLeast(0L)
            return VakitHesap(
                sonrakiVakit = "İmsak",
                kalanSure = formatSure(kalanMs),
                kalanDakika = ((kalanMs + 59_999L) / 60_000L).toInt(),
                hedefEpochMs = yarinImsak.timeInMillis
            )
        }

        private fun vakitListesiJsonOlustur(
            vakitMap: Map<String, String>,
            aktifVakit: String
        ): JSONArray {
            val arr = JSONArray()
            for (v in SIRALI_VAKITLER) {
                val saat = vakitMap[v] ?: "--:--"
                val aktifMi = v.equals(aktifVakit, ignoreCase = true)
                val obj = JSONObject()
                obj.put("ad", v)
                obj.put("sayac", saat)
                obj.put("aktif", if (aktifMi) "1" else "0")
                arr.put(obj)
            }
            return arr
        }
    }
}