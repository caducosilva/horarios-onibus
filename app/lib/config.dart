/// Configurações de repositório usadas para atualização OTA e releases de Horários Ônibus.
class AppConfig {
  static const String appName = 'Horários Ônibus';
  static const String githubOwner = 'caducosilva';
  static const String githubRepo = 'horarios-onibus';

  /// JSON de horários servido direto do repositório (atualizado automaticamente).
  static const String schedulesRawUrl =
      'https://raw.githubusercontent.com/$githubOwner/$githubRepo/main/app/assets/schedules.json';

  /// API de releases — usada para avisar sobre nova versão do APK e auto-update.
  static const String latestReleaseApi =
      'https://api.github.com/repos/$githubOwner/$githubRepo/releases/latest';

  static const String releasesPageUrl =
      'https://github.com/$githubOwner/$githubRepo/releases/latest';

  static const String sourceUrl =
      'https://github.com/$githubOwner/$githubRepo';

  static const String fonteOficial =
      'https://mobilidadeservicos.mogidascruzes.sp.gov.br/site/transportes';

  /// Horários de São Carlos: portal oficial da concessionária SOU.
  static const String saoCarlosUrl = 'https://bus2.info/2you/#/41r5p';
}
