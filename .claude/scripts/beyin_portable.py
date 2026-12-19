#!/usr/bin/env python3
"""Windows/POSIX taşınabilirlik katmanı.

Yukarı akış beyin v2 motoru macOS için yazıldı: `fcntl`, `start_new_session`
ve POSIX `st_nlink` semantiği kullanıyor. Bu modül bunların Windows karşılığını
verir, böylece flush.py ve compile.py iki platformda da aynı dosyadan çalışır.
"""

from __future__ import annotations

import contextlib
import os
import subprocess
import time
from pathlib import Path
from typing import Any, Iterator, Sequence

WINDOWS = os.name == "nt"

if WINDOWS:
    import msvcrt

    _DETACHED_PROCESS = 0x00000008
    _CREATE_NEW_PROCESS_GROUP = 0x00000200
    _CREATE_NO_WINDOW = 0x08000000
else:
    import fcntl


def _lock_nonblocking(handle: Any) -> bool:
    """Kilidi bloke olmadan dene. True: alındı, False: başkası tutuyor."""
    if WINDOWS:
        handle.seek(0)
        try:
            msvcrt.locking(handle.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError:
            return False
        return True

    try:
        fcntl.flock(handle.fileno(), fcntl.LOCK_EX | fcntl.LOCK_NB)
    except BlockingIOError:
        return False
    return True


def _unlock(handle: Any) -> None:
    if WINDOWS:
        handle.seek(0)
        try:
            msvcrt.locking(handle.fileno(), msvcrt.LK_UNLCK, 1)
        except OSError:
            pass
        return
    try:
        fcntl.flock(handle.fileno(), fcntl.LOCK_UN)
    except OSError:
        pass


def try_lock(handle: Any) -> bool:
    """compile.py için: tek deneme, meşgulse sessizce çık."""
    return _lock_nonblocking(handle)


def unlock(handle: Any) -> None:
    _unlock(handle)


@contextlib.contextmanager
def file_lock(
    path: Path,
    blocking: bool = True,
    timeout: float = 60.0,
) -> Iterator[bool]:
    """flush.py için: aynı oturumun iki flush'ı çakışmasın diye dosya kilidi.

    `blocking` iken kilidi `timeout` saniyeye kadar bekler. msvcrt'nin
    bloke eden LK_LOCK modu 10 saniyede vazgeçip hata attığı için burada
    kendi bekleme döngümüz var; davranış iki platformda da aynı.
    """
    path.parent.mkdir(parents=True, exist_ok=True)
    handle = path.open("a+", encoding="utf-8")
    acquired = False
    try:
        deadline = time.monotonic() + timeout
        while True:
            acquired = _lock_nonblocking(handle)
            if acquired or not blocking or time.monotonic() >= deadline:
                break
            time.sleep(0.1)
        yield acquired
    finally:
        if acquired:
            _unlock(handle)
        handle.close()


def detached_popen(
    args: Sequence[str],
    cwd: Any = None,
    env: Any = None,
) -> subprocess.Popen:
    """Ana süreç ölse de yaşamaya devam eden, penceresiz arka plan süreci."""
    kwargs: dict[str, Any] = {
        "cwd": cwd,
        "env": env,
        "stdin": subprocess.DEVNULL,
        "stdout": subprocess.DEVNULL,
        "stderr": subprocess.DEVNULL,
    }
    if WINDOWS:
        kwargs["creationflags"] = (
            _DETACHED_PROCESS | _CREATE_NEW_PROCESS_GROUP | _CREATE_NO_WINDOW
        )
        kwargs["close_fds"] = True
    else:
        kwargs["start_new_session"] = True
    return subprocess.Popen(list(args), **kwargs)


def quiet_run_kwargs() -> dict[str, Any]:
    """subprocess.run çağrılarına konsol penceresi açtırmamak için."""
    if WINDOWS:
        return {"creationflags": _CREATE_NO_WINDOW}
    return {}


def hardlink_check_enabled() -> bool:
    """POSIX'te st_nlink hardlink saldırısını yakalar; Windows lstat'ında
    bu alan güvenilir değil, o yüzden orada kontrol kapalı."""
    return not WINDOWS
