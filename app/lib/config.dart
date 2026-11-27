/// Veri kaynağı ayarları.
///
/// GitHub'a repo'yu yükledikten sonra sadece [githubUser] ve [githubRepo]'yu
/// değiştirmen yeterli. Uygulama verileri şuradan çeker:
///   https://raw.githubusercontent.com/KULLANICI/REPO/main/data/news.json
class AppConfig {
  static const githubUser = 'emindinc';
  static const githubRepo = 'latent';
  static const branch = 'main';

  static bool get isConfigured => githubUser != 'KULLANICI_ADIN';

  static String dataUrl(String file) =>
      'https://raw.githubusercontent.com/$githubUser/$githubRepo/$branch/data/$file';
}
