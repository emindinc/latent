"""Ücretsiz LLM istemcisi (OpenAI uyumlu uç noktalar).

Öncelik sırası:
  1) GEMINI_API_KEY varsa  -> Google Gemini (ücretsiz katman)
  2) GITHUB_TOKEN varsa    -> GitHub Models (Actions içinde otomatik, ücretsiz)
  3) Hiçbiri yoksa         -> LLM devre dışı, ham içerik yayınlanır

Model listesini LLM_MODELS ortam değişkeniyle (virgülle) değiştirebilirsin.
"""
import json
import os
import re
import time

import requests


def _log(*a):
    print("[llm]", *a, flush=True)


def parse_json(text: str):
    if not text:
        return None
    text = re.sub(r"^```(?:json)?\s*|\s*```$", "", text.strip(), flags=re.MULTILINE)
    try:
        return json.loads(text)
    except json.JSONDecodeError:
        pass
    start, end = text.find("{"), text.rfind("}")
    if start != -1 and end > start:
        try:
            return json.loads(text[start:end + 1])
        except json.JSONDecodeError:
            return None
    return None


class LLM:
    def __init__(self):
        gemini = os.getenv("GEMINI_API_KEY", "").strip()
        github = (os.getenv("GH_MODELS_TOKEN") or os.getenv("GITHUB_TOKEN") or "").strip()
        custom = [m.strip() for m in os.getenv("LLM_MODELS", "").split(",") if m.strip()]
        self.enabled = True
        self.calls = 0
        self._last = 0.0
        self.extra = {}
        if gemini:
            self.provider = "gemini"
            self.url = "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions"
            self.key = gemini
            self.models = custom or ["gemini-flash-latest", "gemini-2.5-flash", "gemini-2.0-flash"]
            self.min_interval = 7.0
            self.extra = {"reasoning_effort": "low"}
        elif github:
            self.provider = "github"
            self.url = "https://models.github.ai/inference/chat/completions"
            self.key = github
            self.models = custom or ["openai/gpt-4.1-mini", "openai/gpt-4o-mini"]
            self.min_interval = 5.0
        else:
            self.provider = None
            self.enabled = False
        _log("sağlayıcı:", self.provider or "YOK (özetsiz mod)")

    def json_chat(self, system: str, user: str, max_tokens: int = 4000):
        if not self.enabled:
            return None
        for model in list(self.models):
            for attempt in range(3):
                wait = self.min_interval - (time.time() - self._last)
                if wait > 0:
                    time.sleep(wait)
                self._last = time.time()
                body = {
                    "model": model,
                    "messages": [
                        {"role": "system", "content": system},
                        {"role": "user", "content": user},
                    ],
                    "temperature": 0.3,
                    "max_tokens": max_tokens,
                    **self.extra,
                }
                try:
                    r = requests.post(
                        self.url,
                        headers={"Authorization": f"Bearer {self.key}", "Content-Type": "application/json"},
                        json=body,
                        timeout=150,
                    )
                except requests.RequestException as e:
                    _log(f"{model}: ağ hatası {e}")
                    time.sleep(5)
                    continue
                if r.status_code == 429:
                    _log(f"{model}: hız limiti, bekleniyor…")
                    time.sleep(20 * (attempt + 1))
                    continue
                if r.status_code in (401, 403):
                    _log(f"{model}: yetki hatası {r.status_code} {r.text[:200]}")
                    self.enabled = False
                    return None
                if r.status_code in (400, 404, 422):
                    _log(f"{model}: kullanılamıyor ({r.status_code}) {r.text[:200]}")
                    break  # sıradaki modele geç
                if r.status_code >= 500:
                    time.sleep(5)
                    continue
                try:
                    content = r.json()["choices"][0]["message"]["content"]
                except (KeyError, IndexError, ValueError, TypeError):
                    _log(f"{model}: beklenmeyen yanıt {r.text[:200]}")
                    continue
                data = parse_json(content)
                if data is not None:
                    self.calls += 1
                    # çalışan modeli öne al
                    self.models = [model] + [m for m in self.models if m != model]
                    return data
                _log(f"{model}: JSON çözülemedi, tekrar deneniyor")
        return None
