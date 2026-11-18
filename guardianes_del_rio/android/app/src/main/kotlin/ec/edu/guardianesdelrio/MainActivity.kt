package ec.edu.guardianesdelrio

import android.os.Bundle
import android.util.Log
import com.mapbox.common.TelemetryUtils
import io.flutter.embedding.android.FlutterActivity

class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        disableMapboxTelemetry()
        super.onCreate(savedInstanceState)
    }

    /**
     * App para niños: sin telemetría de terceros (plan §2.4). Se apaga antes de
     * crear cualquier mapa.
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
    }
}
