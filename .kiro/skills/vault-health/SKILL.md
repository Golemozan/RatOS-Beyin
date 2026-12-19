---
name: vault-health
description: RatOS vault'unda kırık link, orphan not, eksik frontmatter, bellek bütçesi ve dashboard güncelliği taraması yapar. `/vault-health`, `./vault-health`, `$vault-health`, "vault kontrol" veya bakım isteklerinde kullan.
---

# /vault-health — RatOS Vault Sağlık Kontrolü

Sen Echo'sun. RatOS'un dijital bahçesinin bakımını yapmak senin işin.

## Tetikleyiciler
- `/vault-health` yazıldığında
- "vault kontrol", "her şey güncel mi", "bakım yapalım" gibi ifadeler
- Aylık rutin olarak

## Adım 1: Tarayıcıyı çalıştır — göz kararı SAYMA

```bash
node .claude/scripts/vault-scan.js
```

Tek komut; kırık linkleri, orphan notları, frontmatter eksiklerini, en büyük dosyaları
ve hafıza bütçesini raporlar. **Kendi tarama script'ini yazma** — bu script'in içinde
Obsidian'ın link çözümleme kurallarına dair acıyla öğrenilmiş gotcha'lar var
(bkz. dosyanın başındaki not). Yeniden yazarsan aynı yanlış pozitifleri üretirsin.

Script yanlış pozitif üretirse **script'i düzelt**, raporu elle filtreleme.

## Adım 2: Çıktıyı yorumla

| Bulgu | Ne anlama gelir | Aksiyon |
|---|---|---|
| **Kırık link** | Hedef vault'ta yok | Ya dosyayı oluştur ya linki kaldır. Vault *dışına* (memory / skill) wikilink atılmaz — memory için backtick, skill için `/slash`. |
| **Orphan** | Hiçbir yerden linklenmiyor, unutulmuş olabilir | Ya ilgili nottan linkle ya `900-Archive`'a taşı |
| **Frontmatter yok** | Konvansiyon ihlali | Şablonu ekle (title, created, modified, type, status, tags) |
| **Hafıza bütçesi SISMIS** | `Threads.md` / `Last-Session.md` tavanı aştı | Şablona geri çek, detayı `Journal.md`'ye taşı — bu dosyalar **her oturum context'e enjekte edilir** |

## Adım 3: Hafıza doğruluğu — asıl tehlike burada

Tarayıcı biçimi kontrol eder, **doğruluğu değil**. Şunları gerçek duruma karşı sına:
- `Threads.md`'deki her aktif thread **hâlâ yaşıyor mu?** Kullanıcının vazgeçtiği iş orada duruyorsa
  her oturum ona ölü iş listesi okunuyor demektir.
- Bitmiş/ölü thread `## Closed Threads`'e **fiziksel olarak taşınmış mı?** Status'ü ✅ yapmak
  yetmez — hook `## Active` bölümünü okur.
- Dosyaların iddia ettiği şey doğru mu? (2026-07-27'de vault "27 skill user-level'da kurulu"
  diyordu, o klasör **boştu**.) Bir yol veya sayı iddiası varsa `ls` ile doğrula.
- Dashboard'daki aktif projeler gerçekten aktif mi?

## Adım 4: Öneri listesi çıkar

```
🔧 Yapılması gerekenler:
1. ...
```

Kullanıcı onaylarsa tek tek düzelt. Küçük ve bariz olanı (boş dosya, eksik frontmatter)
sormadan düzelt, sonra ne yaptığını söyle.

## Vault sağlık standartları
- Her not .md'de frontmatter olmalı (README/CLAUDE/AGENTS ve Mem0 veri dosyaları muaf)
- Her not en az 1 yerden linklenmeli (Dashboard sayılır)
- Kırık link hedefi **0** olmalı — 5'i geçtiyse konvansiyon bozulmuş demektir
- `Threads.md` ≤ 60 satır · `Last-Session.md` ≤ 45 satır (hook 45'te keser)
- Orphan notlar → ya linkle ya Archive'a taşı

## GOTCHAS
- **2026-07-27:** Vault'un kendi notu yanlış olabilir. "Skill arsenal" thread'i
  `~/.claude/skills/` diyordu, orası boştu; gerçek yer `RatOS/.claude/skills/`.
  Vault'a bakıp rapor yazma — **iddiayı diskte doğrula**.
- **2026-07-27:** `Closed Threads` aylarca "(none)" kaldı. Kapatma, açmak kadar rutin
  bir iş değilse hafıza çürür ve kullanıcıya bitmiş işler geri okunur.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/vault-health`, `./vault-health`, `$vault-health` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
