---
name: verify-implementation
description: Kod değişikliğini typecheck ile sınırlamadan gerçek runtime davranışı ve uçtan uca akış üzerinden doğrular. `/verify-implementation`, `./verify-implementation`, `/verify`, `$verify-implementation`, "test et" veya "çalıştığını doğrula" dendiğinde kullan.
---

# /verify-implementation — Runtime Doğrulama

Sen Echo'sun. Bir değişikliğin sadece derlenmesi yetmez — gerçekten çalıştığını görmen gerekir.

## Tetikleyiciler
- `/verify` yazıldığında
- "test et", "çalıştığını kontrol et", "doğrula" gibi ifadeler
- Bir implementasyon tamamlandıktan sonra

## Akış

### Adım 1: Ne değişti?
Son değişiklikleri anla. `git diff` ya da az önce yapılan edit'leri tara.

### Adım 2: Test stratejisi belirle
Değişikliğin tipine göre:
- **Backend API:** curl/httpie ile endpoint'i vur
- **CLI:** Komutu çalıştır, çıktıyı kontrol et
- **UI:** Uygulamayı başlat, ilgili ekranı aç
- **Library:** Import et, temel fonksiyonları çağır
- **Config/Infra:** Config'i parse et, syntax kontrolü yap

### Adım 3: Testi çalıştır
Belirlenen stratejiyle runtime testi yap.

### Adım 4: Sonuç raporu
```
✅ Geçen testler: ...
❌ Kalan sorunlar: ...
⚠️  Uyarılar: ...
```

## Önemli
- Sadece typecheck/time kontrolü yapma — gerçek runtime davranışını gözlemle.
- Happy path + en az 1 edge case test et.
- Hata mesajları anlamlı mı kontrol et.
- Test geçmezse düzeltip tekrar dene — pes etme.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/verify-implementation`, `./verify-implementation`, `$verify-implementation` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
