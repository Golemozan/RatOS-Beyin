"""RatOS Beyin kurulumu: kur.ps1 bu dosyayi Python 3.11+ ile calistirir.

Makineye ozel durum klasorunu ayarlar, motoru baslatir, Claude Code ve Codex hook'larini
bu klasorun yoluyla yazar. Notlara dokunmaz. Tekrar calistirmak guvenlidir.
"""
import base64
import json
import os
import subprocess
import sys
from pathlib import Path

VAULT = Path(__file__).resolve().parents[2]
PYTHON = sys.executable
STATE = Path(os.environ.get("RATOS_STATE") or Path.home() / ".ratos-beyin-state")


def hook_command(harness):
    hook = VAULT / ".claude" / "scripts" / "beyin_v3_hook.py"
    ps = (f"& '{PYTHON}' '{hook}' '--vault' '{VAULT}' '--state' '{STATE}' "
          f"'--harness' '{harness}'; exit $LASTEXITCODE")
    enc = base64.b64encode(ps.encode("utf-16-le")).decode("ascii")
    return f"powershell.exe -NoProfile -NonInteractive -EncodedCommand {enc}"


def hook_set(harness, prompt_counter=False):
    cmd = hook_command(harness)

    def one(timeout, matcher=None):
        entry = {"hooks": [{"type": "command", "command": cmd, "timeout": timeout}]}
        if matcher:
            entry = {"matcher": matcher, **entry}
        return [entry]

    hooks = {
        "SessionStart": one(20),
        "UserPromptSubmit": one(20),
        "Stop": one(20),
        "PostToolUse": one(20, "Edit|Write|apply_patch|MultiEdit|NotebookEdit"),
        "PreCompact": one(20),
        "SessionEnd": one(3),
    }
    if prompt_counter:
        pc = VAULT / ".codex" / "hooks" / "prompt-counter.ps1"
        hooks["UserPromptSubmit"].insert(0, {"hooks": [{
            "type": "command",
            "command": f'powershell.exe -NoProfile -ExecutionPolicy Bypass -File "{pc}"',
            "timeout": 5}]})
    return hooks


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")


def beyin(*args):
    return subprocess.run([PYTHON, str(VAULT / "beyin.py"), "--vault", str(VAULT), *args],
                          capture_output=True, text=True, encoding="utf-8", errors="replace")


def main():
    STATE.mkdir(parents=True, exist_ok=True)
    write_json(VAULT / ".beyin-runtime.json", {"state": str(STATE), "schema": 1})

    result = beyin("init")
    if result.returncode != 0:
        sys.exit("beyin.py init basarisiz:\n" + (result.stdout + result.stderr).strip())

    # Claude Code: motor hook'lari makineye ozel oldugu icin settings.local.json'a yazilir.
    # .claude/settings.json'daki tasinabilir hook'lar ayrica calismaya devam eder.
    local = VAULT / ".claude" / "settings.local.json"
    data = {}
    if local.exists():
        try:
            data = json.loads(local.read_text(encoding="utf-8"))
        except ValueError:
            data = {}
    data["hooks"] = hook_set("claude")
    write_json(local, data)

    write_json(VAULT / ".codex" / "hooks.json", {"hooks": hook_set("codex", prompt_counter=True)})

    beyin("skill-sync")
    beyin("sync")

    print()
    print("RatOS Beyin kuruldu.")
    print(f"  Vault : {VAULT}")
    print(f"  Durum : {STATE}")
    print()
    print("Sonraki adim: bu klasorde 'claude' (Claude Code) ya da 'codex' ac.")
    print("Ilk oturumda Echo seni tanimak icin birkac soru sorar ve Core.md'ye yazar.")
    print(f'Saglik kontrolu: "{PYTHON}" beyin.py --vault . doctor --human')


if __name__ == "__main__":
    main()
