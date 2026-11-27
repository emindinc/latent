"""Latent toplayıcı: haberleri ve makaleleri çeker, etiketler, sıralar, Türkçe anlatır.

Çalıştırma:  python collector/collect.py
Çıktı:       data/news.json, data/papers.json, data/meta.json
"""
import calendar
import datetime as dt
import hashlib
import html
import json
import math
import re
import sys
import time
from pathlib import Path

import feedparser
import requests

try:
    import trafilatura
except ImportError:  # yerelde kurulu değilse tam metin olmadan çalışır
    trafilatura = None

sys.path.insert(0, str(Path(__file__).resolve().parent))
from llm import LLM  # noqa: E402
from sources import EXCLUDE, METHOD_RULES, NEWS_FEEDS, TAG_RULES, TOPIC_TAGS  # noqa: E402

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
UA = "Mozilla/5.0 (compatible; LatentReader/1.0; RSS reader)"
BROWSER_UA = ("Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
              "(KHTML, like Gecko) Chrome/131.0 Safari/537.36")
NOW = time.time()
START = time.monotonic()

NEWS_KEEP_DAYS = 7
PAPER_KEEP_DAYS = 14
MAX_NEWS = 160
MAX_PAPERS = 120
MAX_NEWS_LLM = 30       # bir çalıştırmada Türkçeleştirilecek en fazla haber
MAX_PAPERS_LLM = 12     # bir çalıştırmada Türkçeleştirilecek en fazla makale
LLM_BUDGET_S = 34 * 60  # LLM işlerine ayrılan toplam süre
NEWS_TEXT_CHARS = 10000
PAPER_TEXT_CHARS = 14000

SUMMARY_FIELDS = ("title_tr", "summary", "detail", "why", "terms", "tldr", "abstract_tr")


def log(*a):
    print(*a, flush=True)


def clean(s, limit=None):
    s = html.unescape(re.sub(r"<[^>]+>", " ", s or ""))
    s = re.sub(r"\s+", " ", s).strip()
    if limit and len(s) > limit:
        s = s[:limit].rsplit(" ", 1)[0] + "…"
    return s


def sid(s):
    return hashlib.sha1(s.encode()).hexdigest()[:12]


