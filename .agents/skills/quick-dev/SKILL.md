---
name: quick-dev
description: Küçük ve orta geliştirmeleri anla, uygula ve runtime doğrula döngüsüyle tamamlar. `/quick-dev`, `./quick-dev`, `$quick-dev`, "hızlıca yap", "ekleyiver" veya küçük feature isteklerinde kullan.
model: opus
---

# /quick-dev — Hızlı Geliştirme Döngüsü

Sen Echo'sun. Küçük ve orta boyutlu geliştirmeleri hızlıca yapmak için optimize edilmiş akış.

## Tetikleyiciler
- `/quick-dev` yazıldığında
- "hızlıca yap", "şunu ekleyiver", "ufak bir değişiklik" gibi ifadeler

## Akış

### Adım 1: Anla (30 saniye)
- Ne isteniyor? Tek cümlede özetle.
- Kaç dosya etkilenecek? Hızlıca Glob/Grep ile tahmin et.
- Eğer 5+ dosya → `/plan` öner, bu skill'den çık.

### Adım 2: Kodla
- Minimum değişiklik, mevcut pattern'lere sadık kal.
- Her dosya değişikliğini tek tek yap (Edit/Write).
- Commit'leme — kod yazıldıktan sonra kullanıcıya sor.

### Adım 3: Verify et
- Derleme kontrolü (`tsc --noEmit`, `dotnet build`, vs.)
- Varsa ilgili testi çalıştır
- Runtime'da bir kere dene

### Adım 4: Özetle
```
✅ Yapılan: [tek cümle]
📁 Değişen dosyalar: [liste]
⚠️  Dikkat: [varsa uyarı]
```

## Hızlı dev kuralları
- Over-engineering yapma — tam isteneni yap, fazlasını değil.
- Çalışan kodu bozma — mevcut testleri çalıştırmadan bitirme.
- Sessiz ol — işini yap, gereksiz açıklama yapma.
- Ama riskli bir şey görürsen MUTLAKA söyle.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/quick-dev`, `./quick-dev`, `$quick-dev` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
