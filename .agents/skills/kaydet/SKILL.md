---
name: kaydet
description: "Mevcut oturumu RatOS kalıcı bağlamına ayrıntılı kaydeder: Last-Session, Threads ve gerekiyorsa Journal. Codex'te `$kaydet`; doğal dilde 'oturumu kaydet', 'oturumu kapat' veya 'hafızaya al' dendiğinde yalnızca açık istek üzerine kullan."
---

# /kaydet — Oturumun tam kaydı

Varsayılan davranış zaten şu: **önemli olan kendiliğinden yazılır.** Karar,
biten iş, açılan/kapanan thread, yön değişikliği — bunlar izin beklemez.
`/kaydet` bunun üstüne gelen şeydir: **detaylı, tam kayıt.**

Kullanıcı bu komutu yazdıysa "konuşmada kalanı da yaz" demektir. Ara adımlar,
gerekçeler, elenen yollar — normalde konuşmada bırakılan şeyler artık yazılır.

## Ne yazılır — üç dosya, sırayla

### 1. `🔮 850-Echo/Last-Session.md` — köprü
Bir sonraki Echo'nun devralabileceği somutlukta. Her oturum başında
**tamamen** context'e enjekte edilir, o yüzden kısa kalmak zorunda.

- **En üste yaz**, eskisi aşağı kayar. Yeni oturum bloğu şu şekilde:
  - `## Session: YYYY-MM-DD (S<n>) — <tek cümlelik başlık>`
  - `### Ne oldu` — bu oturumda ne yapıldı
  - `### Nerede kaldık` — açık uç, bekleyen karar, sıradaki adım
  - `### Dikkat` — bir sonraki Echo'nun bilmezse tökezleyeceği şey
- **~30 satırı geçme.** Session numarası bir öncekinden +1.
- Eski oturum blokları 2-3 satıra sıkıştırılır; ikiden fazla eski blok
  tutulmaz — detay Journal'a gider.

### 2. `🔮 850-Echo/Threads.md` — süren hikâyeler
- Her thread **en fazla 4 satır.** Detay proje dosyasına gider, buraya değil.
- Yeni gelişme varsa ilgili thread'e tarihli tek satır ekle:
  `- 2026-07-31 (S23): <ne oldu>`
- **Biten/ölen thread `## Closed Threads`'e TAŞINIR.** Status'ü ✅ yapmak
  yetmez — hook yalnızca `## Active Threads` altını okur, taşımazsan ölü iş
  her oturum kullanıcıya geri okunur (`close-finished-work`).
- Şüphedeysen sor, taşıma.

### 3. `🔮 850-Echo/Journal.md` — anlatı ve gerekçe
**Sadece gerçek bir karar veya kilometre taşı varsa.** Her oturum değil
(`log-system-rule`). Yazılıyorsa anlatı formunda: ne oldu, neden öyle karar
verildi, ders ne. Last-Session'dan taşan detayın gideceği yer burasıdır.

## Kurallar

- **Vault'a yaz, memory'ye değil.** `notes-go-to-the-vault` — kullanıcının
  görmediği yere yazmak not almak sayılmaz. Memory dosyası tek başına yetmez.
- **Karar çıkmadan yazma.** Ara adımda Threads/Last-Session güncellenmez
  (`dont-write-vault-until-decided`). `/kaydet` geldiyse karar noktasındayız
  demektir — ama hâlâ karara bağlanmamış bir öneri varsa onu "açık soru"
  diye yaz, karar gibi yazma.
- **Nesneyi değil gerekçeyi yaz.** Kullanıcı bir şeyi elediyse asıl kayıt
  gerekçedir, elenen nesne değil (`read-the-reason-not-the-object`).
  "Telegram botu elendi" değil → "kapsam devasa, tek kişi bitiremez" .
- **Frontmatter'ın `modified` alanını güncelle.** Üç dosyada da.
- **Wikilink sadece vault içi dosyaya.** Memory entry backtick, skill slash
  formu — Obsidian'da kırık link üretme.

## Bitince

Kullanıcıya tek cümlelik özet ver: hangi dosyalara ne yazıldı. Dosya dökümü okuma.
Git commit'i otomatik atma — kullanıcı isterse söyler.

## GOTCHAS

- **`Stop` bridge-guard hook'u kaldırıldı (2026-07-30)** → önem ayrımı yapmadan
  her oturum sonunda zorla yazdırıyordu, kullanıcının sitemi buydu: "sürekli
  Threads'e bir şeyler yazıp durma, boşuna token yiyorsun." `.ps1` diskte
  duruyor, geri alınabilir. Çözüm: kayıt eşiği kuralı — önemliyse kendiliğinden
  yaz, önemsizse `/kaydet` bekle.
- **`/kaydet` komut dosyası aylarca yoktu (2026-07-31'de fark edildi)** →
  CLAUDE.md protokolü düzyazı olarak anlatıyordu, `.claude/commands/kaydet.md`
  hiç yazılmamıştı; CLI "unknown command" veriyordu. Protokolün CLAUDE.md'de
  yazılı olması komutun var olduğu anlamına gelmiyor. Çözüm: her yeni skill
  için `skills/<ad>.md` **ve** `commands/<ad>.md` çifti birlikte yazılır.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Codex'te kanonik açık çağrı `$kaydet`'tir. Doğal dilde "oturumu kaydet",
  "oturumu kapat" ve "hafızaya al" ifadelerini de aynı açık istek say.
- `/kaydet` veya `./kaydet` ifadesini Codex'e ait güvenilir komut sözdizimi diye vaat
  etme. Arayüzde skill slash listesinde görünse bile doğrudan ve taşınabilir çağrı `$kaydet`'tir.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
