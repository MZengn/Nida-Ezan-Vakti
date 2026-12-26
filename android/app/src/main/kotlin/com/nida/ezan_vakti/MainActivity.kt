package com.nida.ezan_vakti

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.graphics.Color
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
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
    private var sonKanalId: String = "nida_kalici_vakit_sayaci_v33"
    private var sonKanalAdi: String = "Vakit Sayaç Şeridi"
    private var sonIkonAdi: String = "ic_cami_siluet"
    private var sonKalanDakika: Int = -1
    private var sonKalanSure: String = ""
    private var sonHedefEpochMs: Long = 0L
    private var sonSehir: String = "Nida"
    private var sonAktifVakit: String = ""
    private var sonAktifRenkArgb: Int = Color.parseColor("#FBBF24")
    private var sonVakitler: JSONArray = JSONArray()
    private var bildirimAktifMi: Boolean = false
    private var receiverKayitliMi: Boolean = false

    private val bildirimSilmeReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context?, intent: Intent?) {
            if (intent?.action == deleteAction && bildirimAktifMi) {
                VakitAlarmReceiver.bildirimVakitSeridiniGoster(
                    context = applicationContext,
                    bildirimId = sonBildirimId,
                    kanalId = sonKanalId,
                    kanalAdi = sonKanalAdi,
                    ikonAdi = sonIkonAdi,
                    kalanDakika = sonKalanDakika,
                    kalanSure = sonKalanSure,
                    hedefEpochMs = sonHedefEpochMs,
                    sehir = sonSehir,
                    aktifVakit = sonAktifVakit,
                    aktifRenkArgb = sonAktifRenkArgb,
                    vakitler = sonVakitler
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

    private fun alarmKanaliniGarantile(
        kanalId: String,
        kanalAdi: String,
        rawSesAdi: String?,
        sesAcik: Boolean = true,
        yenidenOlustur: Boolean = false
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (yenidenOlustur) {
            try {
                manager.deleteNotificationChannel(kanalId)
            } catch (_: Exception) {
            }
        } else if (manager.getNotificationChannel(kanalId) != null) {
            return
        }

        val importance = if (sesAcik) {
            NotificationManager.IMPORTANCE_HIGH
        } else {
            NotificationManager.IMPORTANCE_DEFAULT
        }

        val channel = NotificationChannel(kanalId, kanalAdi, importance).apply {
            description = "Namaz vakitlerine kalan süre ve vakit giriş uyarıları"
            enableVibration(true)
            enableLights(true)
            setShowBadge(true)
            if (!sesAcik) {
                setSound(null, null)
            } else if (!rawSesAdi.isNullOrBlank()) {
                val resId = resources.getIdentifier(rawSesAdi, "raw", packageName)
                val soundUri = if (resId != 0) {
                    Uri.parse("android.resource://$packageName/$resId")
                } else {
                    Uri.parse("android.resource://$packageName/raw/$rawSesAdi")
                }
                val audioAttrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                setSound(soundUri, audioAttrs)
            }
        }
        manager.createNotificationChannel(channel)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "kaliciVakitBildirimiGuncelle" -> {
                        try {
                            val args = call.arguments as? Map<*, *>
                            val bildirimId = (args?.get("bildirimId") as? Int) ?: 8801
                            val kanalId = (args?.get("kanalId") as? String)
                                ?: "nida_kalici_vakit_sayaci_v33"
                            val kanalAdi = (args?.get("kanalAdi") as? String)
                                ?: "Vakit Sayaç Şeridi"
                            val ikonAdi = (args?.get("ikonAdi") as? String)
                                ?: "ic_cami_siluet"
                            val kalanDakika = (args?.get("kalanDakika") as? Number)?.toInt() ?: -1
                            val kalanSure = (args?.get("kalanSure") as? String) ?: ""
                            val hedefEpochMs = (args?.get("hedefEpochMs") as? Number)?.toLong() ?: 0L
                            val sehir = (args?.get("sehir") as? String) ?: "Nida"
                            val aktifVakit = (args?.get("aktifVakit") as? String) ?: ""
                            val aktifRenkArgb = (args?.get("aktifRenkArgb") as? Number)?.toInt()
                                ?: Color.parseColor("#FBBF24")
                            val vakitlerListesi = (args?.get("vakitler") as? List<*>) ?: emptyList<Any>()
                            val vakitlerArr = haritadanJsonDiziOlustur(vakitlerListesi)

                            bildirimAktifMi = true
                            sonBildirimId = bildirimId
                            sonKanalId = kanalId
                            sonKanalAdi = kanalAdi
                            sonIkonAdi = ikonAdi
                            sonKalanDakika = kalanDakika
                            sonKalanSure = kalanSure
                            sonHedefEpochMs = hedefEpochMs
                            sonSehir = sehir
                            sonAktifVakit = aktifVakit
                            sonAktifRenkArgb = aktifRenkArgb
                            sonVakitler = vakitlerArr

                            VakitAlarmReceiver.durumKaydetVeAlarmKur(
                                context = applicationContext,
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
                                vakitler = vakitlerArr
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("BILDIRIM_HATASI", e.message, null)
                        }
                    }

                    "alarmKanaliniHazirla" -> {
                        try {
                            val args = call.arguments as? Map<*, *>
                            val kanalId = (args?.get("kanalId") as? String)
                                ?: "namaz_alarm_varsayilan_v5"
                            val kanalAdi = (args?.get("kanalAdi") as? String)
                                ?: "Namaz Alarmları"
                            val rawSesAdi = args?.get("rawSesAdi") as? String
                            val sesAcik = (args?.get("sesAcik") as? Boolean) ?: true
                            val yenidenOlustur = (args?.get("yenidenOlustur") as? Boolean) ?: false
                            alarmKanaliniGarantile(
                                kanalId = kanalId,
                                kanalAdi = kanalAdi,
                                rawSesAdi = rawSesAdi,
                                sesAcik = sesAcik,
                                yenidenOlustur = yenidenOlustur
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("KANAL_HATASI", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    @Suppress("unused")
    private fun silmePendingIntent(bildirimId: Int): PendingIntent {
        val intent = Intent(deleteAction).apply { setPackage(packageName) }
        val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        } else {
            PendingIntent.FLAG_UPDATE_CURRENT
        }
        return PendingIntent.getBroadcast(this, bildirimId, intent, flags)
    }
}