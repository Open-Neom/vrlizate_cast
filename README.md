# vrlizate_cast

![Arquitectura de vrlizate_cast](doc/overview.png)

Proyección LAN en vivo desde el visor VR hacia un navegador web, TV, PC o el segundo smartphone mando para el **VRlizate SDK** (`v1.0.0`). Soporta vista previa **HTTP JPEG** multiplataforma con token + PIN de 4 dígitos y transmisión de vídeo **WebRTC** en LAN con cortina de privacidad en navegación (`VrCastPrivacyCurtain`).

> Versión actual: **1.0.0**. Consulta [CHANGELOG.md](CHANGELOG.md). La imagen viaja únicamente por red local Wi-Fi (sin servidores STUN/TURN en Internet) mientras el mando conserva su enlace Bluetooth independiente.

---

## ¿Qué resuelve y cuándo usarlo?

- **Mostrar lo que ve el usuario del visor en tiempo real:** comparte un enlace HTTP local (`/`, `/frame.jpg`, `/stats`) protegido con token bearer renovable por sesión (caduca a la hora) y PIN opcional de 4 dígitos (`VrCastAccessPolicy`).
- **Previsualización integrada en el segundo smartphone:** `VrCastPreview` se incrusta directamente en la pantalla del mando (con caída automática a JPEG si WebRTC no está disponible).
- **Vídeo WebRTC en LAN con protección de privacidad:** combina `VrCastNavigationGuard` y `VrCastPrivacyCurtain` sobre tu `Navigator` para ocultar al instante pantallas privadas (login, emparejamiento, ajustes) antes de entregar cualquier frame.
- **Perfiles de calidad y telemetría en vivo:** alterna `VrCastQualityPreset` (`lowLatency`, `balanced`, `highDefinition`) e inspecciona FPS, bytes y espectadores activos con `VrCastTelemetrySnapshot`.

---

## Instalación

```yaml
dependencies:
  vrlizate_cast: ^1.0.0
```

> **Nota para captura WebRTC en iOS/iPadOS:** el paquete incluye una copia parcheada reproducible de `flutter_webrtc 1.6.2+hotfix.3` en [`third_party/flutter_webrtc`](third_party/flutter_webrtc/UPSTREAM.md). Una app host independiente que active captura ReplayKit en iOS debe añadir el `dependency_overrides` en su `pubspec.yaml` (los overrides no se heredan automáticamente).

---

## Ejemplos de implementación

Consulta los 3 escenarios verificables en [example/vrlizate_cast_example.dart](example/vrlizate_cast_example.dart) y las integraciones de host/receptor a continuación.

### 1. Compartir vista previa JPEG LAN protegida con PIN (`VrCastHost`)

```dart
import 'package:vrlizate_cast/vrlizate_cast.dart';

final host = VrCastHost(
  qualityPreset: VrCastQualityPreset.balanced,
  accessPolicy: VrCastAccessPolicy(pinCode: '4821', maxViewers: 4),
);

await host.start(); // Comparte host.preferredViewerUri en LAN
// En el árbol de tu experiencia VR:
VrCastSurface(host: host, enabled: routeActive, child: immersiveExperience);
// En el receptor (navegador o segundo smartphone):
VrCastPreview(uri: session.viewerUri);
```

### 2. Añadir vídeo WebRTC LAN con cortina de privacidad en navegación

```dart
final realtime = VrCastRealtimeHost();
final host = VrCastHost(realtime: realtime);
final navigationGuard = VrCastNavigationGuard(
  hasVideoSession: () => realtime.hasVideoSession,
  suspendCapture: realtime.suspendBeforeNavigation,
);

MaterialApp(
  navigatorObservers: [navigationGuard],
  builder: (_, child) => VrCastPrivacyCurtain(
    obscured: navigationGuard.obscured,
    child: child!,
  ),
  home: VrCastSurface(host: host, enabled: true, child: immersiveExperience),
);
```

### 3. Consultar telemetría de transmisión (`VrCastTelemetrySnapshot`)

```dart
final snapshot = VrCastTelemetrySnapshot.fromStats(
  hostStats,
  elapsed: const Duration(seconds: 10),
  activeViewers: 2,
  fpsCap: 24,
);
print('${snapshot.estimatedFps.toStringAsFixed(1)} FPS · ${snapshot.bytesSent} B');
```

---

## Alcance técnico, WebRTC y privacidad

- **Transporte HTTP JPEG:** IPv4 local con token bearer aleatorio, PIN opcional de 4 dígitos, `Cache-Control: no-store`, una captura en vuelo y límite configurable `maxViewers`.
- **Vídeo WebRTC (visor iOS/iPadOS → mando Android/iOS):** objetivo configurado hasta **24 FPS**, **1.8 Mbps** y **1280×720** (H.264 preferido, solo vídeo sin audio ni micrófono, sin STUN/TURN, 1 espectador WebRTC). Un visor Android usa vista previa JPEG hasta integrar captura nativa `MediaProjection`.
- **Consentimiento y cortina de privacidad:** la primera captura iOS abre el diálogo nativo de ReplayKit (plazo 45 s) y exige el ACK `cancelPendingDisplayMedia` antes de solicitarla; si falta el parche nativo responde `capture-privacy-unavailable` sin abrir aviso. Usa siempre `VrCastNavigationGuard` + `VrCastPrivacyCurtain` juntos; si falla la parada nativa la cortina permanece cerrada.
- **Compatibilidad de dependencias:** `image` se mantiene `<4.11.0` para convivir con `archive 4.3.0` usado por los perfiles ZIP de `vrlizate_apps`.

---

## Verificación

```sh
flutter analyze
flutter test
```

## Licencia

Apache License 2.0 — consulta [LICENSE](LICENSE).
