package ec.edu.guardianesdelrio

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Build
import android.os.Bundle
import android.util.Log
import com.mapbox.common.TelemetryUtils
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        disableMapboxTelemetry()
        createFloodAlertsChannel()
        super.onCreate(savedInstanceState)
    }

    /**
     * Canal de importancia alta para las alertas de crecida (ADR-0037): suena y
     * aparece arriba de la pantalla. El backend envía esos avisos con
     * `channel_id = flood_alerts`; los demás (el estado de un reporte) van al
     * canal por defecto. Crearlo otra vez no cambia lo que la persona ajustó.
     */
    private fun createFloodAlertsChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val channel = NotificationChannel(
            FLOOD_CHANNEL_ID,
            "Alertas de crecida",
            NotificationManager.IMPORTANCE_HIGH,
        ).apply {
            description = "Avisos de crecida y lluvias fuertes en Loja."
        }
        getSystemService(NotificationManager::class.java)?.createNotificationChannel(channel)
    }

    /**
     * Sin telemetría de terceros: la usan adolescentes de 13 a 17 años (plan
     * §2.4, LOPDP). Se apaga antes de crear cualquier mapa.
     *
     * Es lo que hace por dentro `MapTelemetry.setUserTelemetryRequestState(false)`,
     * que no se puede llamar desde aquí: su proveedor es interno del SDK 11.35.0.
     * Mapbox sigue enviando el evento de usuario activo con el que factura; ese no
     * se puede apagar.
     */
    private fun disableMapboxTelemetry() {
        TelemetryUtils.setEventsCollectionState(false) { result ->
            result.onError { error ->
                Log.w(TAG, "No se pudo apagar la telemetría de Mapbox: ${error.message}")
            }
            result.onValue {
                Log.d(
                    TAG,
                    "Telemetría de Mapbox apagada: " +
                        "${TelemetryUtils.getClientServerEventsCollectionState()}",
                )
            }
        }
    }

    private companion object {
        const val TAG = "GuardianesMapbox"
        const val FLOOD_CHANNEL_ID = "flood_alerts"
    }
}
