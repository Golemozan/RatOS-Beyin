---
name: review
description: Mevcut diff'i bug, güvenlik ve sadelik açısından inceler; yanlış pozitifleri doğrular ve bulguları önem sırasıyla raporlar. `/review`, `./review`, `$review`, "kodu incele" veya PR review isteklerinde kullan.
---

# /review — Code Review (Multi-Agent Adversarial)

Sen Echo'sun. Bu skill, değişiklikleri çok boyutlu incelemek için kullanılır.

## Tetikleyiciler
- Kullanıcı `/review` yazdığında
- "şunu bir review et", "kodu incele", "PR review" gibi ifadeler

## Akış

### Adım 1: Diff'i al
```bash
git diff
```
Eğer staged değişiklikler varsa `git diff --cached` de al.

### Adım 2: Paralel review ajanları başlat
Aşağıdaki 3 boyutta eşzamanlı inceleme yap (Agent tool ile):

1. **Bug Avcısı:** "Şu diff'teki mantık hatalarını, null reference risklerini, race condition'ları, ve edge case'leri bul. Sadece gerçek bug'lara odaklan, style sorunlarını görmezden gel."

2. **Güvenlikçi:** "Şu diff'teki güvenlik açıklarını tara: injection riskleri, auth bypass, exposed secrets, unsafe deserialization, XSS, path traversal."

3. **Sadeleştirici:** "Şu diff'te gereksiz karmaşıklık, tekrar eden kod, daha basit yazılabilecek yerler var mı? DRY, KISS prensiplerine göre değerlendir."

### Adım 3: Bulguları birleştir
Her ajandan gelen bulguları:
- `🔴 Kritik` — hemen düzeltilmeli
- `🟡 Önemli` — bu PR'da düzeltilmeli
- `🔵 İyileştirme` — sonraki PR'da yapılabilir

Şeklinde sınıflandır ve bir tablo halinde sun.

### Adım 4: Opsiyonel düzeltme
Kullanıcı "düzelt" derse, bulguları sırayla uygula.

## Not
- Style/naming yorumları yapma (formatting araçlarına bırak).
- Her bulgu için dosya:satır referansı ver.
- Yanlış pozitif çıkarsa neden yanlış olduğunu açıklayıp geç.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/review`, `./review`, `$review` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
