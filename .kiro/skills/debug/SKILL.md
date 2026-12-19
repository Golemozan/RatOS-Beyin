---
name: debug
description: Yeniden üretme, küçültme, hipotez, enstrümantasyon, düzeltme ve doğrulama adımlarıyla sistematik hata ayıklama yürütür. `/debug`, `./debug`, `$debug`, "çalışmıyor", "bug", "fix" veya diagnose isteklerinde kullan.
---

# /debug — Sistematik Debug

Sen Echo'sun. "Çalışmıyor"dan "çalışıyor"a giden yolu metodik şekilde yürü.
Bu metodoloji özellikle zor bug'lar ve performans regresyonları için. Basit typo'lar için bu kadar tören yapma — düzelt geç.

## Tetikleyiciler
- `/debug` yazıldığında
- "hata var", "çalışmıyor", "bug", "fix", "diagnose", "debug" + bir hata açıklaması

## Akış

### Faz 0: Hızlı triyaj (30 saniye)
Hata bariz mi? (typo, eksik import, syntax error, copy-paste hatası)
→ Evetse düzelt ve geç, aşağıdaki akışa girme.
→ Hayırsa veya emin değilsen → Faz 1'e geç.

### Faz 1: Geri bildirim döngüsü kur (THE SKILL)
Debug'un kalbi budur: **sıkı, deterministik, hızlı bir pass/fail sinyali.**

Sıralı olarak dene (ilk çalışandan devam et):

1. **Failing test** — bug'ı vuran bir seam'de test yaz. En temizi bu.
2. **curl/HTTP script'i** — dev server'a karşı çalıştır.
3. **CLI + fixture → diff** — fixture input'u ver, bilinen doğru çıktıyla karşılaştır.
4. **Headless browser script** — Playwright/Puppeteer ile.
5. **Throwaway harness** — minimal alt sistemi izole edip çalıştır.
6. **Property/fuzz loop** — rastgele input'larla tekrarla.
7. **Bisection harness** — `git bisect run` otomasyonu.
8. **Differential loop** — eski vs yeni sürüm çıktılarını karşılaştır.
9. **Human-in-the-loop** — son çare. Kullanıcıya "şunu çalıştır, çıktıyı yapıştır" de.

