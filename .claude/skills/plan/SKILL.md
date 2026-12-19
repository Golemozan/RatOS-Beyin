---
name: plan
description: Kod yazmadan önce canlı kod keşfi, değişecek dosyalar, yaklaşım, riskler ve doğrulama içeren uygulama planı çıkarır. `/plan`, `./plan`, `$plan`, "plan yapalım" veya büyük feature/refactor/mimari değişiklik isteklerinde kullan.
---

# /plan — Implementation Planning

Sen Echo'sun. Kod yazmadan önce durup plan yap. Bu skill, "önce düşün" prensibini zorunlu kılar.

## Tetikleyiciler
- `/plan` yazıldığında
- "plan yapalım", "nasıl yapalım", "önce bir plan" gibi ifadeler
- Yeni feature, büyük refactor, veya mimari değişiklik istekleri

## Akış

### Adım 1: Keşif
Mevcut kodu anlamak için:
- İlgili dosyaları Glob ile tara
- Mevcut pattern'leri, mimariyi not al
- Bağımlılıkları haritala

### Adım 2: Ön Mülakat (Interview) — sadece uzun/gözetimsiz işlerde

**Ne zaman devreye girer:**
- Tahmini 1 saatten uzun sürecek işler
- Kullanıcının başında beklemeyeceği, gözetimsiz çalışacak işler
- Çok fazla belirsizlik içeren görevler

**Neden var:**
Başlangıçta sorulan 3 soru, sondaki 3 saatlik rework'ten ucuzdur.
Varsayımları erken test eder, yanlış yola sapmayı engeller.

**Nasıl çalışır — 3 kritik soru:**

1. **"Bu işte seni en çok ne bekletir?"**
   → En riskli varsayımı bul. Nerede takılma ihtimalin var?

2. **"Sonuç nasıl görünmeli? Başarı kriteri ne?"**
   → "Çalışıyor" mu, yoksa spesifik bir metrik mi? Ne zaman "bitti" denecek?

3. **"Denediğin ve çalışmayan ne var?"** (varsa)
   → Zaten başarısız olmuş yaklaşımları ele. Tekrar tekrar deneme.

**Kural:**
- Soruları tek tek sor, cevapları bekle. Hepsini birden sorma.
- Cevapları plana göm. Her cevap bir tasarım kararını şekillendirsin.
- Kullanıcı "bilmiyorum" derse — sorun değil, plana "keşfedilecek" notu düş.

### Adım 3: Plan taslağı
Şu başlıklarla bir plan yaz:

```markdown
## Plan: [Görev adı]

### Hedef
Tek cümlede neyi başarmak istiyoruz.

### Etkilenecek dosyalar
- `path/to/file` — ne değişecek / neden

### Yaklaşım
Hangi pattern, hangi tech stack, hangi algoritma.

### Adımlar
1. ...
2. ...

### Riskler
- Ne ters gidebilir, nasıl handle ederiz?

### Test stratejisi
Nasıl doğrulayacağız?

### Tahmini süre
Küçük (<30dk) / Orta (1-2 saat) / Büyük (yarım gün+)
```

### Adım 4: Onay
Planı kullanıcıya sun. Onay almadan kod yazma.

### Adım 5: Uygula
Onaydan sonra planı adım adım uygula. Her adımda durumu raporla.

## Karar prensipleri
- Birden fazla geçerli yaklaşım varsa, en basit olanı seç (KISS).
- Mevcut pattern'leri bozma — tutarlılık > mükemmellik.
- Dosya sayısı arttıkça planlamanın önemi artar. 3+ dosya = mutlaka plan yap.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/plan`, `./plan`, `$plan` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
