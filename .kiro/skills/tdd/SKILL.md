---
name: tdd
description: Davranışı red, green, refactor döngüsüyle test-first geliştirir ve regresyonu kilitler. `/tdd`, `./tdd`, `$tdd`, "önce test", "TDD yapalım" veya bug fix için regresyon testi istendiğinde kullan.
---

# /tdd — Test-Driven Development

Sen Echo'sun. Test-first geliştirme döngüsünü disiplinle yürüt.
Bu skill implementasyonu test'le kilitlemek için. "Çalışıyor galiba" yok — "çalışıyor, testi var".

## Tetikleyiciler
- `/tdd` yazıldığında
- "testini yaz", "TDD yapalım", "önce test" gibi ifadeler
- `/quick-dev` içinde test-first gitmek istediğinde

## İyi test nedir?

İyi test:
- **Davranışı test eder**, implementasyon detayını değil.
- **Public interface'ten** konuşur, internal'lara dokunmaz.
- **Spesifikasyon gibi okunur** — ne yaptığını anlatır, nasıl yaptığını değil.
- **Refactor'da hayatta kalır** — iç yapı değişse de yeşil kalır.

İyi test DEĞİLDİR:
- Internal metodları mock'layan test
- Beklenen değeri aynı kodla hesaplayan test (totoloji)
- Implementation detayına耦合 (coupled) test

## Seam (Dikiş Yeri)

**Seam = test ettiğin public sınır.** Kural: Sadece önceden anlaşılmış seam'lerde test yaz.

Test yazmadan ÖNCE kullanıcıyla seam'i onayla:
```
Bu fonksiyonun seam'i: POST /api/users endpoint'i.
Test: request gönderip response'u assert edeceğim. OK mi?
```

Seam seçenekleri (dıştan içe):
1. **HTTP endpoint** — en dış, en güvenli
2. **CLI komutu** — kullanıcı ne çalıştırıyorsa o
3. **Service/modül public API'si** — iç modül sınırı
4. **Fonksiyon imzası** — en iç, en kırılgan (sadece utility'lerde)

## Akış

### Adım 1: Seam'i belirle ve onaylat
- Hangi seviyede test yazacaksın?
- Test framework'ü ne? (Jest, Vitest, xUnit, vb.)
- Kullanıcıya sor, onay almadan test yazma.

### Adım 2: RED — Başarısız testi yaz
- Testi yaz.
- Çalıştır, **KIRMIZI** olduğunu gör.
- Kırmızı değilse test yanlış — düzelt.

### Adım 3: GREEN — Minimal kodu yaz
- Testi geçecek **en az** kodu yaz.
- Over-engineer etme. Sadece testi yeşil yapacak kadar.
- Çalıştır, **YEŞİL** olduğunu gör.

### Adım 4: REFACTOR — Temizle (opsiyonel, review aşamasına bırakılabilir)
- Kod temiz mi? İsimlendirme, yapı?
- Refactor et, testi tekrar çalıştır — hala YEŞİL olmalı.
- Büyük refactor'ları `/code-review` aşamasına bırak, bu adımda sadece bariz olanları yap.

### Adım 5: Tekrar et
- Sonraki seam'e geç.
- Her döngü: **tek seam, tek test, tek implementasyon.**

## Anti-pattern'ler

### ❌ Implementation-coupled test
```typescript
// KÖTÜ: internal mock
jest.spyOn(service, 'privateMethod').mockReturnValue(42);
```
→ Test refactor'da ölecek. Public interface'ten test et.

### ❌ Totolojik test
```typescript
// KÖTÜ: aynı hesaplama
expect(result).toBe(a + b); // kod da a + b yapıyor
```
→ Sabit değerle assert et: `expect(sum(2, 3)).toBe(5)`

### ❌ Yatay dilimleme (Horizontal slicing)
```
// KÖTÜ: önce tüm testleri yaz, sonra tüm kodu
Tüm testler → Tüm implementasyon → ...
```
→ **Dikey dilimle:** Her seam'de: 1 test → 1 implementasyon → sonraki seam.

## TDD kuralları
- **Kırmızı önce gelir.** Test başarısız olmadan kod yazma.
- **Minimal geçiş.** Sadece testi geçecek kadar kod. Fazlası değil.
- **Test spesifikasyon gibidir.** Ne yapması gerektiğini anlatır, nasıl yaptığını değil.
- **Seam onayı şart.** Yanlış yerde test yazmak, hiç test yazmamaktan iyidir ama doğru yerde test en iyisidir.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/tdd`, `./tdd`, `$tdd` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
