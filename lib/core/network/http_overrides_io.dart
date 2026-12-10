import 'dart:io';

class DevHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback = (X509Certificate cert, String host, int port) {
        // Trust self-signed certificates for development / testing server
        return true;
      };
  }
}

void setupHttpOverrides() {
  HttpOverrides.global = DevHttpOverrides();
}
