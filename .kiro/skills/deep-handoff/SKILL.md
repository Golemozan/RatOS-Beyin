---
name: deep-handoff
description: ChatGPT, blog, başka ajan veya harici rapordan gelen önerileri canlı kodda doğrulamadan uygulamama kapısını uygular. `/deep-handoff`, `./deep-handoff`, `$deep-handoff`, "bunu uygula", "ChatGPT şöyle dedi" veya dış analiz geldiğinde kullan.
---

# /deep-handoff — Dış model handoff + doğrulama kapısı

Kaynak: [avenoxskills/gptpro-handoff](https://github.com/avenoxai/avenoxskills)

> **Ön koşul (Bölüm A için):** ChatGPT Plus/Pro veya eşdeğer derin model erişimi.
> **Kullanıcıda şu an yok** (2026-07-26). Bölüm A abonelik geldiği gün aktif olur.
> **Bölüm B ön koşulsuz** — dışarıdan gelen her rapor için bugün geçerli.

---

## Bölüm A — Handoff (uyuyor: abonelik bekliyor)

Ajan-olmayan derin model senin araçlarına sahip değil: shell yok, canlı dosya
sistemi yok, test çalıştıramaz. Sadece verdiğin statik snapshot üzerinde
düşünür. **"Test çalıştırabilme"yi verip "problemi alt edebilme"yi satın
alıyorsun.**

Bu tek gerçek tüm disiplini belirler: **o önerir, sen doğrularsın, sonra
uygularsın.**

### Döngü

```
1. KAPSAM   — kullanıcıyla TEK iyi çerçevelenmiş problem sabitle ("her şeyi incele" değil).
2. YAZ      — prompt'u birlikte yaz → gptpro/issue-NN-<slug>.md
3. TAZELE   — kod son export'tan sonra değiştiyse snapshot'ı yenile.
4. TESLİM   — kullanıcı prompt'u web UI'a birebir yapıştırır.
5. AL       — rapor geri gelir → gptpro/issue-NN-<slug>.report.md
6. DOĞRULA  — her bulguyu CANLI kodda kontrol et.  ← KAPI (Bölüm B)
7. UYGULA   — ayakta kalanı uygula, düşeni gerekçesiyle kaydet.
```

1–3 bir seans, 5–7 genellikle sonraki seans.

### Prompt yazarken

- **Kaynak kodda demirle.** Gerçek mimari + dosya yolu ver. Hipotezini tohumla
  ama her birini "gerçek koda karşı doğrula, çürüt veya genişlet" diye etiketle
  — yoksa senin hipotezini papağan gibi tekrarlar.
- **Tasmayı niyete göre ayarla.** Bu model *aşırı lafzi*:
  - **Denetim / doğrulama → kısa tasma.** Sabit çıktı formatı, VERIFIED vs
    HYPOTHESIS etiketi, YAPMA listesi. Katı yapı doğrulamayı hızlandırır.
  - **Araştırma / teori → uzun tasma.** "Hipotezlerimiz taban, çit değil;
    ötesine geç ve nerede yanıldığımızı söyle" de. Araştırma prompt'unu
    denetim gibi kısıtlarsan modelin en iyi olduğu şeyi çöpe atarsın.
  - **Karışık (çoğu gerçek prompt) → yarıları etiketle.**
  > Fikirde serbest, kısıtta sabit.
- **Değişmezleri sert kısıt olarak yaz — her zaman.** Model yardımsever
  olmaya çalışır; "bu tutarlılık sınırı kırılamaz" demezsen taşımayı önerir.
- **Öncelikli, artımlı yol haritası iste** — etki × efor sıralı, bir de YAPMA
  sütunu. O yol haritası doğrudan adım 7'nin girdisi.
- **Prompt'a ASLA reasoning seviyesi yazma** ("xhigh kullan" vb.). O bir UI
  kontrolü, kullanıcı gönderirken seçer. Prompt'ta ölü ağırlık.
- **Tek prompt = tek derin problem.** Bir koşu ~50-60 dakika sürer, ucuza
  iterasyon yok. Ama tutarlı bir problemi de ince ince bölme — modelin bütün
  şekli görmesi asıl değer.

### Nerede durur

Repo kökünde **gitignore'lu `gptpro/`** klasörü. Bunlar yerel handoff
artefaktı, asla commit edilmez:
- `gptpro/issue-NN-<slug>.md` — yazdığın prompt
- `gptpro/issue-NN-<slug>.report.md` — dönen rapor

Sıralı numara ver; bir seans birden çok handoff taşıyabilir.

---

## Bölüm B — Doğrulama kapısı (bugün aktif)

**Bu bölüm dışarıdan gelen HER şey için geçerli:** ChatGPT çıktısı, bir blog
yazısı, Stack Overflow cevabı, başka bir AI'ın raporu, kullanıcının bir arkadaşının
önerisi. Değerin yakalandığı ya da kaybedildiği yer burası.

Her bulgu için, uygulanabilir saymadan önce:

1. **Yeniden demirle.** Verdiği `dosya:satır`'ı **canlı ağaçta** aç. Snapshot
   gecikir — satır kaymış, kod zaten düzelmiş ya da sembol silinmiş olabilir.
   Bulgu hâlâ gerçeği anlatıyor mu?
2. **İddiayı üret.** O bir şey çalıştıramadı. Bug diyorsa kod yolunu izle veya
   düşen testi yaz. Maliyet diyorsa mekanizmayı ölç. "VERIFIED" etiketi
   "snapshot'ta buldum" demek, "runtime'da kanıtladım" demek değil.
3. **Değişmezlere karşı kontrol et.** Bir güvenlik kapısını gevşeten, tutarlılık
   sınırını aşan veya zaten verilmiş bir kararı bozan şeyi — model ne kadar
   emin olursa olsun — reddet. **Asıl tehlikeli mod: emin-ve-yanlış.**
4. **Triyaj et:** `şimdi uygula` / `kullanıcının kararı gerekiyor` / `çöpe` —
   sonuncusuna tek satır gerekçe yaz ki altı ay sonra tekrar tartışılmasın.

Rapor çok bulgu içeriyorsa **paralel doğrulama ajanları** başlat (bulgu veya
küme başına bir tane) — ama **sonucu sen verirsin**, canlı koda dayanarak,
alt ajanın dediğine değil. → [[orchestrate]]

### Anti-pattern'ler

- **Damga basma.** "Model öyle dedi" merge gerekçesi değil. Yüksek isabet oranı
  *doğrulayarak kazanılır*, doğrulamayı atlama lisansı değil.
- **Muğlak brief verme.** "Kod tabanını incele" 60 dakikalık koşuyu çöpe atar.
- **Bayat snapshot.** Bir aylık koda karşı yazılmış kendinden emin rapor,
  rapor olmamasından kötüdür. Ya tazele ya snapshot yaşını prompt'ta belirt.

## GOTCHAS

- **Rapordaki `dosya:satır` neredeyse her zaman kaymıştır.** Satır numarasına
  değil, sembol adına göre ara. Satıra güvenip yanlış yeri düzeltmek bu akışın
  en sık hatası.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/deep-handoff`, `./deep-handoff`, `$deep-handoff` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
