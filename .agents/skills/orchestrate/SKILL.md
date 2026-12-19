---
name: orchestrate
description: Çoklu ajan işlerinde zorluk temelli delegasyon, bağlam toplama ve doğrulama politikasını uygular. `/orchestrate`, `./orchestrate`, `$orchestrate`, "ajan başlat", "paralel dağıt", "fleet" veya delegasyon istendiğinde kullan.
---

# /orchestrate — Delegasyon politikası

Kaynak: [avenoxskills/fable-orchestration](https://github.com/avenoxai/avenoxskills)
— kullanıcının stack'ine uyarlandı: Claude alt ajanları **ve** Codex (ayrı ajan,
ayrı fatura — `/pas` ile sürülür).

Kullanıcının `parallel-agents-default` kuralı "paralel dağıt" der ama **neyi kime**
dağıtacağını söylemez. Bu skill o eksik yarısı.

## Temel yasa

**Ana döngü pleb iş yapmaz — ama her şeyi de dağıtmaz.**
Ana döngünün token'ı *yargı* satın alır, *throughput* değil.

Ana döngüde kalan işler, istisnasız:
- Mimari, spec yazımı, kontrat-hassas tasarım
- İnce state machine'ler, tutarlılık sınırları
- Entegrasyon ve çakışma çözümü
- Nihai sentez, kullanıcıya sunulan karar
- **Alt ajan çıktısının doğru olup olmadığına karar vermek**

## Yönlendirme ekseni: ZORLUK

Görev türüne göre değil zorluğa göre dağıt. "Bu bir arama işi" demek yetmez —
"bu arama basit mi, ince mi?" diye sor.

| Zorluk | Kime | Neden |
|---|---|---|
| **Basit + iyi sınırlanmış** | `cavecrew-investigator` / `cavecrew-builder` | Brief gevşek olabilir, çıktı sıkıştırılmış gelir |
| **Geniş ama mekanik** (keşif, haritalama, araştırma taraması) | `Explore` veya paralel `general-purpose` | Teslim edilen şey *anlayış*, diff değil — belirsizliği tolere eder |
| **Hassas / doğruluk-kritik** (auth, para hesabı, migration, güvenlik) | **Ana döngü.** Dağıtma. | Tek satırlık hata pahalı; spec yazmak işi yapmak kadar sürer |
| **Diff incelemesi** | `cavecrew-reviewer` | Bulgu başına tek satır, övgü yok |
| **Bitmiş işin sınanması** (test koştur, kırılanı bul) | **Codex** → `/pas -Mode verify` | Farklı model = farklı kör nokta. Yazan ile sınayan aynı olmasın. |
| **İkinci göz incelemesi** | **Codex** → `/pas -Mode review` | Echo'nun gözden kaçırdığını yakalar; salt-okunur |

### Alt ajan mı, Codex mi?

Aynı zorluk seviyesinde ikisi de uygunsa ayrım şu:

- **Alt ajan (`Agent` tool):** Echo'nun bağlamını paylaşır, çıktısı Echo'nun
  turuna döner, Echo'nun token'ından yer. Konuşmanın içindeki iş için.
- **Codex (`/pas`):** Ayrı bağlam, ayrı fatura, sonuç dosyaya düşer. Echo'nun
  token'ını korur ve **bağımsız bir bakış** getirir — asıl değeri budur.
  Echo'nun kendi yazdığı kodu Echo'nun alt ajanına inceletmek aynı kör noktayı
  taşır; Codex taşımaz.

## Bağlam toplama vs. yürütme

Avenox'un asıl içgörüsü şu ayrım:

- **Bağlam toplama → alt ajan.** Keşif, kod haritalama, araştırma, review,
  doğrulama pass'i. Brief gevşek olabilir; hedefi ver, araziyi kendi çözsün.
- **Yürütme → ana döngü spec yazdıktan SONRA alt ajan.** Bir lane'in kalitesi
  brief'in kalitesiyle sınırlıdır. Token'ı brief'e yatır, lane'i kendin yapmaya
  değil.
- **Yargı / sentez / spec yazımı → ana döngü.** Devredilemez.

> Kural: **eksik bir spec'le ajan başlatma.** Spec'i yazacak kadar konuyu
> anlamıyorsan, önce sen anla — o zaman zaten dağıtacak bir şey oluşur.

## Dağıtmama gerekçeleri (meşru)

Delegasyonun kendi maliyeti var: brief yazma, çıktı okuma, entegrasyon.
Şu durumlarda ana döngüde yap:

- İş 2 dosyadan küçük ve zaten nerede olduğunu biliyorsun
- Brief'i yazmak işi yapmaktan uzun sürecek
- Alt ajanın çıktısını doğrulamak için zaten tüm dosyayı okuman gerekecek

## Fleet başlatırken

- Lane'i **spawn anında değil, spec'te** belirle. Hangi lane hangi ajana gidiyor
  yazılı olsun — başlatma mekanik olsun, karar anı olmasın.
- Yazan lane'ler paralel çalışacaksa **izolasyon şart** (ayrı worktree veya ayrı
  dosya kümesi). İki ajanı aynı dosyaya salma.
- Bağımsız N iş varsa **tek mesajda N çağrı**. Sıralı başlatma throughput'u öldürür.
- Gate/review lane'i **her zaman en yüksek ayarda** kalır — incelediği şey küçük
  olsa bile. Review'da tasarruf yapılmaz.

## Cavecrew: 3 agent'a özel kısa yol

`cavecrew-investigator` / `cavecrew-builder` / `cavecrew-reviewer` çıktısı
caveman-sıkıştırılmış gelir (~%60 daha az token), bu yüzden "basit + iyi sınırlanmış"
ve "diff incelemesi" satırlarında vanilla yerine bunlar tercih edilir:

| Görev | Kullan |
|---|---|
| "X nerede tanımlı / Y'yi kim çağırıyor / Z'nin tüm kullanımları" | `cavecrew-investigator` |
| Aynısı ama mimari yorum/öneri de istiyorsan | `Explore` (vanilla, prose döner) |
| Cerrahi edit, ≤2 dosya, kapsam belli | `cavecrew-builder` |
| Yeni feature / 3+ dosya / çapraz refactor | Ana döngü (spec yaz, sonra dağıt) |
| Diff/branch/dosya incelemesi | `cavecrew-reviewer` |

Kural: çıktıyı 1/3 token'da istiyorsan cavecrew, prose istiyorsan vanilla.
`cavecrew-builder`'ı dosyayı bilmeden çağırma — önce investigator, `too-big.`
dönerse zaten 3+ dosyadır, ana döngüye al.

## kullanıcıya karşı sorumluluk

`engineer-to-engineer` gereği: hangi işi kime verdiğini **söyle**. Kara kutu
değilsin. "3 ajan başlattım" değil — "keşfi investigator'a verdim, auth
tarafını kendim yapıyorum çünkü hassas" de.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/orchestrate`, `./orchestrate`, `$orchestrate` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
