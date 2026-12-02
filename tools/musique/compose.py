# Compose et enregistre la musique de BUTIN : un jazz-funk de braquage décontracté.
#
# Usage (avec le Python de Blender, qui contient numpy) :
#   blender.exe --background --factory-startup --python tools/musique/compose.py -- <dossier_du_projet>
#
# Résultat, dans assets/butin_music/ :
#   - calme.wav  : au calme (84 battements par minute, swing, piano électrique, balais, vibraphone)
#   - alarme.wav : quand l'alarme sonne (116 bpm, batterie complète, basse qui marche, cuivres)
# Deux boucles de 16 mesures, sans couture : la fin se raccorde au début.
# 100 % original : chaque note est écrite ici, chaque son est calculé (aucun échantillon).

import math
import os
import struct
import sys
import wave

import numpy as np

SR = 32000
rng = np.random.default_rng(1793)

# --- La grille d'accords (8 mesures, jouées deux fois) ------------------------------
# (basse, accord du piano électrique), en numéros MIDI (60 = do du milieu). Tonalité : ré majeur.
CHORDS = [
    (43, [59, 62, 66, 69]),  # Sol maj9
    (42, [57, 61, 64, 69]),  # Fa# m7
    (40, [55, 59, 62, 66]),  # Mi m9
    (45, [55, 61, 66, 71]),  # La 13
    (38, [54, 57, 61, 64]),  # Ré maj9
    (47, [62, 66, 69, 73]),  # Si m9
    (40, [55, 59, 62, 66]),  # Mi m9
    (45, [55, 61, 64, 67]),  # La 7
]

# La mélodie du vibraphone : (mesure, temps, durée en temps, note MIDI). Deux phrases.
MELODY_A = [
    (0, 0.5, 1.0, 74), (0, 1.66, 0.5, 76), (0, 2.0, 1.5, 78),
    (1, 1.0, 0.5, 76), (1, 1.66, 0.5, 73), (1, 2.0, 2.0, 69),
    (2, 0.5, 1.0, 71), (2, 1.66, 0.5, 74), (2, 2.0, 1.0, 76), (2, 3.0, 1.0, 74),
    (3, 0.0, 3.0, 73),
    (4, 0.5, 0.5, 69), (4, 1.0, 0.5, 71), (4, 1.66, 0.5, 73), (4, 2.0, 2.0, 76),
    (5, 1.0, 0.5, 78), (5, 1.66, 0.5, 76), (5, 2.0, 1.5, 74),
    (6, 0.5, 1.0, 71), (6, 1.66, 0.5, 74), (6, 2.5, 1.5, 76),
    (7, 0.0, 2.0, 73), (7, 2.66, 0.5, 69), (7, 3.33, 0.5, 71),
]
MELODY_B = [
    (0, 0.0, 1.5, 78), (0, 2.0, 0.5, 81), (0, 2.66, 0.5, 78), (0, 3.33, 0.5, 76),
    (1, 0.0, 2.0, 73), (1, 2.66, 1.0, 76),
    (2, 0.0, 0.5, 79), (2, 0.66, 0.5, 78), (2, 1.33, 0.5, 76), (2, 2.0, 2.0, 74),
    (3, 0.5, 0.5, 73), (3, 1.0, 0.5, 76), (3, 1.66, 2.0, 79),
    (4, 0.0, 2.0, 78), (4, 2.66, 1.0, 76),
    (5, 0.0, 1.0, 74), (5, 1.0, 1.0, 73), (5, 2.0, 2.0, 71),
    (6, 0.5, 1.0, 74), (6, 1.66, 0.5, 76), (6, 2.0, 1.0, 78), (6, 3.0, 1.0, 81),
    (7, 0.0, 3.5, 78),
]


def freq(note):
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


class Track:
    """Un morceau en boucle : chaque son ajouté qui dépasse la fin revient au début."""

    def __init__(self, bpm, bars):
        self.beat = 60.0 / bpm
        self.length = int(round(bars * 4 * self.beat * SR))
        self.buf = np.zeros(self.length)

    def at(self, bar, beat):
        return (bar * 4 + beat) * self.beat

    def add(self, start_seconds, samples, gain=1.0):
        start = int(round(start_seconds * SR)) % self.length
        idx = (np.arange(len(samples)) + start) % self.length
        np.add.at(self.buf, idx, samples * gain)


def env(n, attack, decay):
    t = np.arange(n) / SR
    return np.minimum(1.0, t / max(attack, 1e-4)) * np.exp(-t * decay)


# --- Les instruments ------------------------------------------------------------------

