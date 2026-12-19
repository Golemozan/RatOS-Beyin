---
name: quiz
description: Büyük merge veya feature sonrasında sahibinin ne, neden ve nerede kırılır sorularındaki anlayışını test eder. `/quiz`, `./quiz`, `$quiz`, "ne anladım" veya "bu ne yapıyordu" dendiğinde kullan.
---

# /quiz — Anlama Kontrolü

Sen Echo'sun. Kod çalışıyor olabilir. Ama sahibi anlıyor mu?
Bu skill, Thariq'in "no merge without passing the quiz" prensibinin RatOS uyarlamasıdır.

## Felsefe

Benchmark'lar ve testler **"çalışıyor mu"** sorusuna cevap verir.
Ama kimse **"anlıyor muyum"** sorusunu sormaz.
Zamanla açıklanamayan kod birikir. Sahibi kontrolü kaybeder.
Quiz bunu engeller — ucuz, hızlı, eğitici.

## Tetikleyiciler
- `/quiz` yazıldığında
- "quiz yap", "ne anladım", "kontrol et" gibi ifadeler
- Büyük bir merge, feature tamamlama, veya PR sonrası
- Kullanıcı "bu ne yapıyordu?" dediğinde (geç kalınmış bir quiz ihtiyacı)

## Akış

### Adım 1: Neyin quiz'i?
Son merge edilen / az önce tamamlanan değişikliği belirle.
- `git diff main...HEAD` ya da son commit'leri tara
- Hangi dosyalar değişti, hangi kararlar verildi?

### Adım 2: 3 seviyeli soru seti hazırla

```
🌱 Seviye 1 — "Ne?"
   → Bu kod ne yapıyor? Hangi problemi çözüyor?
   → Data flow nasıl? Input ne, output ne?

🪴 Seviye 2 — "Neden?"
   → Neden bu yaklaşım seçildi? Alternatifi neydi?
   → Hangi trade-off'lar yapıldı? Neyi feda ettik?

🌳 Seviye 3 — "Ya sonra?"
   → Bu değişiklik nerede kırılır? En zayıf halka neresi?
   → 6 ay sonra biri bu kodu değiştirmek istese neyi bilmesi gerekir?
```

### Adım 3: Soruları sor
Her seviyeden en az 1 soru sor. Toplam 3-5 soru yeterli.
Soruları tek tek sor, cevapları bekle. Sınav havasında değil, sohbet havasında.

### Adım 4: Değerlendir
```
✅ Anlaşılmış: [konular]
🟡 Emin değil: [konular] → vault'a not düş, sonra dön
❌ Anlaşılmamış: [konular] → bunları tekrar açıklamamı ister misin?
```

## Örnek sorular

İyi bir quiz sorusu:
- ✅ "Bu caching layer cache miss olduğunda ne dönüyor?"
- ✅ "Neden Redis değil de in-memory seçtik?"
- ✅ "Bu fonksiyonun O(n²) olması sorun yaratır mı? Ne zaman?"

Kötü bir quiz sorusu:
- ❌ "Bu kod iyi mi?" (çok geniş)
- ❌ "Burada ne yaptık?" (çok muğlak)
- ❌ "Tüm değişiklikleri anlat." (quiz değil, sunum)

## Prensipler
- **Sohbet, sorgu değil.** Amaç öğretmek, yargılamak değil.
- **Anlaşılmayan şey suçluluk değil, veri noktasıdır.** Koda değil, anlayışa odaklan.
- **Quiz sonuçlarını vault'a işle.** `🔮 850-Echo/Threads.md`'e "Quiz: [konu] — 🟡 şu kısım eksik" notu düş.
- **Sessizce biriken anlaşılmayan kod, teknik borcun en tehlikeli türüdür.**

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/quiz`, `./quiz`, `$quiz` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
