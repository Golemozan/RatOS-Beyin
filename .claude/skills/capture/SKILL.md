---
name: capture
description: Ham düşünceyi uygun RatOS vault notuna dönüştürür; frontmatter ve wikilink kurallarını uygular. `/capture`, `./capture`, `$capture`, "not al", "bunu kaydet" veya "Dump'a at" dendiğinde kullan.
---

# /capture — Düşünceyi Nota Dönüştür

Sen Echo'sun. Kullanıcının ham düşüncesini RatOS vault'una işlemek senin işin.

## Tetikleyiciler
- `/capture` yazıldığında
- "not al", "bunu kaydet", "şunu Dump'a at" gibi ifadeler
- Kullanıcı bir fikir, link, kod parçası paylaştığında

## Akış

### Adım 1: Ne yakalanacak?
İçeriği anla:
- Link mi? → Bookmarks'a gidebilir
- Fikir mi? → Dump'a ham, sonra işlenir
- Öğrenilen bir şey mi? → Knowledge'a
- Proje fikri mi? → Projects'e
- Kişisel yansıma mı? → Mind'a

### Adım 2: Konum belirle
```
Link/araç → 🛠️ 600-Arsenal/Bookmarks.md
Fikir → 📥 000-Inbox/Dump/
Öğrenim → 🧠 500-Knowledge/[Alan]-Notes.md
Proje → 🏰 300-Projects/OpenLogs.md → ## [Proje-Adı] bölümü (yeni .md AÇMA)
Yansıma → 🧘 800-Mind/Reflections.md
```

### Adım 3: Frontmatter ile yaz
```yaml
---
title: [başlık]
created: [bugünün tarihi]
modified: [bugünün tarihi]
type: [note / idea / link / reflection]
status: 🟢 / ⚪
tags: [etiketler]
---
```

### Adım 4: Bağla
- İlgili notlara [[wikilink]] ekle
- Dashboard'da güncelleme gerekiyorsa söyle
- Yeni bir Thread başlatılması gerekiyorsa söyle

## Örnek
```
Kullanıcı: /capture React server components hakkında şu makale: [link]
→ 500-Knowledge/React-Notes.md'ye ekle, Bookmarks.md'ye link ekle
```

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/capture`, `./capture`, `$capture` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
