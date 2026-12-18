import 'package:sint/sint.dart';
import 'package:vrlizate_commons/vrlizate_commons.dart';

abstract final class VrCastTranslationConstants {
  static const String connectVisorWifiError =
      'Conecta el visor a una red Wi-Fi y vuelve a activar la vista.';
  static const String connectingWifiView = 'Conectando vista Wi-Fi…';
  static const String invalidViewLink = 'Enlace de vista no válido';
  static const String wifiNoAudio = 'Wi-Fi · Sin audio';
  static const String viewPausedCheckWifi =
      'Vista pausada · Comprueba la Wi-Fi del visor';
  static const String viewPaused = 'Vista pausada';

  static const Map<String, String> esTranslations = <String, String>{
    connectVisorWifiError: connectVisorWifiError,
    connectingWifiView: connectingWifiView,
    invalidViewLink: invalidViewLink,
    wifiNoAudio: wifiNoAudio,
    viewPausedCheckWifi: viewPausedCheckWifi,
    viewPaused: viewPaused,
  };

  static const Map<String, String> enTranslations = <String, String>{
    connectVisorWifiError:
        'Connect the visor to a Wi-Fi network and enable view casting again.',
    connectingWifiView: 'Connecting Wi-Fi view…',
    invalidViewLink: 'Invalid view link',
    wifiNoAudio: 'Wi-Fi · No audio',
    viewPausedCheckWifi: 'View paused · Check the visor Wi-Fi',
    viewPaused: 'View paused',
  };

  static void registerTranslations() {
    VrTranslationRegistry.registerModule(
      moduleId: 'vrlizate_cast',
      es: esTranslations,
      en: enTranslations,
    );
  }

  static String localized(String key) {
    registerTranslations();
    return key.tr;
  }
}
