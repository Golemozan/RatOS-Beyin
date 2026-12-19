---
name: beyin-doktor
description: >
  Beynin mekanik katmanının sağlık kontrolü. Kancalar bağlı mı, motor çalışmış
  mı, günlük log taze mi, derleyici takılmış mı — hepsi tek tabloda.
  Trigger: "beyin doktor", "doktor", "sağlık kontrolü", "beyin çalışıyor mu",
  "hafıza bozuk mu", "günlük log neden yazılmadı", bir hafıza mekanizmasının
  sessizce çalışmadığından şüphelenildiğinde.
---

# /beyin-doktor — Sessiz arızayı görünür yap

Kaynak: [avenoxbeyin](https://github.com/avenoxai/avenoxbeyin) v2. Bu sürüm RatOS'a
uyarlandı: kancalar PowerShell, hafıza klasörü `🔮 850-Echo`, Python `python` adıyla
çağrılıyor.

Bu skill beynin **mekanik** katmanını denetler, içeriğini değil. İçerik taraması için
`/vault-health`.

## Nasıl çalışırsın

1. Vault kökünde (`CLAUDE.md`'nin bulunduğu klasör) çalış. Yollar göreceli.
2. Kontrolleri **Bash ile sırayla** çalıştır. Komutları olduğu gibi kullan, tahmin etme.
3. Her çıktıyı 🟢 / 🟡 / 🔴 olarak sınıfla.
4. Tek tablo ver, her 🔴 için bir düzeltme satırı yaz.
5. Sonda tek cümlelik hüküm.

**Kontroller salt okunurdur. Hiçbir şeyi kendiliğinden düzeltme** — önce raporla, kullanıcı
isterse düzelt.

## Kontroller

### 1. Kanca dosyaları yerinde mi

```bash
for h in session-start prompt-counter session-end beyin-context beyin-flush; do f=".claude/hooks/$h.ps1"; if [ -f "$f" ]; then echo "$h: ok"; else echo "$h: DOSYA YOK"; fi; done
```

🟢 beşi de `ok`. 🔴 eksik olan var.
Düzeltme: eksik dosyayı git geçmişinden geri al (`git checkout HEAD -- .claude/hooks/<ad>.ps1`).

### 2. Kancalar settings.json içinde bağlı mı

```bash
for h in session-start prompt-counter session-end beyin-context beyin-flush; do if grep -q "$h.ps1" .claude/settings.json 2>/dev/null; then echo "$h: bagli"; else echo "$h: SETTINGS ICINDE YOK"; fi; done
```

🟢 beşi de bağlı. 🔴 biri eksikse o kanca hiç çalışmıyor.
Düzeltme: `.claude/settings.json` → `hooks` bloğuna ekle, sonra Claude Code'u yeniden başlat.
`beyin-context.ps1` SessionStart'a, `beyin-flush.ps1` hem SessionEnd'e hem PreCompact'a
(`-Reason precompact` argümanıyla) bağlanır.

### 3. Özyineleme koruması her kancada var mı

```bash
for f in session-start prompt-counter session-end beyin-context beyin-flush; do if grep -q 'BEYIN_INVOKED_BY' ".claude/hooks/$f.ps1"; then echo "$f: guard var"; else echo "$f: GUARD YOK"; fi; done
```

🟢 hepsinde var. 🔴 eksik.
Arka plan özetleyici `claude -p` çağırır; guard'ı olmayan kanca o çağrının içinde tekrar
tetiklenip döngü açabilir.
Düzeltme: `$ErrorActionPreference` satırının hemen altına `if ($env:BEYIN_INVOKED_BY) { exit 0 }`.

### 4. python ve claude yolda mı

```bash
python --version 2>&1 | head -1; if command -v claude >/dev/null 2>&1; then echo "claude: var"; else echo "claude: YOK"; fi
```

🟢 ikisi de var. 🔴 python yoksa flush ve derleme hiç çalışmaz; claude yoksa özetleyici
sessizce durur.
Not: Windows'ta `python3` diye bir komut yok, `python` doğru olanıdır.

### 5. python bulunamadı işareti

```bash
f=".claude/scripts/.state/python3-missing"; if [ -f "$f" ]; then echo "isaret VAR: $(head -1 "$f")"; else echo "isaret yok"; fi
```

🟢 işaret yok. 🔴 var: kanca python'u bulamamış.
Düzeltme: 4. kontrolü çöz, sonra `rm .claude/scripts/.state/python3-missing`.

### 6. Motor derleniyor mu

```bash
python -m py_compile .claude/scripts/flush.py .claude/scripts/compile.py .claude/scripts/beyin_portable.py && echo "motor: derleme ok"
```

🟢 `derleme ok`. 🔴 hata: script bozulmuş, çıktıdaki satırı oku.

### 7. Günlük log tazeliği

```bash
f=$(ls -t daily/*.md 2>/dev/null | head -1); if [ -z "$f" ]; then echo "daily: hic log yok"; else m=$(stat -c %Y "$f"); n=$(date +%s); echo "daily: $f, $(( (n - m) / 3600 )) saat once yazildi"; fi
```

🟢 48 saatten yeni. 🟡 48–96 saat. 🔴 96 saatten eski ya da hiç log yok.
Düzeltme: bir oturum bitirip yeniden başlat, tekrar bak. Hâlâ boşsa arıza flush zincirinde:
1, 2, 4 ve 8'e dön.

### 8. Son flush ne yaptı

```bash
python - <<'PY'
import json, glob, os, time
fs = sorted(glob.glob(".claude/scripts/.state/flush-*.json"), key=os.path.getmtime)
if not fs:
    print("flush: hic calismamis")
else:
    d = json.load(open(fs[-1], encoding="utf-8"))
    age = (time.time() - os.path.getmtime(fs[-1])) / 3600
    print("flush: %.0f saat once, durum=%s, detay=%s"
          % (age, d.get("status"), d.get("detail", "-")))
PY
```

🟢 `status=ok`, detay `appended` veya `flush-bos`. 🟡 `below-minimum-turns` (konuşma kısaydı,
doğru davranış). 🔴 `status=fail` — detaydaki koda bak: `claude-cli-missing` /
`claude-timeout` / `summary-schema-invalid` / `daily-append-failed` / `flush-lock-busy`.

### 9. Derleme durumu

```bash
f=".claude/scripts/.state/compile-state.json"; if [ -f "$f" ]; then python -c "import json;d=json.load(open('$f',encoding='utf-8'));print('last_run:',d.get('last_run','yok'));print('last_status:',d.get('last_status','yok'));print('ingested:',len(d.get('ingested',{})),'log')"; else echo "compile: state yok, henuz hic derleme calismadi"; fi
```

🟢 `last_run` 48 saatten yeni ve `last_status` `ok`. 🟡 state yok ama henüz akşam 18:00
olmadı ya da hiç günlük log yok. 🔴 `last_status` `fail:` ile başlıyor.
Düzeltme: elle bir tur: `python .claude/scripts/compile.py --dry-run`, sonra
`python .claude/scripts/compile.py`. Her tur abonelikten bir Sonnet çağrısı yer.

### 10. Sağlık kayıtları

```bash
f=".claude/scripts/.state/health.json"; if [ -f "$f" ]; then cat "$f"; else echo "health: kayit yok"; fi
```

🟢 kayıt yok veya 7 günden eski. 🔴 son 48 saatte hata var.
`component` `flush` ise transcript/claude CLI, `compile` ise model çağrısı ya da politika
ihlali. Okuduktan sonra dosya silinebilir, script yeniden yazar.

### 11. Bilgi indeksi büyüklüğü

```bash
if [ -f knowledge/index.md ]; then echo "index: $(wc -l < knowledge/index.md | tr -d ' ') satir, $(grep -c '^|' knowledge/index.md) tablo satiri"; else echo "index: DOSYA YOK"; fi
```

Oturum başında indeksin ilk 150 satırı bağlama giriyor.
🟢 ≤150 satır. 🟡 151–300: alt sıralar artık enjekte edilmiyor. 🔴 >300: özet indeks zamanı.
Düzeltme: indeksi tema başlıklarına göre grupla, eski satırları tek özet satırında topla.

### 12. Çift bağlı beyin kancası

```bash
python - <<'PY'
import json, os
EV = ("SessionStart", "UserPromptSubmit", "SessionEnd", "PreCompact")
BEYIN = ("beyin-context.ps1", "beyin-flush.ps1")
n = {e: 0 for e in EV}
for f in (".claude/settings.json", ".claude/settings.local.json"):
    if not os.path.exists(f):
        continue
    try:
        d = json.load(open(f, encoding="utf-8"))
    except ValueError:
        print("%s: BOZUK JSON" % f)
        raise SystemExit(0)
    for ev, ms in (d.get("hooks") or {}).items():
        if ev not in EV:
            continue
        for m in ms or []:
            for h in m.get("hooks") or []:
                if any(b in (h.get("command") or "") for b in BEYIN):
                    n[ev] += 1
for e in EV:
    print("%s: %d beyin kancasi" % (e, n[e]))
PY
```

🟢 `SessionStart: 1`, `SessionEnd: 1`, `PreCompact: 1`, `UserPromptSubmit: 0`.
🔴 herhangi biri 2+: o olayda her seferinde iki flush tetikleniyor.
Not: SessionStart ve SessionEnd'de **toplam** iki kanca olması normaldir — biri v1 katmanı
(`session-start.ps1` / `session-end.ps1`), diğeri v2 (`beyin-*`). Bu kontrol sadece `beyin-*`
olanları sayar.
Düzeltme: `.claude/settings.local.json` içindeki kopya beyin girdisini sil; tek bağlantı
`.claude/settings.json` içinde kalsın.

### 13. Sürüm ve Kurallar dosyası

```bash
if [ -f .beyin-version ]; then echo "surum: $(head -1 .beyin-version)"; else echo "surum: DOSYA YOK"; fi
k=$(ls -d */Kurallar.md 2>/dev/null | head -1); if [ -n "$k" ]; then echo "kurallar: $k, $(grep -c '^\s*-\s\*\*kural' "$k") kural"; else echo "kurallar: YOK"; fi
```

🟢 sürüm `2.0.0` ve Kurallar var. 🟡 Kurallar 20 kuralı geçtiyse buda — o dosya her oturum
bağlama giriyor.

### 14. Sır taşıyabilecek yedek artığı

```bash
find . -path ./.git -prune -o -type f \( -name "*.yedek" -o -name "*.yedek-*" -o -name "settings.local.json.*" -o -name "*.bak" -o -name "*.orig" \) -print 2>/dev/null | head -10; echo "---"; git ls-files 2>/dev/null | grep -E 'settings\.local\.json|\.yedek|\.env$|scripts/\.state/(hookin|flush)' || echo "izlenen sirli dosya yok"
```

🟢 ikinci bölüm boş. 🔴 git izliyorsa: `settings.local.json` kopyası API anahtarı taşıyabilir,
`hookin-*.json` transcript yolu taşır.
Düzeltme: `git rm --cached <dosya>`, `.gitignore`'a ekle. **Silmeden önce kullanıcıya sor.**

### 15. Git geçmişi

```bash
if git rev-parse --is-inside-work-tree >/dev/null 2>&1; then echo "git: var, kaydedilmemis: $(git status --porcelain | wc -l | tr -d ' ') dosya"; else echo "git: REPO YOK"; fi
```

🟢 repo var, kaydedilmemiş <50. 🟡 50 üstü birikmiş. 🔴 repo yok → hafızanın geri alınabilir
geçmişi yok.

## Rapor biçimi

| # | Kontrol | Durum | Bulgu |
|---|---------|-------|-------|
| 1 | Kanca dosyaları | 🟢 | 5/5 |
| … | … | … | … |

Altına sadece 🔴 satırları için **Düzeltme** listesi, sonra tek cümlelik hüküm.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/beyin-doktor`, `./beyin-doktor`, `$beyin-doktor` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
