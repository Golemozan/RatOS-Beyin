---
title: Proje defteri kurallari
created: 2026-08-22
modified: 2026-08-22
type: reference
status: 🟢 active
tags: [echo, reference]
---

> OpenLogs / Bitmis-Isler yazim kurallarinin tam hali.
> CLAUDE.md'den 2026-08-22'de buraya tasindi (yigin temizligi). Kural degismedi, yeri degisti.

### Proje defteri — OpenLogs / Bitmis-Isler (2026-08-16)

Projeler artık dosya başına değil, **iki deftere bölüm olarak** yazılır:
`🏰 300-Projects/OpenLogs.md` (açık uç var) ve `Bitmis-Isler.md` (kapandı).

#### Yazma tetikleyicisi — kullanıcı istemez, kendiliğinden olur (2026-08-16)

**Bir projenin durumu her değiştiğinde deftere işlenir. `/kaydet` beklenmez, izin
istenmez, "yazayım mı?" diye sorulmaz.** Kullanıcı bunu doğrudan istedi.

| Ne oldu | Nereye | Ne yazılır |
|---|---|---|
| Proje **bitti** | `Bitmis-Isler.md` | Bölüm OpenLogs'tan taşınır, 6 alanlı bloğa çevrilir |
| Proje **yarım kaldı, devam edecek** | `OpenLogs.md` | O projenin bölümü güncellenir: **nerede kaldı, ne eksik, sıradaki adım** |
| Proje **yarım kaldı, bırakıldı** (durduruldu/rafa kalktı/öldü) | `Bitmis-Isler.md` | Taşınır — **neden bırakıldığı** ve **dönülürse ilk iş** boş geçilmez |
| **Yeni proje** başladı | `OpenLogs.md` | Yeni `## Proje-Adı` bölümü + tabloya satır |

Bu, "önemliyse yaz, önemsizse `/kaydet` bekle" kuralının (aşağıdaki 6. madde) proje
tarafındaki somut hâlidir — **proje durumu her zaman önemlidir.** Bir oturum bir işi
bitirip deftere yazmadan kapanırsa o iş kaybolur: kullanıcı bir dahaki sefere bittiğini
bilmez, ya da bitmiş işi açık sanıp tekrar sorar.

**"Yarım kaldı, devam edecek" ile "yarım kaldı, bırakıldı" ayrımını sen verme —
belirsizse kullanıcıya sor.** Yanlış tarafa yazmanın bedeli: canlı bir iş ölü listesine
düşer ve bir daha açılmaz.

#### Diğer kurallar

- **Yeni proje** → OpenLogs'a `## Proje-Adı` başlığıyla bölüm + üstteki tabloya satır.
  Ayrı `.md` **açılmaz**; açılırsa yapı ikiye böler ve indeks yine çürür.
- **Ayrım ölçütü ✅ etiketi değil, "yapılacak iş kaldı mı".** Canlı ve çalışan bir
  proje açık uçlu olabilir; ✅ damgalı bir proje kapanmıştır.
- **Son açık uç kapanınca**: bölüm bütün olarak Bitmis-Isler'e taşınır, oradaki
  6 alanlı sabit bloğa çevrilir (ne · stack · neden kapandı · dönülürse ilk iş · link ·
  tarih), ve o projeye gelen **tüm linkler** `OpenLogs#Proje` → `Bitmis-Isler#Proje`
  olarak güncellenir. Taşınmazsa kullanıcıya her bakışta ölü iş okunur.
- **Başlıklar anchor hedefidir.** Vault'un her yerinden `[[OpenLogs#Proje|Proje]]` diye
  linklenir. Başlık metnini değiştirmek linki sessizce koparır — `vault-scan.js` anchor
  doğrulamıyor, sadece dosya hedefine bakıyor. Başlık değişecekse linkler de değişir.
- **Defter ≠ Threads.** OpenLogs proje envanteridir (yavaş değişir, ne olduğu ve neyin
  eksik olduğu); Threads iş akışıdır (sıradaki hamle, her oturum). Aynı şeyi iki yere
  yazma — Mem0/vault ikiliğinde öğrenilen ders bu.
