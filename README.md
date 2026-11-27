# Latent

Yapay zeka, görüntü işleme, çip ve donanım dünyasını tek yerden takip etmek için kişisel bir uygulama.
**Haberler · Makaleler · Metotlar**

```
GitHub Actions (07:00 & 19:00 TR)  →  collector/collect.py  →  data/*.json  →  📱 Flutter app
        RSS + arXiv + HF Papers         GitHub Models ile ücretsiz TR özet
```

## Klasörler
| Yol | Ne |
|---|---|
| `collector/` | Python toplayıcı (kaynaklar: `sources.py`) |
| `data/` | Üretilen JSON (bot günceller, elle dokunma) |
| `.github/workflows/collect.yml` | 12 saatte bir çalışan zamanlayıcı |
| `app/` | Flutter uygulaması |

## Kurulum (bir kerelik)
1. GitHub'da **public** bir repo aç: `latent` (README eklemeden).
2. Bu klasörde:
   ```bash
   git init -b main
   git add .
   git commit -m "Latent: ilk sürüm"
   git remote add origin https://github.com/KULLANICI_ADIN/latent.git
   git push -u origin main
   ```
3. GitHub → repo → **Actions** sekmesi → *Latent veri toplayıcı* → **Run workflow** (ilk veriyi hemen üretir).
4. `app/lib/config.dart` içinde `githubUser`'ı kendi kullanıcı adınla değiştir.
5. Telefonu USB ile bağla (Geliştirici seçenekleri → USB hata ayıklama açık) ve:
   ```bash
   cd app
   flutter run --release
   ```
   ya da `flutter build apk --release` → `app/build/app/outputs/flutter-apk/app-release.apk`'yı telefona at.

> ⚠️ Projeyi yolunda Türkçe karakter (ç, ş, ğ…) olan bir klasörde derleme: Android derleyicisi hata verir.

## LLM (ücretsiz)
- Varsayılan: **GitHub Models** — Actions içindeki `GITHUB_TOKEN` ile çalışır, key gerekmez.
- Alternatif: [Google AI Studio](https://aistudio.google.com/apikey)'dan ücretsiz Gemini key al →
  repo **Settings → Secrets → Actions → New secret**: `GEMINI_API_KEY`. Varsa otomatik onu kullanır.
- Model değiştirmek için `LLM_MODELS` ortam değişkeni (virgülle).

## Yerelde toplayıcıyı çalıştırma
```bash
pip install -r collector/requirements.txt
python collector/collect.py          # LLM'siz: ham içerik
```
