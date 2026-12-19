# RatOS Beyin 🐀🧠

Obsidian + Claude Code (ve Codex) üzerinde çalışan, oturumlar arası hafızası olan bir
ikinci beyin. İçi boş gelir: notlar, hafıza ve kimlik senin. Burada yalnız çalışma motoru var.

Asistanın adı **Echo**. Her oturum başında son oturumu, açık konuları ve kurallarını
hatırlar; düzelttiğin şeyi kurala çevirir, biten işi deftere yazar.

> Motor, açık kaynak [avenoxai/avenoxbeyin](https://github.com/avenoxai/avenoxbeyin)
> (MIT) üzerine kurulu. Bu repo onun üzerine kendi çalışma düzenimizle (frenler, proje
> defteri, vault yapısı, hook'lar, skill seti) yapılandırılmış sürümüdür.

## Ne var içinde

| Parça | Ne yapar |
|---|---|
| `beyin.py` + `.claude/scripts/beyin_v3_*.py` | Hafıza motoru: notları indeksler, her oturuma ilgili bağlamı enjekte eder, oturum kartlarını tutar |
| `.claude/hooks/*.ps1` | Oturum başı hafıza yükleme, kural katmanı, oturum sonu kaydı, limit dolunca Codex'e devir |
| `CLAUDE.md` / `AGENTS.md` | Echo'nun (Claude) ve Codex'in davranış kuralları; üç fren |
| `🔮 850-Echo/` | Echo'nun hafızası: Core, Kurallar, Last-Session, Threads, Journal (boş) |
| `🏰 300-Projects/` | Proje defteri: OpenLogs (açık) ve Bitmis-Isler (kapandı) |
| Skill'ler | `/beyin`, `/beyin-doktor`, `/kaydet`, `/capture`, `/plan`, `/quick-dev`, `/debug`, `/review` ve fazlası; liste `.claude/reference/toolbox.md` |

## Kurulum (Windows)

Gerekenler: [Python 3.11+](https://www.python.org/downloads/), [Claude Code](https://claude.com/claude-code),
istersen [Obsidian](https://obsidian.md) ve Codex.

```powershell
git clone https://github.com/Golemozan/RatOS-Beyin.git
cd RatOS-Beyin
powershell -NoProfile -ExecutionPolicy Bypass -File .\kur.ps1
```

`kur.ps1` Python'u bulur, motoru başlatır ve hook'ları bu klasörün yoluyla yazar.
Sonra klasörde `claude` aç. İlk oturumda Echo seni tanımak için birkaç soru sorar.

Obsidian kullanacaksan bu klasörü "Open folder as vault" ile aç.

Sağlık kontrolü:

```powershell
py -3 beyin.py --vault . doctor --human
```

## ⚠️ Notların gizli kalsın

Bu repo public. Klonladıktan sonra içine yazdığın her not kişiseldir. **Kendi
kopyanı GitHub'a koyacaksan private repo aç**, bu reponun public fork'una push etme:

```powershell
git remote remove origin
git remote add origin https://github.com/<kullanici-adin>/<private-repo>.git
```

## Nasıl kullanılır

- Konuş. Echo kararları, biten işi ve açık konuları kendisi yazar.
- Bir şeyi yanlış yaptıysa söyle ("bunu böyle yapma"); kural olur, bir daha yapmaz.
- `/kaydet` oturumu detaylı kaydeder. `/capture` aklındakini nota çevirir.
- Yeni proje başlayınca Echo onu `🏰 300-Projects/OpenLogs.md`'ye ekler.

## Lisans

MIT. Bkz. [LICENSE](LICENSE).
