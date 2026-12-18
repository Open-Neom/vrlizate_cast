import 'package:flutter/foundation.dart';
import 'package:vrlizate_cast/vrlizate_cast.dart';

/// Escenario 1: Configurar política de acceso con PIN de 4 dígitos y límite
/// de espectadores simultáneos para proyectar el visor en LAN.
void scenarioPinAccessPolicy() {
  final policy = VrCastAccessPolicy(pinCode: '4829', maxViewers: 3);

  assert(policy.requiresPin && policy.maxViewers == 3);
  debugPrint(
    '[1] Política LAN lista: PIN requerido=${policy.requiresPin}, '
    'máx. espectadores=${policy.maxViewers}',
  );
}

/// Escenario 2: Evaluar perfiles de calidad (`lowLatency`, `balanced`, `highDefinition`)
/// para elegir el equilibrio entre ancho de banda y nitidez.
void scenarioQualityPresets() {
  final presets = VrCastQualityPreset.values;
  assert(presets.contains(VrCastQualityPreset.lowLatency));
  assert(presets.contains(VrCastQualityPreset.balanced));
  assert(presets.contains(VrCastQualityPreset.highDefinition));
  debugPrint(
    '[2] Presets de proyección: ${presets.map((p) => p.name).join(', ')}',
  );
}

/// Escenario 3: Generar una instantánea de telemetría (FPS estimado, bytes y
/// espectadores activos) para mostrar en el HUD de diagnóstico del host.
void scenarioTelemetrySnapshot() {
  const stats = VrCastStats(
    captureCount: 240,
    deliveredFrames: 236,
    bytesSent: 1850000,
    droppedFrames: 4,
    lastCaptureDuration: Duration(milliseconds: 14),
  );
  final snapshot = VrCastTelemetrySnapshot.fromStats(
    stats,
    elapsed: const Duration(seconds: 10),
    activeViewers: 2,
    fpsCap: 24,
  );

  assert(snapshot.framesSent == 236 && snapshot.activeViewers == 2);
  assert(snapshot.estimatedFps > 20.0);
  debugPrint(
    '[3] Telemetría Cast: ${snapshot.estimatedFps.toStringAsFixed(1)} FPS | '
    '${(snapshot.bytesSent / 1024).toStringAsFixed(0)} KiB | '
    'espectadores=${snapshot.activeViewers}',
  );
}

void main() {
  scenarioPinAccessPolicy();
  scenarioQualityPresets();
  scenarioTelemetrySnapshot();
}