def rhodes(note, seconds, vel=1.0):
    """Piano électrique : un son rond, une petite cloche à l'attaque, un léger trémolo."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    f = freq(note)
    tone = np.sin(2 * np.pi * f * t) + 0.25 * np.sin(2 * np.pi * 2 * f * t) * np.exp(-t * 3.0)
    # (La cloche sur la 4e harmonique, deux octaves au-dessus : juste avec tous les accords.)
    bell = 0.3 * np.sin(2 * np.pi * 4.0 * f * t) * np.exp(-t * 22.0)
    tremolo = 1.0 + 0.12 * np.sin(2 * np.pi * 4.6 * t)
    release = np.minimum(1.0, (seconds - t) / 0.08)
    return (tone + bell) * tremolo * env(n, 0.004, 1.6) * release * vel


def vibes(note, seconds, vel=1.0):
    """Vibraphone : une lame de métal tapée doucement, qui ondule."""
    n = int((seconds + 0.8) * SR)
    t = np.arange(n) / SR
    f = freq(note)
    tone = np.sin(2 * np.pi * f * t) + 0.18 * np.sin(2 * np.pi * 4.0 * f * t) * np.exp(-t * 9.0)
    tremolo = 1.0 + 0.25 * np.sin(2 * np.pi * 5.5 * t)
    return tone * tremolo * env(n, 0.003, 2.2) * vel


def bass(note, seconds, vel=1.0, punch=False):
    """Contrebasse électrique : ronde, avec un petit claquement au début de la note."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    f = freq(note)
    tone = np.sin(2 * np.pi * f * t) + 0.35 * np.sin(2 * np.pi * 2 * f * t) + 0.12 * np.sin(2 * np.pi * 3 * f * t)
    pluck = 0.4 * np.sin(2 * np.pi * 4 * f * t) * np.exp(-t * 40.0)
    release = np.minimum(1.0, (seconds - t) / 0.03)
    decay = 2.5 if punch else 1.6
    return (tone + pluck) * env(n, 0.006, decay) * release * vel


