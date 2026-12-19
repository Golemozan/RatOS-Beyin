---
title: Skill katalogu ve yonlendirme
created: 2026-12-19
modified: 2026-12-19
type: reference
status: 🟢 active
tags: [echo, reference]
---

## Echo's Toolbox

Skill'ler `.agents/skills`, `.claude/skills` ve `.kiro/skills` arasında Beyin motoru
tarafından aynalanır; birini düzenlemek yeter (`py -3 beyin.py --vault . skill-sync`).

### Motor skill'leri

| Skill | Ne yapar |
|---|---|
| `/beyin` | Kasada bilgi arar, not ve görevleri günceller, biten işi kaydeder |
| `/beyin-doktor` | Hook'lar, motor ve günlük log çalışıyor mu: tek tablo sağlık kontrolü |
| `/beyin-kontrol` | Hafızada yazılı durumun gerçekle uyuşup uyuşmadığını denetler |
| `/beyin-guncelle` | Motoru günceller ya da geri alır |
| `/veri-cek` | ChatGPT/Claude/Gemini'nin senin hakkında bildiklerini çekip kasaya işler |

### İş akışı

| Skill | Ne yapar |
|---|---|
| `/plan` | Kod yazmadan önce dur, plan çıkar, onay al |
| `/quick-dev` | Küçük feature: anla → kodla → doğrula |
| `/verify-implementation` | Değişiklik gerçekten çalışıyor mu, uçtan uca |
| `/debug` | Sistematik hata ayıklama: repro → küçült → hipotez → düzelt |
| `/review` | Diff'i bug, güvenlik ve sadelik açısından inceler |
| `/deep-review` | 4 boyutlu derin inceleme + bulguları doğrulama |
| `/tdd` | Red → green → refactor |
| `/gotcha` | Patlayan şeyi kalıcı olarak yazar |
| `/deep-handoff` | Dışarıdan gelen öneriyi canlı kodda doğrulamadan uygulatmaz |
| `/blindspot` | Yeni domain'e girmeden önce bilinmeyenleri tarar |
| `/grill-me` | Planı her karar dalı tükenene kadar sorgular |
| `/quiz` | Büyük merge sonrası "kodu anladın mı" testi |
| `/audit-architecture` | Mimari kalite taraması |
| `/orchestrate` | Çoklu ajan işinde kim neyi alır |

### Vault / hafıza

| Skill | Ne yapar |
|---|---|
| `/capture` | Ham düşünceyi doğru nota çevirir |
| `/kaydet` | Oturumu Last-Session + Threads + Journal'a kaydeder |
| `/vault-health` | Kırık link, orphan not, eksik frontmatter taraması |
| `/gecmis-import` | Eski sohbet geçmişini (ChatGPT/Claude/Gemini dışa aktarımı) kasaya alır |

### Ne zaman hangisi?

```
Küçük değişiklik (<3 dosya)   → /quick-dev
Orta/büyük (3+ dosya)         → /plan → /quick-dev → /verify-implementation
Yeni domain                    → /blindspot → /plan
Bir şey bozuldu                → /debug
Kod incelemesi                 → /review, büyükse /deep-review
```
