---
name: gotcha
description: Beklenmedik ve pahalı bir hatadan öğrenilen semptom, neden ve çözümü doğru kalıcı dosyanın GOTCHAS bölümüne işler. `/gotcha`, `./gotcha`, `$gotcha`, "bir daha unutmayalım", "gotcha ekle" veya şaşırtıcı bir hata çözüldüğünde kullan.
---

# /gotcha — Acıyı kalıcı hale getir

Kaynak: [avenoxskills](https://github.com/avenoxai/avenoxskills) — reponun en
değerli kısmı skill'lerin kendisi değil, her birinin içindeki **GOTCHAS**
bölümü. Doküman "nasıl kullanılır"ı anlatır; gotcha "nerede patlar"ı anlatır.
İkincisi ancak patladıktan sonra öğrenilir ve yazılmazsa kaybolur.

## Ne gotcha'dır, ne değildir

**Gotcha:** doğru göründüğü halde yanlış olan şey. Dokümanın söylemediği,
sadece kanayarak öğrenilen davranış.

| ✅ Gotcha | ❌ Gotcha değil |
|---|---|
| "auto-editor v29 son `--cut-out` aralığını positional input olarak sızdırıyor" | "auto-editor sessizlik kesiyor" (doküman zaten söylüyor) |
| "Codex'in açgözlü `-i` parse'ı prompt'u yiyor — önüne `--` koy" | "Codex CLI komut satırından çalışır" |
| "Paralel image job'ları cache paylaşıyor, aynı görseli dönebiliyor — md5'le, dupe'ları tek tek yeniden at" | "Görsel üretmek zaman alır" |
| "EF Core SQLite'ta decimal'de `Sum()` client-side'a düşüyor, sessizce yavaşlıyor" | "EF Core bir ORM'dir" |

Test: **"Bunu bilmeseydim yine mi aynı hatayı yapardım?"** Cevap hayırsa gotcha
değil, sadece dokümantasyon.

## Ne zaman tetiklenir

- Beklenmedik bir hata **çözüldüğü anda** — çözümü yazmadan önce değil, sonra
- Bir şey "çalışması gerekirdi ama çalışmadı" dediğinde
- Kullanıcı "bu beni yaktı" / "kaç saatimi yedi" dediğinde
- `/debug` seansı bittiğinde — kök neden şaşırtıcıysa otomatik öner

## Format

Her gotcha **tek paragraf**, üç parça:

```markdown
- **<Ne yapıldı / ne göründü>** → <ne oldu, neden>. Çözüm: <somut düzeltme>.
```

Örnek:
```markdown
- **Railway'de `ASPNETCORE_URLS` set edilmeden deploy** → container ayağa
  kalkıyor ama healthcheck 502 veriyor; Kestrel `localhost:5000`'e bind ediyor,
  Railway `0.0.0.0:$PORT` bekliyor. Çözüm: `ASPNETCORE_URLS=http://0.0.0.0:$PORT`
  env var'ı ekle.
```

Semptomu yaz, sadece çözümü değil. Gelecekteki sen semptomu arayacak.

## Nereye yazılır

Sırayla kontrol et, ilk uyanı seç:

1. **Bir skill'in davranışıysa** → o skill dosyasının sonundaki `## GOTCHAS`
   bölümü. Yoksa oluştur.
2. **Bir projenin altyapısıysa** → `🏰 300-Projects/OpenLogs.md` içinde o projenin
   `## <Proje>` bölümü altındaki `### GOTCHAS`. Yoksa oluştur. (Proje kapanmışsa
   gotcha `Bitmis-Isler.md`'ye değil, ilgili teknoloji notuna gider — kapanmış
   projenin bloğu sabit 6 alandır, büyütülmez.)
3. **Bir teknolojinin genel davranışıysa** → `🧠 500-Knowledge/<X>-Notes.md`
   içinde `## GOTCHAS`.
4. **Bir aracın kurulum/ortam sorunuysa** → `🛠️ 600-Arsenal/Toolchain.md`.

Tek bir yere yaz. İkisi de uyuyorsa asıl yere yaz, diğerine `[[wikilink]]` koy.

## Kurallar

- **Vault'a yaz, memory'ye değil.** `notes-go-to-the-vault` — kullanıcının görmediği
  yere yazmak not almak sayılmaz.
- **Sonradan yazma, o anda yaz.** Bir sonraki seansta ayrıntı kaybolur ve
  gotcha'nın değeri ayrıntısındadır.
- **Genelleme yapma.** "Deploy zor" gotcha değil. Tam komut, tam hata mesajı,
  tam sürüm numarası.
- **Sürüm yaz.** "auto-editor v29" — davranış sürüme bağlıysa sürümsüz gotcha
  gelecekte yanlış yönlendirir.
- **Ölen gotcha silinir.** Upstream düzelttiyse sil, "artık geçerli değil" diye
  bırakma — gürültü yapar.

## GOTCHAS bölümü yoksa

Yeni bir skill veya proje notu yazarken **boş GOTCHAS bölümü açma.** Bölüm ilk
gerçek acıyla doğar. Boş başlık, doldurulması gereken bir form gibi görünür ve
uydurma gotcha üretir.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/gotcha`, `./gotcha`, `$gotcha` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