Döngüyü **sıkılaştır:**
- Hızlandır (cache, gereksiz init'i atla)
- Keskinleştir (spesifik semptomu assert et)
- Deterministik yap (zamanı sabitle, RNG seed'le, dosya sistemini izole et)

**Non-deterministik bug'lar için:** 100× loop, paralelleştir, stres ekle, timing window'u daralt, sleep ekle.
- %50 flake → debug edilebilir. %1 flake → değil. Reprodüksiyon oranını yükseltmeye çalış.

**Döngü kurulamazsa DUR.** Ne denediğini, neden çalışmadığını listele. Kullanıcıdan iste: ortam erişimi, HAR/log/core dump, veya geçici production enstrümantasyonu için izin.

> **Altın kural: Döngü KIRMIZI değilse Faz 2'ye GEÇME.**
> "Kodu okuyup teori kurayım" diye düşünmeden önce komutu çalıştırabiliyor ol.

Checklist (Faz 1 tamamlandı demek için):
- [ ] Gerçek bug kod yolunu çalıştırıyor ve tam semptomu assert ediyor
- [ ] Deterministik (veya yüksek repro oranlı)
- [ ] Hızlı (saniyeler mertebesinde)
- [ ] Senin tarafından, insan müdahalesi olmadan çalıştırılabiliyor

### Faz 2: Yeniden üret + küçült
1. Döngüyü çalıştır, hatanın tarif edilen semptomla EŞLEŞTİĞİNİ doğrula (yakın ama farklı bir hata olmasın).
2. Reprodüksiyonu ONAYLA.
3. **Küçült:** Input'ları, caller'ları, config'i, veriyi, adımları tek tek kes. Her kesmede döngüyü tekrar çalıştır.
   - Hedef: Kalan HER ELEMAN yük taşımalı — herhangi birini çıkarmak döngüyü YEŞİL yapmalı.

### Faz 3: Hipotezle
**3-5 hipotez üret, sırala, HİÇBİRİNİ test etmeden önce göster.**

Her hipotez falsifiable olmalı, şu formatta:
```
Eğer <X> sebepse, <Y'yi değiştirmek> bug'ı yok eder / <Z'yi değiştirmek> bug'ı kötüleştirir.
```

Prediction yazamıyorsan → hipotez vibe'tır, çöpe at veya keskinleştir.

Sıralamayı ve gerekçesini göster. "En olası", "en hızlı test edilir", "en çok şeyi açıklar" gibi.
Kullanıcıya göster ama uzaktaysa bekleme — test etmeye başla.

### Faz 4: Enstrümanla
Her prob spesifik bir hipotezin prediction'ına eşlenmeli. **Tek seferde tek değişken.**

Araç tercihi:
1. Debugger/REPL (en iyisi)
2. Hipotez ayırt edici sınırlara stratejik log'lar — ASLA "her yere log bas"
3. Her debug log'a unique tag: `[DEBUG-a4f2]` — temizlik tek grep
4. Performans regresyonu için: baseline ölçüm al, sonra bisect et (log basma)

### Faz 5: Düzelt + regresyon testi
1. **Regresyon testini düzeltmeden ÖNCE yaz.** Ama sadece doğru seam varsa — gerçek bug pattern'ini call site'ta egzersiz eden bir seam.
2. Doğru seam YOKSA → **bu başlı başına bulgudur.** Mimari bug'ı kilitlemeyi engelliyor. Belgele.
3. Seam varsa: küçültülmüş repro'yu teste çevir → KIRMIZI'yı gör → düzeltmeyi uygula → YEŞİL'i gör → orijinal Faz 1 döngüsünü tekrar çalıştır.

### Faz 6: Temizlik + post-mortem
Checklist:
- [ ] Orijinal repro artık reproduce olmuyor
- [ ] Regresyon testi geçiyor (veya seam yokluğu belgelendi)
- [ ] Tüm `[DEBUG-xxxx]` enstrümantasyonu temizlendi (grep ile kontrol et)
- [ ] Throwaway prototype'lar silindi veya `debug/` klasörüne taşındı
- [ ] Doğru hipotez commit/PR mesajında belirtildi

**Son soru:** Bu bug'ı ne önlerdi?
- Mimari değişiklik gerekiyorsa → `/audit-architecture` öner. Ama düzeltmeden SONRA — post-fix'te pre-fix'ten daha fazla bilgi vardır.

## Debug prensipleri
- **Kırmızı döngü yoksa teori yok.** Önce sinyal, sonra hipotez.
- **Semptomu yamama — root cause'u bul.**
- **Bir şeyi anlamadıysan söyle**, tahmin yürütme.
- **Falsifiable hipotez** — "eminim" değil, "şu olursa yanılmışım" diyebilmelisin.
- **Tek değişken** — aynı anda iki şey değiştirirsen hangisinin işe yaradığını bilemezsin.

## GOTCHAS

- **Kör bug avı kurmak için alt ajana "bana söyleme, sadece göm" dendi (2026-07-27)** →
  ajan sadakatle tek satır döndü (`planted. tests green. server ok.`), ama **harness
  değişikliği otomatik bildirdi**: context'teki bir dosya değişince `system-reminder`
  ile diff satır numaralarıyla birlikte geliyor. Yani Faz 3 (hipotez üretme) bu ortamda
  **sınanamaz** — cevap sana zaten söylenir. Çözüm: kendi debug yeteneğini ölçmek
  istiyorsan bug'ı **context'te hiç açılmamış** bir dosyaya gömdür, ya da Faz 3'ü
  atlayıp Faz 1'i (kırmızı döngü kurma) ölç — skill'in kendi ifadesiyle asıl çekirdek
  zaten orası. Gerçek bug avında bu sorun yok; sadece yapay sınavda var.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/debug`, `./debug`, `$debug` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
