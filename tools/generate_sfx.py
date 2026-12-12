"""Generate SFX WAV untuk Technotopia (stdlib only)."""
import math
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parent.parent / "assets" / "sounds"
SR = 22050  # sample rate


def write_wav(name: str, samples: list[float]) -> None:
    path = OUT / name
    with wave.open(str(path), "w") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        frames = b"".join(
            struct.pack("<h", max(-32767, min(32767, int(s * 32767))))
            for s in samples
        )
        w.writeframes(frames)
    print(f"wrote {path.name} ({path.stat().st_size} bytes)")


def envelope(i: int, n: int, attack: float = 0.01, release: float = 0.3) -> float:
    t = i / n
    if t < attack:
        return t / attack
    if t > 1 - release:
        return max(0.0, (1 - t) / release)
    return 1.0


def tone(freq: float, dur: float, vol: float = 0.4, slide: float = 0.0) -> list[float]:
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / SR
        f = freq + slide * t
        # harmonik lembut supaya tidak datar
        s = (
            math.sin(2 * math.pi * f * t)
            + 0.35 * math.sin(4 * math.pi * f * t)
            + 0.12 * math.sin(6 * math.pi * f * t)
        )
        out.append(s * vol * envelope(i, n))
    return out


def silence(dur: float) -> list[float]:
    return [0.0] * int(SR * dur)


def mix(a: list[float], b: list[float]) -> list[float]:
    n = max(len(a), len(b))
    return [
        (a[i] if i < len(a) else 0.0) + (b[i] if i < len(b) else 0.0)
        for i in range(n)
    ]


def click() -> list[float]:
    # blip pendek 880Hz -> 1320Hz
    return tone(880, 0.06, vol=0.35, slide=800)


def success() -> list[float]:
    # naik tiga nada: C5 - E5 - G5
    a = tone(523.25, 0.12, vol=0.38)
    b = tone(659.25, 0.12, vol=0.38)
    c = tone(783.99, 0.22, vol=0.40)
    return a + b + c


def error_sound() -> list[float]:
    # turun + buzz: G4 -> E4 dengan distorsi lembut
    n1 = int(SR * 0.15)
    n2 = int(SR * 0.25)
    out: list[float] = []
    for i in range(n1):
        t = i / SR
        f = 392 - 80 * (i / n1)
        s = math.sin(2 * math.pi * f * t) + 0.3 * math.sin(2 * math.pi * f * 3 * t)
        out.append(s * 0.35 * envelope(i, n1, release=0.2))
    for i in range(n2):
        t = i / SR
        f = 311
        s = math.sin(2 * math.pi * f * t) + 0.45 * math.sin(2 * math.pi * f * 2 * t)
        out.append(s * 0.32 * envelope(i, n2, release=0.5))
    return out


def gameover() -> list[float]:
    # empat nada turun pelan: E4 C4 A3 E3
    notes = [329.63, 261.63, 220.00, 164.81]
    out: list[float] = []
    for idx, f in enumerate(notes):
        dur = 0.28 if idx < 3 else 0.55
        out.extend(tone(f, dur, vol=0.40))
    return out


def coin() -> list[float]:
    # ping pendek dua nada naik: B5 -> E6
    a = tone(987.77, 0.07, vol=0.32)
    b = tone(1318.51, 0.18, vol=0.36)
    return a + b


def main() -> None:
    write_wav("click.wav", click())
    write_wav("success.wav", success())
    write_wav("error.wav", error_sound())
    write_wav("gameover.wav", gameover())
    write_wav("coin.wav", coin())


if __name__ == "__main__":
    main()
