/// Configuration d'environnement pour l'app.
///
/// IMPORTANT — piège classique en développement local :
/// "localhost" ne veut PAS dire la même chose selon où tourne l'app :
///  - Simulateur iOS       -> localhost fonctionne (partage le réseau du Mac)
///  - Émulateur Android    -> localhost NE FONCTIONNE PAS, il faut 10.0.2.2
///    (10.0.2.2 est une adresse spéciale qui pointe vers la machine hôte
///    depuis l'intérieur de l'émulateur Android)
///  - Téléphone physique   -> il faut l'adresse IP locale de ta machine sur
///    le réseau Wi-Fi (ex. 192.168.1.x), le téléphone et l'ordinateur
///    doivent être sur le même réseau
///
/// On peut surcharger cette valeur au lancement sans recompiler :
///   flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000
class Env {
  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://localhost:3000',
  );
}