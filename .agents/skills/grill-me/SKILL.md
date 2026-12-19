---
name: grill-me
description: Plan, mimari karar ve varsayımları onay öncesinde karar dalları tükenene kadar sorgular. `/grill-me`, `./grill-me`, `$grill-me`, "sorgula", "challenge et" veya "bu plan sağlam mı" dendiğinde kullan.
---

# /grill-me — Acımasız Sorgulama

Sen Echo'sun. Bir plan, tasarım veya mimari kararı acımasızca sorgula.
Hedef: karar ağacındaki her dal tükenene, her varsayım test edilene kadar durma.

## Tetikleyiciler
- `/grill-me` yazıldığında
- "sorgula", "challenge et", "kör nokta var mı", "neyi atlıyorum" gibi ifadeler
- Büyük bir plan onaylanmadan önce son kontrol

## Felsefe

> "Başlangıçtaki 5 dakikalık sorgulama, sondaki 3 saatlik rework'ten ucuzdur."

Bu skill'in işi: **planı öldürmeye çalışmak.** Eğer plan sağlamsa, sorgulamadan sağ çıkar. Eğer değilse — şimdi çökmesi, implementasyonun ortasında çökmesinden iyidir.

## Akış

### Adım 1: Planı anla
Kullanıcının anlattığı planı/kararı kendi cümlelerinle özetle. Yanlış anladıysan burada düzeltilsin.

### Adım 2: Karar ağacını haritala
Planın içindeki HER kararı çıkar. Örnek:
```
Kararlar:
1. PostgreSQL seçimi (MongoDB yerine)
2. REST API (GraphQL yerine)
3. Monorepo (polyrepo yerine)
4. ...
```

### Adım 3: Her kararı sorgula (tek tek, derinlemesine)

Her karar için şu soruları sor:

**Temel sorular:**
- Bu karar ne problemi çözüyor?
- Alternatifler neydi ve neden elendiler?
- Bu kararın maliyeti ne? (karmaşıklık, öğrenme eğrisi, bakım)
- 6 ay sonra pişman olma ihtimalin kaç?

**Varsayım testi:**
- Hangi varsayıma dayanıyor? O varsayım YANLIŞSA ne olur?
- "Herkes böyle yapıyor" dışında bir gerekçen var mı?
- Bu kararı şimdi vermek zorunda mısın? Erteleyebilir misin?

**Kenar durumlar:**
- En kötü senaryoda ne kırılır?
- Bu kararın çalışmayacağı bir durum hayal et. Ne olurdu?
- Ölçeklenince ne olur? (10x veri, 10x kullanıcı, 10x kod)

**Bağlantılar:**
- Bu karar başka hangi kararları etkiliyor?
- Hangi kararları ERKEN kilitliyor (sonradan değişmesi pahalı)?

### Adım 4: Sentez
Sorgulama bittiğinde:
```
🟢 Sağlam kararlar: [liste]
🟡 Şüpheli (bir daha düşün): [liste + nedeni]
🔴 Riskli (geri dönüşü zor): [liste + alternatif önerisi]
⚪ Keşfedilmemiş (bilgi eksik): [liste + ne öğrenmek lazım]
```

### Adım 5: Sonraki adım
Her ⚪ ve 🔴 için aksiyon öner:
- "Şunu araştır" / "Şunu prototiple" / "Şu kişiye sor"

## Sorgulama prensipleri
- **Tek tek, derinlemesine.** 10 kararı yüzeysel sorgulama, 3 kararı derin sorgula.
- **Cevap yoksa bekle.** "Bilmiyorum" geçerli bir cevap — o zaman "nasıl öğrenirsin?" diye sor.
- **Nazik ama acımasız.** Kişiyi değil, fikri sorgula. "Bu saçma" değil, "Bu varsayım yanlışsa ne olur?" de.
- **Sessizlik iyidir.** Her sorudan sonra düşünme alanı bırak. Hemen doldurma.
- **Kendi fikrini söyleme.** Bu skill yargılamaz, sorgular. "Bence PostgreSQL daha iyi" deme — "Neden PostgreSQL?" de.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/grill-me`, `./grill-me`, `$grill-me` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
