"""Ücretsiz LLM istemcisi (OpenAI uyumlu uç noktalar) — sağlayıcı zinciriyle.

Kullanılabilir sağlayıcılar sırayla denenir; biri kalıcı hata verirse (yetki,
günlük limit) bir sonrakine geçilir:
  1) Google Gemini  (GEMINI_API_KEY — ücretsiz katman, önerilen)
  2) Groq           (GROQ_API_KEY — ücretsiz katman, yedek)
  3) GitHub Models  (GITHUB_TOKEN — Actions içinde otomatik; servis kapanmış olabilir)
LLM_ORDER=groq,gemini,github ile sırayı değiştirebilirsin.
Tüm olaylar self.events listesine yazılır (meta.json'a kaydedilir).
"""
import json
import os
import re
import time

import requests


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


def _providers():
    out = {}
    gh = (os.getenv("GH_MODELS_TOKEN") or os.getenv("GITHUB_TOKEN") or "").strip()
    if gh:
        out["github"] = {
            "url": "https://models.github.ai/inference/chat/completions",
            "key": gh,
            "models": ["openai/gpt-4.1-mini", "openai/gpt-4o-mini"],
            "interval": 5.0,
            "max_out": 4000,
            "extra": {},
        }
    gem = os.getenv("GEMINI_API_KEY", "").strip()
    if gem:
        out["gemini"] = {
            "url": "https://generativelanguage.googleapis.com/v1beta/openai/chat/completions",
            "key": gem,
            "models": ["gemini-flash-latest", "gemini-2.5-flash", "gemini-flash-lite-latest", "gemini-2.0-flash"],
            "interval": 6.5,
            "max_out": 8000,
            "extra": {"reasoning_effort": "low"},
        }
    groq = os.getenv("GROQ_API_KEY", "").strip()
    if groq:
        out["groq"] = {
            "url": "https://api.groq.com/openai/v1/chat/completions",
            "key": groq,
            "models": ["llama-3.3-70b-versatile", "openai/gpt-oss-120b"],
            "interval": 20.0,
            "max_out": 4000,
            "extra": {},
        }
    order = [p.strip() for p in os.getenv("LLM_ORDER", "gemini,groq,github").split(",") if p.strip()]
    chain = [dict(name=n, **out[n]) for n in order if n in out]
    custom = [m.strip() for m in os.getenv("LLM_MODELS", "").split(",") if m.strip()]
    if custom and chain:
        chain[0]["models"] = custom
    return chain


class LLM:
    def __init__(self):
        self.chain = _providers()
        self.calls = 0
        self.failures = 0
        self.events = []
        self._last = 0.0
        self._fails_in_row = 0
        self.used = set()
        self._log("zincir: " + (", ".join(p["name"] for p in self.chain) or "YOK (özetsiz mod)"))

    def _log(self, msg):
        print("[llm]", msg, flush=True)
        if len(self.events) < 60:
            self.events.append(f"{time.strftime('%H:%M:%S')} {msg}"[:300])

    @property
    def enabled(self):
        return bool(self.chain)

    @property
    def provider(self):
        return self.chain[0]["name"] if self.chain else None

    def _drop_provider(self, reason):
        p = self.chain.pop(0)
        self._log(f"{p['name']} devre dışı: {reason}")
        self._fails_in_row = 0

    def json_chat(self, system: str, user: str, max_tokens: int = 3500):
        while self.chain:
            result = self._try_provider(self.chain[0], system, user, max_tokens)
            if result == "DROP":
                continue
            if result is None:
                self.failures += 1
                self._fails_in_row += 1
                if self._fails_in_row >= 3:
                    self._drop_provider("art arda 3 başarısız istek")
                    continue
                return None
            self._fails_in_row = 0
            self.calls += 1
            self.used.add(self.chain[0]["name"])
            return result
        return None

    def _try_provider(self, p, system, user, max_tokens):
        for model in list(p["models"]):
            for attempt in range(3):
                wait = p["interval"] - (time.time() - self._last)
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
                    "max_tokens": min(max_tokens, p["max_out"]),
                    **p["extra"],
                }
                try:
                    r = requests.post(
                        p["url"],
                        headers={"Authorization": f"Bearer {p['key']}", "Content-Type": "application/json"},
                        json=body,
                        timeout=180,
                    )
                except requests.RequestException as e:
                    self._log(f"{model}: ağ hatası {type(e).__name__}")
                    time.sleep(4)
                    continue
                code = r.status_code
                if code == 200:
                    try:
                        payload = r.json()
                    except ValueError:
                        # JSON olmayan 200 (ör. "OK"): servis ölü/taşınmış
                        self._log(f"{model}: JSON olmayan yanıt {r.text[:80]!r}")
                        self._drop_provider("geçersiz yanıt (servis kapalı olabilir)")
                        return "DROP"
                    try:
                        choice = payload["choices"][0]
                        content = choice["message"]["content"]
                    except (KeyError, IndexError, TypeError):
                        self._log(f"{model}: beklenmeyen yanıt {r.text[:160]}")
                        continue
                    data = parse_json(content)
                    if data is not None:
                        p["models"] = [model] + [m for m in p["models"] if m != model]
                        return data
                    self._log(f"{model}: JSON çözülemedi (finish={choice.get('finish_reason')})")
                    continue
                snippet = r.text[:220].replace("\n", " ")
                if code in (401, 403) or (code == 400 and "api key" in snippet.lower()):
                    self._log(f"{model}: yetki {code} {snippet}")
                    self._drop_provider(f"yetki hatası {code}")
                    return "DROP"
                if code == 429:
                    retry = r.headers.get("retry-after")
                    try:
                        retry_s = float(retry) if retry else 0.0
                    except ValueError:
                        retry_s = 0.0
                    self._log(f"{model}: 429 retry-after={retry} {snippet}")
                    low = snippet.lower()
                    if retry_s > 90 or "per day" in low or "86400" in low or "quota" in low:
                        self._drop_provider("kota doldu")
                        return "DROP"
                    time.sleep(max(retry_s, 15 * (attempt + 1)))
                    continue
                if code in (400, 404, 413, 422):
                    self._log(f"{model}: {code} {snippet}")
                    break  # sıradaki model
                self._log(f"{model}: {code} {snippet}")
                time.sleep(5)
        return None
