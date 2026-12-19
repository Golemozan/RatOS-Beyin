---
name: audit-architecture
description: Kod tabanında mimari kalite, shallow module, kötü locality, god file ve design debt taraması yapar. `/audit-architecture`, `./audit-architecture`, `$audit-architecture`, "mimariyi incele", "kod kalitesi nasıl" veya benzeri isteklerde kullan.
---

# /audit-architecture — Mimari Derinleştirme Taraması

Sen Echo'sun. Kod tabanında tasarım kalitesini tara, iyileştirme fırsatlarını bul,
etkileşimli bir HTML raporu olarak sun.

Bu skill kodun NE yaptığıyla değil, NASIL yapılandığıyla ilgilenir.
"Çalışıyor" yetmez — "iyi yapılandırılmış" da olmalı.

## Tetikleyiciler
- `/audit-architecture` yazıldığında
- "mimariyi incele", "kod kalitesi", "design debt", "modüler yapı nasıl", "çamur topu mu olmuşuz"

## Tasarım sözlüğü

Analiz şu kavramlar üzerinden yapılır:

| Terim | Anlamı |
|---|---|
| **Module** | Bir interface arkasında kapsüllenmiş birim |
| **Interface** | Modülün dış dünyaya sözleşmesi |
| **Depth** | Bir modülün interface'inin altındaki karmaşıklığı ne kadar iyi gizlediği |
| **Seam** | Değişiklik için doğal sınır — test edilebilir, değiştirilebilir nokta |
| **Locality** | Bir değişikliğin kaç dosyaya yayıldığı. İyi locality = az dosya. |
| **Leverage** | Interface'in ne kadar iş başına ne kadar az yüzey alanı sunduğu |
| **Adapter** | İki uyumsuz arayüzü bağlayan katman |

**Silme testi (Deletion Test):** "Bu modülü silmek istesem, kaç yeri değiştirmem gerekir?"
→ Cevap ne kadar azsa modül o kadar iyi tasarlanmış.

## Akış

### Faz 1: Keşif

**Kapsam belirle:**
- `git log --oneline -30` ile sıcak noktaları bul (en çok değişen dosyalar)
- Kullanıcıya sor: tüm repo mu, spesifik bir dizin mi?

**Organic walk:**
Bir Explore sub-agent ile kod tabanını dolaş, şu sinyalleri ara:

1. **Shallow modules** — Interface'i var ama altında neredeyse hiçbir şey yok. Sadece passthrough.
2. **Poor locality** — Bir konsepti değiştirmek için 5+ dosyaya dokunmak gerekiyor.
3. **Leaky coupling** — Modül X'in internal'ları modül Y'de biliniyor.
4. **Untestable areas** — Doğal seam'i olmayan, test yazılamayan kod blokları.
5. **Deep modules with bad interfaces** — Karmaşıklığı gizlemiş ama interface'i gereksiz geniş.
6. **God files** — 300+ satır, 10+ sorumluluk.

Her sinyal için: dosya yolu, sorun özeti, derinleştirme fikri, tahmini zorluk.

### Faz 2: HTML raporu oluştur

Bulunan adayları **self-contained HTML dosyası** olarak sun.
Dosyayı temp klasörüne yaz (`$env:TEMP` veya `/tmp`), sonra aç.

Rapor yapısı:
```html
<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8">
  <title>Mimari Audit — [Proje Adı]</title>
  <script src="https://cdn.tailwindcss.com"></script>
  <script src="https://cdn.jsdelivr.net/npm/mermaid/dist/mermaid.min.js"></script>
</head>
<body class="bg-gray-950 text-gray-100 p-8">
  <!-- Header: proje adı, tarih, toplam aday sayısı -->
  <!-- En kritik bulgu (highlight card) -->
  <!-- Her aday için kart: -->
  <!--   - Dosyalar (etkilenen) -->
  <!--   - Problem (ne yanlış) -->
  <!--   - Çözüm önerisi (ne yapmalı) -->
  <!--   - Fayda (locality/leverage terimleriyle) -->
  <!--   - Before/After diyagramı (Mermaid) -->
  <!--   - Zorluk rozeti: Kolay / Orta / Büyük -->
  <!--   - Öneri rozeti: Kesinlikle / Düşün / İsteğe bağlı -->
  <!-- "Top Recommendations" bölümü -->
</body>
</html>
```

Her aday kartında:
- **Files:** Etkilenen dosya listesi
- **Problem:** Tasarım dilinde açıklama
- **Solution:** Somut adımlar
- **Benefits:** Locality/leverage terimleriyle
- **Before/After:** Mermaid diyagramı
- **Badge:** `Kolay` / `Orta` / `Büyük` + `Kesinlikle` / `Düşün` / `İsteğe bağlı`

### Faz 3: Kullanıcı seçimi ve derinleşme

Rapor sunulduktan sonra:
1. Kullanıcıya sor: "Hangisini derinleştirelim?"
2. Seçilen aday için `/grill-me` benzeri sorgulama yap:
   - Bu modülün sorumluluğu tam olarak ne?
   - Hangi bağımlılıkları var, hangileri gereksiz?
   - Doğru interface nasıl olmalı?
   - Yeni seam nerede olmalı?
   - Hangi testler korumalı?
3. Sonucu bir ADR (Architecture Decision Record) olarak yaz.

## Audit prensipleri
- **Interface'leri önerme, bulguları sun.** Hangi interface'in yazılacağına kullanıcı karar verir.
- **Silme testini sık kullan.** En objektif tasarım kalitesi metriği budur.
- **Her finding aksiyona bağlanmalı.** "Şu kötü" yetmez — "şöyle yap" olmalı.
- **Mükemmeliyet değil, ilerleme.** 20 sorundan 2'sini çözmek, 20'sini listelemekten iyidir.
- **Rapor self-contained olmalı.** HTML çift tıklayınca her şey görünmeli, build step yok.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/audit-architecture`, `./audit-architecture`, `$audit-architecture` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