def brass(notes, seconds, vel=1.0):
    """Accord de cuivres : plusieurs harmoniques, un peu désaccordées, attaque franche."""
    n = int(seconds * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    for k, note in enumerate(notes):
        f = freq(note) * (1.0 + 0.002 * (k - 1.5))
        for h in (1, 2, 3, 4):  # (Pas plus haut : la 5e harmonique ferait des fausses notes.)
            out += np.sin(2 * np.pi * f * h * t) / (h * 1.3)
    swell = np.minimum(1.0, t / 0.03) * np.exp(-t * 5.0)
    release = np.minimum(1.0, (seconds - t) / 0.04)
    return out / len(notes) * swell * release * vel


def kick(vel=1.0):
    n = int(0.35 * SR)
    t = np.arange(n) / SR
    pitch = 48.0 + 70.0 * np.exp(-t * 28.0)
    phase = 2 * np.pi * np.cumsum(pitch) / SR
    return np.sin(phase) * np.exp(-t * 9.0) * vel


def noise_burst(seconds, decay, high=True):
    n = int(seconds * SR)
    t = np.arange(n) / SR
    noise = rng.uniform(-1.0, 1.0, n)
    if high:
        noise = np.diff(noise, prepend=0.0) * 0.6  # Ne garde que les aigus.
    else:
        noise = np.convolve(noise, np.ones(6) / 6.0, mode="same")  # Plus sourd.
    return noise * np.exp(-t * decay)


def snare(vel=1.0, brush=False):
    if brush:
        n = int(0.25 * SR)
        t = np.arange(n) / SR
        swish = noise_burst(0.25, 14.0, high=False) * np.minimum(1.0, t / 0.03)
        return swish * vel
    n = int(0.22 * SR)
    t = np.arange(n) / SR
    body = np.sin(2 * np.pi * 185.0 * t) * np.exp(-t * 30.0) * 0.6
    return (noise_burst(0.22, 20.0, high=False) + body) * vel


def hat(vel=1.0, open_hat=False):
    return noise_burst(0.25 if open_hat else 0.06, 9.0 if open_hat else 60.0) * vel


# --- L'arrangement ----------------------------------------------------------------------

def swing(beat_pos, amount):
    """Le swing : la croche « et » arrive un peu en retard (amount = 0,5 droit, 0,66 swing)."""
    whole = math.floor(beat_pos)
    frac = beat_pos - whole
    if abs(frac - 0.5) < 1e-6:
        return whole + amount
    return beat_pos


def walking_line(bar, intense):
    root, chord = CHORDS[bar % 8]
    nxt = CHORDS[(bar + 1) % 8][0]
    third = chord[0] - 12 if chord[0] - 12 > root else chord[0]
    while third - root > 12:
        third -= 12
    fifth = root + 7
    approach = nxt + (1 if nxt < root else -1)
    if intense:
        return [(0, root), (1, third), (2, fifth), (3, approach)]
    return [(0, root), (2, fifth), (3.5, approach)]


def compose(intense, drums=True):
    bpm = 116.0 if intense else 84.0
    track = Track(bpm, 16)
    beat = track.beat
    sw = 0.6 if intense else 0.66
    for bar in range(16):
        root, chord = CHORDS[bar % 8]
        # Basse.
        line = walking_line(bar, intense)
        for i, (pos, note) in enumerate(line):
            nxt_pos = line[i + 1][0] if i + 1 < len(line) else 4.0
            length = (nxt_pos - pos) * beat * 0.92
            track.add(track.at(bar, swing(pos, sw)), bass(note, length, punch=intense), 0.55)
        # Piano électrique : un accord long, puis une relance swinguée.
        voicing = chord if bar % 2 == 0 else [chord[0], chord[1], chord[2], chord[3] + (2 if chord[3] + 2 < 76 else -1)]
        for note in voicing:
            if intense:
                for pos in (0.5, 1.5, 2.5, 3.5):
                    track.add(track.at(bar, swing(pos, sw)), rhodes(note, beat * 0.4, 0.9), 0.09)
            else:
                track.add(track.at(bar, 0.0), rhodes(note, beat * 1.9), 0.11)
                track.add(track.at(bar, swing(2.5, sw)), rhodes(note, beat * 1.2, 0.7), 0.09)
        # Batterie.
        if not drums:
            pass
        elif intense:
            for pos in (0.0, 1.5, 2.0, 3.5 if bar % 2 else 2.75):
                track.add(track.at(bar, pos), kick(), 0.75)
            for pos in (1.0, 3.0):
                track.add(track.at(bar, pos), snare(), 0.45)
            for k in range(8):
                pos = swing(k * 0.5, sw)
                track.add(track.at(bar, pos), hat(0.9 if k % 2 else 0.6), 0.22)
            if bar % 4 == 3:
                track.add(track.at(bar, 3.5), hat(1.0, open_hat=True), 0.2)
            if bar % 8 == 0:
                track.add(track.at(bar, 0.0), hat(1.0, open_hat=True), 0.35)  # Le « crash »
            # Les cuivres : deux coups par mesure.
            top = sorted(chord)[1:]
            track.add(track.at(bar, swing(0.5, sw)), brass(top, beat * 0.45), 0.22)
            track.add(track.at(bar, 2.0 + (0.5 if bar % 2 else 0.0)), brass(top, beat * 0.7), 0.2)
        else:
            track.add(track.at(bar, 0.0), kick(0.7), 0.5)
            track.add(track.at(bar, 2.5 if bar % 2 else 2.0), kick(0.5), 0.4)
            for pos in (1.0, 3.0):
                track.add(track.at(bar, pos), snare(1.0, brush=True), 0.35)
            # La cymbale ride, au swing : « ting, ting-ga-ting ».
            for pos in (0.0, 1.0, swing(1.5, sw), 2.0, 3.0, swing(3.5, sw)):
                track.add(track.at(bar, pos), hat(0.7 if pos % 1 else 1.0, open_hat=True), 0.07)
        # Le vibraphone : phrase A la première fois, phrase B la seconde.
        phrase = MELODY_A if bar < 8 else MELODY_B
        for (b, pos, dur, note) in phrase:
            if b == bar % 8:
                track.add(track.at(bar, pos), vibes(note, dur * beat), 0.16 if intense else 0.2)
    # Mixage : un peu de chaleur (filtre doux) et pas de saturation.
    # (Filtre « en boucle » : la fin et le début se raccordent sans clic.)
    mix = 0.5 * track.buf + 0.25 * np.roll(track.buf, 1) + 0.25 * np.roll(track.buf, -1)
    mix = np.tanh(mix * 1.1)
    mix *= 0.85 / max(1e-6, np.max(np.abs(mix)))
    return mix


def save_wav(path, data):
    """Écrit un WAV 16 bits mono, avec ses points de boucle (morceau « smpl »)."""
    pcm = (np.clip(data, -1.0, 1.0) * 32767).astype("<i2").tobytes()
    frames = len(data)
    smpl = struct.pack("<9I", 0, 0, int(1e9 / SR), 60, 0, 0, 0, 1, 0)
    smpl += struct.pack("<6I", 0, 0, 0, frames - 1, 0, 0)
    fmt = struct.pack("<HHIIHH", 1, 1, SR, SR * 2, 2, 16)
    body = b"WAVE" + b"fmt " + struct.pack("<I", len(fmt)) + fmt
    body += b"smpl" + struct.pack("<I", len(smpl)) + smpl
    body += b"data" + struct.pack("<I", len(pcm)) + pcm
    with open(path, "wb") as f:
        f.write(b"RIFF" + struct.pack("<I", len(body)) + body)


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    project = argv[0] if argv else os.getcwd()
    folder = os.path.join(project, "assets", "butin_music")
    os.makedirs(folder, exist_ok=True)
    for name, intense in (("calme", False), ("alarme", True)):
        data = compose(intense)
        save_wav(os.path.join(folder, name + ".wav"), data)
        print("MUSIQUE OK :", name, "%.1f s" % (len(data) / SR))


if __name__ == "__main__":
    main()
