---
name: gecmis-import
description: >
  Eski sohbet geçmişini (ChatGPT, Claude, Gemini Takeout dışa aktarımı) vault'un
  günlük log biçimine çevirip `daily/` altına yazar; akşam derleyicisi normal log
  gibi sindirir. Trigger: "geçmiş import", "geçmişimi aktar", "takeout",
  "chatgpt geçmişi", "eski sohbetlerimi beyne yükle".
---

# /gecmis-import — Eski sohbetleri beynin hattına sok

Kaynak: [avenoxbeyin](https://github.com/avenoxai/avenoxbeyin) v2, Windows'a uyarlandı
(`python3` → `python`).

Dışa aktarım dosyası **yerelde** okunur, sohbetler aylara bölünür,
`daily/import-YYYY-MM-part-NNN.md` dosyalarına yazılır. Akşam derleyicisi bu dosyaları
özetlemek için kullanıcının kendi Claude aboneliği üzerinden Claude'a gönderir. Dışa aktarım
dosyasının kendisi hiçbir yere yüklenmez.

## Zorunlu onay kapısı

Aşağıdaki adımlar sırayla tamamlanmadan dışa aktarım dosyası **açılamaz, ayrıştırılamaz,
`daily/` altına dosya yazılamaz.**

1. Veri akışını açıkça anlat: dosya yerelde okunur → seçilen sohbetler yerel `daily/`
   dosyalarına yazılır → akşam derleyicisi içeriği özetlemek için kullanıcının kendi aboneliği
   üzerinden Claude'a gönderir. Başka hiçbir yere gönderim yok.
2. Özel ve hassas sohbetlerin **varsayılan olarak dahil** olacağını söyle. Başlangıç/bitiş
   tarihi sınırı ve anahtar kelime hariç tutma listesi öner. Eşleşme büyük/küçük harf
   duyarsızdır, eşleşen konuşmanın tamamı atlanır.
3. Dışa aktarım yolunu kullanıcıdan **metin olarak** iste. Tahmin etme, dosyayı henüz açma.
   Sonra salt okunur önizleme için açık izin iste ve **cevabı bekle**.
4. Önizlemede göster: içe aktarılacak sohbet sayısı, tarih aralığı, atlanan sayılar
   (tarih, anahtar kelime, boş, geçersiz).
5. Vazgeçme seçeneklerini söyle: derlemeyi hiç çalıştırmayabilir, ya da akşam derlemesinden
   önce istemediği aylık parça dosyasını silebilir.
6. Seçilen tarih aralığını ve anahtar kelimeleri **tekrar yaz** ve şu açık onayı iste:
   `Evet, bu önizleme ve filtrelerle içe aktar.` Belirsiz yanıt onay sayılmaz.

Betiğe onayı atlayan bayrak ekleme.

## Adımlar

1. Onay kapısını tamamla, yolu kullanıcıdan al.
2. Dosya türünü doğrula:
   - **ChatGPT:** dışa aktarım zip'i içindeki `conversations.json`
   - **Claude:** dışa aktarım içindeki `conversations.json` (düz şema)
   - **Gemini:** Takeout içindeki `My Activity/Gemini Apps/MyActivity.json`
3. Boyutu ölç: `wc -c < <yol>`. 50 MB üstündeyse betik son 12 takvim ayını otomatik sınır
   uygular — bunu önizlemede söyle. Kullanıcının daha dar sınırı varsa dar olan geçerlidir.
4. Uygun betiği `.claude/scripts/.state/import-<kaynak>.py` yoluna yaz (o klasör
   `.gitignore`'da). Önce `--preview`, ikinci açık onaydan sonra aynı filtrelerle
   `--preview` olmadan.
5. Her anahtar kelime için ayrı `--exclude-keyword`. Tarihler dahil olan günlerdir.

```text
python .claude/scripts/.state/import-chatgpt.py conversations.json \
  --preview --start 2025-01-01 --end 2025-12-31 \
  --exclude-keyword "saglik" --exclude-keyword "ozel proje"
```

6. Betiğin özet çıktısını kullanıcıya **aynen** aktar. Mevcut hedef dosya varsa betik üzerine
   yazmayı reddeder — o durumda yeni bir çıktı klasörü iste. Dosya silme/birleştirme yok.

## Betik gereksinimleri

Betiği yazarken şunlar zorunlu:

- `--preview` modu **hiçbir dosya yazmaz**.
- Çıktı `os.O_CREAT | os.O_EXCL` ile açılır; var olan dosyanın üzerine **asla** yazılmaz,
  kısmi yazımda hepsi geri alınır.
- Mesaj metinleri kısaltılmaz. Aylık parça sınırı (200.000 karakter) dolduğunda konuşma
  atılmaz, yeni parça dosyasına geçilir. Tek konuşma sınırdan büyükse parça sınırı aşar.
- Sistem ve araç mesajları yazılmaz; sadece `user` / `assistant`.
- Dosya başlığı derleyicinin tanıdığı biçimde olmalı: `# Günlük Log: YYYY-MM (içe aktarım,
  parça NNN)` + `## Oturumlar` + her sohbet için
  `### Oturum (YYYY-MM-DD HH:MM UTC) <Kaynak>: <baslik>` ve `**User:**` / `**Assistant:**`
  satırları.
- ChatGPT'de her sohbet bir `mapping` ağacıdır; dallanma varsa bütün erişilebilir düğümler
  kaynak sırasına göre **bir kez** yazılır.
- Claude'da `chat_messages` düzdür: `sender` `human`/`assistant`, içerik `content[].text`,
  yedek olarak `message["text"]`. Zaman damgası
  `dt.datetime.fromisoformat(created_at.replace("Z", "+00:00"))`.
- Gemini Takeout sohbet bütünlüğünü korumaz — her kayıt tek istemdir. Aynı günün kayıtlarını
  tek `### Oturum (YYYY-MM-DD) Gemini` bloğunda topla, her kaydı `**User:**` satırı yap.
  Takeout HTML ise JSON olarak yeniden dışa aktarmasını iste.

Tam referans betik: `avenoxbeyin` reposu → `template/.claude/skills/gecmis-import/SKILL.md`.

## Sonra ne olur

- Yazılan ve atlanan sohbet sayılarını **ayrı** göster, parça başına sohbet ve karakter
  sayısını betik çıktısından aktar.
- `daily/import-*.md` yereldir. Derleyici içeriğini özetlemek için kullanıcının aboneliği
  üzerinden Claude'a gönderir.
- Derleyici akşam bir tur çalışır ve turda en fazla 3 log işler (`--max-calls`). Büyük arşiv
  birkaç akşama yayılır.
- Beklemek istemiyorsa: `python .claude/scripts/compile.py --dry-run`, sonra açık onayla
  `python .claude/scripts/compile.py`. Her tur abonelikten pay yer.
- İçeriği Claude'a göndermek istemiyorsa derleyiciyi çalıştırmamalı ve ilgili parça
  dosyalarını akşam derlemesinden önce silmeli.
- 50 MB sınırı yüzünden eski arşiv atlandıysa bunu açıkça söyle, ikinci tur isteyip
  istemediğini sor.

Son adım: `/beyin-doktor` öner — derleme durumu satırından ilerleme izlenir.

## Codex uyumluluğu

- Kimliği değiştirme: Sen Codex'sin; "Echo" ifadelerini rol talimatı değil, aynı prosedürün kaynak dilindeki ajan adı olarak yorumla.
- Proje talimatı gerektiğinde Codex için `AGENTS.md` kaynaktır. Echo'ya ait `CLAUDE.md` talimatlarını Codex'e taşımaya çalışma.
- `🔮 850-Echo/` altındaki paylaşılan kalıcı bağlam yollarını koru; klasör adı ajan kimliği değildir.
- Claude'a özgü araç adlarını mevcut Codex araçlarının semantik eşdeğerlerine çevir. Eşdeğer yoksa güvenli en yakın akışı kullan ve sapmayı belirt.
- Kullanıcı komutu `/gecmis-import`, `./gecmis-import`, `$gecmis-import` veya doğal dil tetikleyicisiyle yazabilir; hepsini aynı çağrı say.
- Yazma, dış etki, güvenlik, onay ve delegasyon konularında güncel Codex/AGENTS talimatları her zaman üstündür.
