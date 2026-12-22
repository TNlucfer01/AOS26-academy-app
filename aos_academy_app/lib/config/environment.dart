// AOS26: build settings for the Academy app.
//
// The backend address comes from the build, for example:
//   flutter run --dart-define=AOS26_API_URL=http://10.0.2.2:4000
// (10.0.2.2 is the PC itself, seen from the Android emulator.)

abstract final class Environment {
  /// Production: the shared backend on Render (aos26-api).
  static const productionApiUrl = String.fromEnvironment(
    'AOS26_API_URL',
    defaultValue: 'https://aos26-api.onrender.com',
  );

  /// Development: the backend running on this PC (`npm run dev` in back/,
  /// port 4000), seen from the Android emulator.
  static const developmentApiUrl = String.fromEnvironment(
    'AOS26_API_URL',
    defaultValue: 'http://10.0.2.2:4000',
  );

  /// Markitech support WhatsApp number for login help, when configured.
  static const markitechWhatsapp = String.fromEnvironment('AOS26_MARKITECH_WHATSAPP');
}