def iso(ts):
    return dt.datetime.fromtimestamp(ts, dt.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def parse_iso(s):
    try:
        return dt.datetime.fromisoformat(s.replace("Z", "+00:00")).timestamp()
    except (ValueError, AttributeError):
        return None


def norm_title(t):
    return re.sub(r"[^a-z0-9]+", " ", t.lower()).strip()[:70]


def tags_for(text):
    return [t for t, rx in TAG_RULES.items() if rx.search(text)]


def load_json(name):
    p = DATA / name
    if p.exists():
        try:
            return json.loads(p.read_text(encoding="utf-8"))
        except json.JSONDecodeError:
            pass
    return {}


def save_json(name, obj):
    DATA.mkdir(exist_ok=True)
    (DATA / name).write_text(json.dumps(obj, ensure_ascii=False, indent=1), encoding="utf-8")


def http_get(url, **kw):
    r = requests.get(url, headers={"User-Agent": UA}, timeout=25, **kw)
    r.raise_for_status()
    return r


def budget_left():
    return LLM_BUDGET_S - (time.monotonic() - START)


def page_text(url, limit):
    """Sayfanın ana metnini çıkarır (reklam/menü olmadan). Başarısızsa boş döner."""
    if trafilatura is None:
        return ""
    try:
        r = requests.get(url, headers={"User-Agent": BROWSER_UA, "Accept-Language": "en-US,en;q=0.8"}, timeout=20)
        if r.status_code != 200 or "html" not in r.headers.get("content-type", "html"):
            return ""
        txt = trafilatura.extract(r.text, url=url, include_comments=False, include_tables=False,
                                  favor_recall=True) or ""
    except Exception:  # noqa: BLE001
        return ""
    txt = re.sub(r"\n{3,}", "\n\n", txt).strip()
    return txt[:limit]


# --------------------------------------------------------------------------- yazım kuralları

SYSTEM_TR = """Sen Türkçe yazan, titiz bir teknoloji editörüsün. Okuyucun görüntü işleme (computer vision) alanında çalışan bir bilgisayar mühendisi.

YAZIM KURALLARI:
1. Tüm açıklamalar akıcı, doğal TÜRKÇE olacak.
2. Teknik terimler ve kısaltmalar İNGİLİZCE kalır. Bir teknik terim metinde İLK kez geçtiğinde hemen ardından parantez içinde kısa Türkçe karşılığını yaz. Örnekler: "inference (çıkarım)", "fine-tuning (ince ayar)", "latency (gecikme)", "backbone (omurga ağ)", "throughput (işlem hacmi)". Aynı terim tekrar geçerse parantez kullanma.
3. Şirket, ürün, model ve kişi adlarına (NVIDIA, GPT-5, H100) parantez ekleme.
4. Abartı, reklam dili, tekrar yok. Net ve bilgi yoğun yaz. Rakamları ve somut detayları koru.
5. Sadece verilen metne dayan; bilmediğin bir şeyi uydurma.
6. LaTeX kullanma. Matematik gerekiyorsa düz metin/Unicode yaz (ör. O(N²), α, √d).
7. Yanıtın SADECE geçerli JSON olsun."""


def clean_terms(v):
    out = []
    for t in v or []:
        if not isinstance(t, dict):
            continue
        term, d = str(t.get("term", "")).strip(), str(t.get("def", "")).strip()
        if term and d:
            out.append({"term": term, "tr": str(t.get("tr", "")).strip(), "def": d})
    return out[:6]


def apply_fields(item, data, fields):
    if not isinstance(data, dict):
        return False
    ok = False
    for f in fields:
        v = data.get(f)
        if f == "terms":
            v = clean_terms(v)
        elif isinstance(v, str):
            v = re.sub(r"\\[()\[\]]", "", v).replace("$", "").strip()
        if v:
            item[f] = v
            ok = True
    return ok


# --------------------------------------------------------------------------- haberler

def entry_image(e):
    for key in ("media_content", "media_thumbnail"):
        for m in e.get(key) or []:
            if m.get("url") and not m["url"].endswith((".mp4", ".mp3")):
                return m["url"]
    for link in e.get("links", []):
        if link.get("rel") == "enclosure" and (link.get("type") or "").startswith("image"):
            return link.get("href")
    blob = e.get("summary", "") or ""
    if e.get("content"):
        blob += e["content"][0].get("value", "")
    m = re.search(r'<img[^>]+src="(https?://[^"]+)"', blob)
    return m.group(1) if m else None


def fetch_feed(src):
    try:
        feed = feedparser.parse(http_get(src["url"]).content)
    except Exception as e:  # noqa: BLE001
        log(f"  ! {src['name']}: {e}")
        return []
    out = []
    for e in feed.entries[:40]:
        url, title = e.get("link"), clean(e.get("title"))
        if not url or not title:
            continue
        ts = None
        for k in ("published_parsed", "updated_parsed"):
            if e.get(k):
                ts = calendar.timegm(e[k])
                break
        ts = min(ts or NOW, NOW)
        if NOW - ts > NEWS_KEEP_DAYS * 86400:
            continue
        body = e.get("summary") or (e.get("content") or [{}])[0].get("value", "")
        excerpt = clean(body, 700)
        points = 0
        if "hnrss" in src["url"]:
            m = re.search(r"Points:\s*(\d+)", body or "")
            points = int(m.group(1)) if m else 0
            excerpt = ""
        if EXCLUDE.search(title):
            continue
        tags = tags_for(f"{title} {excerpt}")
        if src.get("filter") and not (set(tags) & TOPIC_TAGS):
            continue
        if not set(tags) & TOPIC_TAGS:
            tags = list(dict.fromkeys(src.get("tags", []) + tags))
        out.append({
            "id": sid(url),
            "title": title,
            "url": url,
            "source": src["name"],
            "published": iso(ts),
            "tags": tags,
            "excerpt": excerpt,
            "image": entry_image(e),
            "points": points,
            "_w": src.get("weight", 1.0),
        })
    log(f"  · {src['name']}: {len(out)}")
    return out


def news_score(it):
    ts = parse_iso(it["published"]) or NOW
    age_h = max(0.0, (NOW - ts) / 3600)
    s = it.get("_w", it.get("w", 1.0))
    tags = set(it["tags"])
    if "cv" in tags:
        s += 1.2
    if tags & {"chip", "hw"}:
        s += 0.4
    if "research" in tags:
        s += 0.2
    s += min(it.get("points", 0), 800) / 400
    return round(s * math.exp(-age_h / 48), 4)


def collect_news(llm):
    log("Haberler çekiliyor…")
    fresh = []
    for src in NEWS_FEEDS:
        fresh.extend(fetch_feed(src))

    old = {i["id"]: i for i in load_json("news.json").get("items", [])}
    merged, seen_titles = {}, set()
    for it in fresh + list(old.values()):
        if it["id"] in merged or EXCLUDE.search(it["title"]):
            continue
        ts = parse_iso(it["published"]) or NOW
        if NOW - ts > NEWS_KEEP_DAYS * 86400:
            continue
        nt = norm_title(it["title"])
        if nt in seen_titles:
            continue
        seen_titles.add(nt)
        prev = old.get(it["id"], {})
        for f in SUMMARY_FIELDS:
            if prev.get(f) and not it.get(f):
                it[f] = prev[f]
        it.setdefault("_w", prev.get("w", 1.0))
        merged[it["id"]] = it

    items = list(merged.values())
    for it in items:
        it["score"] = news_score(it)
    items.sort(key=lambda x: x["score"], reverse=True)
    items = items[:MAX_NEWS]

    pending = [i for i in items if not i.get("detail")][:MAX_NEWS_LLM]
    if llm.enabled and pending:
        log(f"LLM: {len(pending)} haber Türkçeleştirilecek")
        done = 0
        for it in pending:
            if not llm.enabled or budget_left() < 6 * 60:
                log("  (süre/kota sınırı — kalanlar sonraki çalıştırmaya)")
                break
            done += summarize_news(llm, it)
        log(f"  ✓ {done}/{len(pending)} haber hazır")

    brief = None
    if llm.enabled and budget_left() > 60:
        brief = build_brief(llm, items)
    brief = brief or load_json("news.json").get("brief")
    items.sort(key=lambda x: x["published"], reverse=True)
    for it in items:
        it["w"] = it.pop("_w", it.get("w", 1.0))
    return {"generated_at": iso(NOW), "brief": brief, "items": items}


def summarize_news(llm, it):
    text = page_text(it["url"], NEWS_TEXT_CHARS)
    if len(text) < 400:
        text = it.get("excerpt", "")
    payload = {"source": it["source"], "title": it["title"], "text": text or "(metin yok — sadece başlık)"}
    user = (
        "Aşağıdaki haber için JSON üret:\n"
        "- title_tr: Türkçe, net başlık (en fazla 90 karakter)\n"
        "- summary: 3-4 cümlelik Türkçe özet (haberin özü)\n"
        "- detail: haberin DETAYLI Türkçe anlatımı. Haberdeki tüm önemli bilgileri (ne oldu, kim, nasıl, "
        "teknik detaylar, rakamlar, alıntıların özü, bağlam ve sonraki adımlar) kapsayan 3-7 paragraflık akıcı "
        "bir metin (kaynak uzunsa 300-600 kelime, kısaysa daha kısa). Birebir çeviri yapma; kendi cümlelerinle, "
        "eksiksiz anlat. Paragrafları boş satırla (\\n\\n) ayır. Uygunsa '### Alt başlık' satırları kullan.\n"
        "- why: okuyucu için neden önemli olduğunu anlatan TEK cümle\n"
        "- terms: metindeki 2-5 teknik terim; her biri {\"term\": \"İngilizce terim\", \"tr\": \"kısa Türkçe "
        "karşılık\", \"def\": \"1-2 cümlelik Türkçe açıklama\"}. Herkesin bildiği terimleri (AI, internet) alma.\n"
        'Biçim: {"title_tr": "...", "summary": "...", "detail": "...", "why": "...", "terms": [...]}\n\n'
        + json.dumps(payload, ensure_ascii=False)
    )
    data = llm.json_chat(SYSTEM_TR, user, max_tokens=3500)
    return 1 if apply_fields(it, data, ("title_tr", "summary", "detail", "why", "terms")) else 0


def build_brief(llm, items):
    top = sorted(items, key=lambda x: x["score"], reverse=True)[:10]
    payload = [{"title": i.get("title_tr") or i["title"], "summary": (i.get("summary") or i.get("excerpt", ""))[:300],
                "tags": i["tags"]} for i in top]
    user = (
        "Bunlar son 12 saatin en önemli teknoloji haberleri. Bir brif hazırla:\n"
        "- hook: telefona bildirim olarak gidecek, merak uyandıran ama clickbait olmayan TEK cümle "
        "(en fazla 110 karakter, içerik odaklı)\n"
        "- bullets: en önemli 3 gelişme, her biri tek cümle\n"
        'Biçim: {"hook": "...", "bullets": ["...", "...", "..."]}\n\n'
        + json.dumps(payload, ensure_ascii=False)
    )
    data = llm.json_chat(SYSTEM_TR, user, max_tokens=1200)
    if not isinstance(data, dict) or not data.get("hook"):
        return None
    return {"hook": data["hook"], "bullets": [b for b in data.get("bullets", []) if b][:3], "generated_at": iso(NOW)}


# --------------------------------------------------------------------------- makaleler

def arxiv_base(aid):
    return re.sub(r"v\d+$", "", aid.split("/")[-1])


def fetch_hf_papers():
    out = []
    dates = [None] + [(dt.datetime.now(dt.timezone.utc) - dt.timedelta(days=d)).strftime("%Y-%m-%d") for d in (1, 2)]
    for d in dates:
        try:
            params = {"limit": 100}
            if d:
                params["date"] = d
            data = http_get("https://huggingface.co/api/daily_papers", params=params).json()
        except Exception as e:  # noqa: BLE001
            log(f"  ! HF papers ({d or 'bugün'}): {e}")
            continue
        for row in data:
            p = row.get("paper") or {}
            aid = p.get("id")
            if not aid:
                continue
            ts = parse_iso(row.get("publishedAt") or p.get("publishedAt") or "") or NOW
            out.append({
                "id": arxiv_base(aid),
                "title": clean(p.get("title") or row.get("title")),
                "authors": [a.get("name") for a in p.get("authors", []) if a.get("name")][:8],
                "abstract": clean(p.get("summary") or row.get("summary")),
                "published": iso(ts),
                "upvotes": int(p.get("upvotes") or 0),
                "github": p.get("githubRepo"),
                "source": "hf",
                "categories": [],
            })
    log(f"  · Hugging Face Daily Papers: {len(out)}")
    return out


def fetch_arxiv(category="cs.CV", n=80):
    url = "https://export.arxiv.org/api/query"
    params = {"search_query": f"cat:{category}", "sortBy": "submittedDate", "sortOrder": "descending",
              "max_results": n}
    try:
        feed = feedparser.parse(http_get(url, params=params).content)
    except Exception as e:  # noqa: BLE001
        log(f"  ! arXiv {category}: {e}")
        return []
    out = []
    for e in feed.entries:
        ts = calendar.timegm(e.published_parsed) if e.get("published_parsed") else NOW
        out.append({
            "id": arxiv_base(e.get("id", "")),
            "title": clean(e.get("title")),
            "authors": [a.get("name") for a in e.get("authors", [])][:8],
            "abstract": clean(e.get("summary")),
            "published": iso(ts),
            "upvotes": 0,
            "github": None,
            "source": "arxiv",
            "categories": [t.get("term") for t in e.get("tags", []) if t.get("term")][:5],
        })
    log(f"  · arXiv {category}: {len(out)}")
    return out


def paper_enrich(p):
    text = f"{p['title']} {p['abstract']}"
    p["methods"] = [m for m, rx in METHOD_RULES.items() if rx.search(text)][:6]
    tags = [t for t in tags_for(text) if t in ("cv", "robot", "hw", "chip")]
    if "cs.CV" in p.get("categories", []) and "cv" not in tags:
        tags.insert(0, "cv")
    p["tags"] = tags
    p["url"] = f"https://arxiv.org/abs/{p['id']}"
    p["pdf"] = f"https://arxiv.org/pdf/{p['id']}"
    p["hf"] = f"https://huggingface.co/papers/{p['id']}"
    ts = parse_iso(p["published"]) or NOW
    age_d = max(0.0, (NOW - ts) / 86400)
    s = 1.0 + math.log1p(p.get("upvotes", 0)) * 0.9
    if "cv" in tags:
        s += 1.0
    if p.get("github"):
        s += 0.3
    p["score"] = round(s * math.exp(-age_d / 4), 4)
    return p


def collect_papers(llm):
    log("Makaleler çekiliyor…")
    hf = fetch_hf_papers()
    time.sleep(1)
    ax = fetch_arxiv("cs.CV", 80)

    old = {p["id"]: p for p in load_json("papers.json").get("items", [])}
    merged = {}
    for p in hf + ax:
        if not p["id"] or not p["title"]:
            continue
        if p["id"] in merged:
            merged[p["id"]]["categories"] = merged[p["id"]]["categories"] or p["categories"]
            continue
        merged[p["id"]] = p
    for pid, p in old.items():
        ts = parse_iso(p["published"]) or NOW
        if pid not in merged and NOW - ts <= PAPER_KEEP_DAYS * 86400:
            merged[pid] = p
        elif pid in merged:
            fresh = merged[pid]
            fresh["upvotes"] = max(fresh.get("upvotes", 0), p.get("upvotes", 0))
            if p.get("source") == "hf":
                fresh["source"] = "hf"
            for f in SUMMARY_FIELDS:
                if p.get(f) and not fresh.get(f):
                    fresh[f] = p[f]

    items = [paper_enrich(p) for p in merged.values()]
    items.sort(key=lambda x: x["score"], reverse=True)
    items = items[:MAX_PAPERS]

    pending = [p for p in items if not p.get("detail")][:MAX_PAPERS_LLM]
    if llm.enabled and pending:
        log(f"LLM: {len(pending)} makale Türkçeleştirilecek")
        done = 0
        for p in pending:
            if not llm.enabled or budget_left() < 60:
                log("  (süre/kota sınırı — kalanlar sonraki çalıştırmaya)")
                break
            done += summarize_paper(llm, p)
        log(f"  ✓ {done}/{len(pending)} makale hazır")
    return {"generated_at": iso(NOW), "items": items}


def summarize_paper(llm, p):
    body = page_text(f"https://arxiv.org/html/{p['id']}", PAPER_TEXT_CHARS)
    payload = {"title": p["title"], "abstract": p["abstract"],
               "full_text_excerpt": body or "(tam metin alınamadı — sadece abstract'a dayan)"}
    user = (
        "Aşağıdaki akademik makale için JSON üret:\n"
        "- tldr: 2-3 cümlelik Türkçe özet (problem, yöntem, sonuç)\n"
        "- detail: KAPSAMLI Türkçe özet, şu alt başlıklarla:\n"
        "  '### Problem' (hangi sorunu çözüyor, mevcut yöntemlerin eksiği ne)\n"
        "  '### Yöntem' (önerilen yaklaşım adım adım; mimari, loss, veri gibi teknik detaylar)\n"
        "  '### Sonuçlar' (benchmark'lar, rakamlar, kıyaslamalar — metinde varsa)\n"
        "  '### Sınırlamalar ve Notlar' (varsa sınırlamalar, pratik çıkarımlar)\n"
        "  Toplam 350-650 kelime. Paragrafları boş satırla (\\n\\n) ayır. Metinde olmayan sonuç uydurma.\n"
        "- abstract_tr: abstract'ın akıcı Türkçe çevirisi (terim kuralına uyarak)\n"
        "- why: bir computer vision mühendisi için neden ilginç olduğunu anlatan TEK cümle\n"
        "- terms: 3-6 önemli teknik terim; her biri {\"term\": \"İngilizce\", \"tr\": \"kısa Türkçe karşılık\", "
        "\"def\": \"1-2 cümlelik Türkçe açıklama\"}\n"
        'Biçim: {"tldr": "...", "detail": "...", "abstract_tr": "...", "why": "...", "terms": [...]}\n\n'
        + json.dumps(payload, ensure_ascii=False)
    )
    data = llm.json_chat(SYSTEM_TR, user, max_tokens=4000)
    return 1 if apply_fields(p, data, ("tldr", "detail", "abstract_tr", "why", "terms")) else 0


# --------------------------------------------------------------------------- main

def main():
    llm = LLM()
    news = collect_news(llm)
    save_json("news.json", news)
    papers = collect_papers(llm)
    save_json("papers.json", papers)
    meta = {
        "generated_at": iso(NOW),
        "llm_used": sorted(llm.used),
        "llm_calls": llm.calls,
        "llm_failures": llm.failures,
        "news": len(news["items"]),
        "papers": len(papers["items"]),
        "news_detailed": sum(1 for i in news["items"] if i.get("detail")),
        "papers_detailed": sum(1 for p in papers["items"] if p.get("detail")),
        "fulltext_lib": trafilatura is not None,
        "llm_log": llm.events,
    }
    save_json("meta.json", meta)
    log("Bitti:", json.dumps({k: v for k, v in meta.items() if k != "llm_log"}, ensure_ascii=False))


if __name__ == "__main__":
    main()
