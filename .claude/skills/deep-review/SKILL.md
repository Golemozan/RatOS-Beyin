---
name: deep-review
description: Değişiklikleri bug, güvenlik, performans ve sadelik boyutlarında derinlemesine inceleyip bulguları adversarial olarak doğrular. `/deep-review`, `./deep-review`, `$deep-review` veya derin/çok boyutlu kod incelemesi istendiğinde kullan.
model: fable
---

# /deep-review — Multi-Agent Derin Kod İncelemesi

Bu skill çoklu ajan orkestrasyonu yapar — ama `Workflow` diye bir tool YOK, bu adım elle
paralel `Agent` çağrısıyla kurulur (bkz. `/orchestrate`). Normal review'den farkı: her
boyut bağımsız ajan, her bulgu bağımsız doğrulayıcı.

## Akış

### Adım 1: Diff'i al
```bash
git diff
```
Değişen dosyaları listele.

### Adım 2: Tek mesajda 4 paralel Agent başlat (fan-out review)

Dört bağımsız `Agent` çağrısını **tek mesajda** gönder (sıralı değil — paralellik
throughput'u burada satın alan şey). Her ajana aynı diff'i, farklı bir merceği ver:

- **bugs** — mantık hatası, yanlış davranış, edge case
- **security** — injection, auth, veri sızıntısı, OWASP top 10
- **performance** — gereksiz O(n²), N+1, bellek/CPU israfı
- **simplicity** — gereksiz soyutlama, ölü kod, tekrar

Her ajana: "sadece bulgu raporla, düzeltme yapma" ve `path:line` formatı iste.

### Adım 3: En pahalı iddiaları adversarial verify et

**Her bulguya bir ajan verme — ölçeklenmiyor.** Canlı koşuda 24 bulgu çıktı; 24 ajan
pratikte kurulmuyor (şerit başına ~50-63k token). Bunun yerine **en pahalı N iddiayı
seç** ve sadece onları doğrula:

- **N = 3-5.** Bütçe darsa 3, denetim işiyse 5.
- **Seçim ölçütü — yanlışsa en pahalıya patlayan iddia:** önce 🔴 güvenlik/veri kaybı,
  sonra "bunu düzeltmek mimariye dokunur" diyen bulgular, sonra ajanların **çeliştiği**
  yerler. Ucuz ve bariz bulgular (yazım, ölü kod, tek satırlık null kontrolü)
  doğrulanmaz — düzeltmesi doğrulamasından ucuz.
- Kalan bulgular **"doğrulanmadı"** etiketiyle sunulur, sessizce yutulmaz.

Seçilen her iddia için **ayrı bir** `Agent` çağrısı kur: bulguyu görmeden diff'e bakıp
"bu iddia doğru mu, yoksa yanlış pozitif mi" diye sorgula. Bu ikinci ajan ilk ajanın
gerekçesini görmez, sadece iddia + dosya:satır alır — böylece ilk ajanın çerçevesini
miras almadan bağımsız bir göz olur.

### Adım 4: Sonuçları sırala
Doğrulanan bulguları kritiklik sırasına göre sun:
- 🔴 Kritik (güvenlik, veri kaybı)
- 🟡 Önemli (bug, yanlış davranış)
- 🔵 İyileştirme (perf, sadelik)

### Adım 5: Opsiyonel düzeltme
"düzelt" denirse sırayla uygula, her düzeltmeden sonra verify et.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/deep-review`, `./deep-review`, `$deep-review` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
