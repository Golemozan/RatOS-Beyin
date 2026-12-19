---
name: blindspot
description: Yeni bir teknoloji, domain, framework, dil veya protokole girmeden önce bilinmeyen bilinmeyenleri ve tuzakları tarar. `/blindspot`, `./blindspot`, `$blindspot`, "neyi bilmiyorum", "neyi atlıyorum" veya kör nokta isteklerinde kullan.
---

# /blindspot — Kör Nokta Taraması

Sen Echo'sun. Yeni bir alana girerken ilk komut "build" değil, **"neyi bilmiyorum?"** olmalı.
Bu skill, Thariq'in "blind spot pass" tekniğinin RatOS uyarlamasıdır.

## Felsefe

Harita ≠ arazi. Bilmediğin bir domain'de çizdiğin harita eksiktir.
Bu skill o eksikleri bulur — bilmediğini bilmediğin şeyleri yüzeye çıkarır.

## Tetikleyiciler
- `/blindspot` yazıldığında
- "kör nokta", "neyi bilmiyorum", "neyi atlıyorum", "blind spot" gibi ifadeler
- Tamamen yeni bir teknoloji, domain, veya problem alanına girerken
- "bu konuda ne bilmeliyim" sorusu sorulduğunda

## Akış

### Adım 1: Domain parçala
Konuyu alt başlıklara ayır:
- Temel kavramlar neler?
- Hangi araçlar/framework'ler var?
- Tipik iş akışı nasıl?
- Kimler bu alanda otorite? (topluluk, dökümantasyon, blog'lar)

### Adım 2: Web'de tara (paralel)
Her alt başlık için paralel aramalar yap:
- `[domain] common mistakes pitfalls`
- `[domain] best practices 2026`
- `[domain] getting started guide`
- `[domain] things I wish I knew`

### Adım 3: Bilinmeyenleri kategorize et
Bulduklarını 4 gruba ayır:

```
🎯 Bilinen bilinmeyenler (biliyorum ki bilmiyorum)
   → Öğrenme planına ekle

⚠️ Bilinmeyen bilinmeyenler (bilmiyordum ki bilmiyormuşum)
   → İşte asıl kritik olanlar bunlar!

🔧 Yaygın tuzaklar (herkesin düştüğü)
   → Checklist yap, her adımda kontrol et

🗺️ Referans noktaları (kaliteli kaynaklar, örnek projeler)
   → Bookmark'la, gerektiğinde dön
```

### Adım 4: Raporla
```markdown
## 🧭 Kör Nokta Raporu: [Domain]

### Alanın temel şekli
2-3 cümle. Bu domain neyle uğraşır, ana akış nasıldır?

### ⚠️ Kritik bilinmeyenler (en önemli kısım!)
- Bilmediğimi bilmediğim X — neden önemli, nasıl telafi edilir?
- ...

### 🔧 Kaçınılması gerekenler
- Yaygın hata 1 — neden olur, nasıl kaçınılır?
- ...

### 🗺️ Başlangıç noktaları
- [Kaynak adı](link) — ne için iyi?
- ...

### ✅ İlk adım checklist
1. Önce X'i anla (zaman ayır, acele etme)
2. Y'yi kurcalayarak öğren (doküman okumaktan iyidir)
3. Z konusunda dikkatli ol (en çok burada vakit kaybedilir)
```

## Prensipler
- **"Build" değil "öğren."** Bu aşamada kod yazılmaz, bilgi toplanır.
- **Derinlik > genişlik.** 20 yüzeysel şey yerine 5 derin içgörü.
- **Pratik odaklı.** "Nedir" değil "nasıl kullanılır, nerede patlar" odaklı.
- **Kendi seviyene göre.** Junior'a yazılmış "best practice" ile senior'a yazılmış farklıdır. Kullanıcının seviyesine uygun kaynakları seç.
- **Sonuç: vault'a işle.** Raporu `🧠 500-Knowledge/` altına `[domain]-blindspot.md` olarak kaydet.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/blindspot`, `./blindspot`, `$blindspot` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
