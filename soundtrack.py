import pathlib
import re
import sys
import wave

import numpy
from scipy import signal

RATE = 48000
LENGTH = 59.0
TAIL = 9.0
TABLE = 4096
BEAT = 0.5
random = numpy.random.default_rng(11)

# lowest note, then the close voicing that the pads play
CHORDS = {
    "Dm": (38, [57, 62, 65, 69]),
    "Bb": (34, [58, 62, 65, 70]),
    "F": (41, [57, 60, 65, 69]),
    "C": (36, [55, 60, 64, 67]),
    "Gm": (31, [58, 62, 67, 70]),
    "A": (33, [57, 61, 64, 69]),
    "D": (38, [57, 62, 66, 69]),
}
# bells carry a minor third, so on a major chord they ring its third
BELLS = {"Dm": 62, "Bb": 62, "F": 69, "C": 64}
# beat, length in beats and note of the theme over Dm, Bb, F, C
THEME = [
    (0, 1, 74), (1, 1, 81), (2, 0.5, 79), (2.5, 0.5, 77), (3, 1, 76),
    (4, 1.5, 77), (5.5, 0.5, 74), (6, 1, 72), (7, 1, 74),
    (8, 1, 81), (9, 1, 84), (10, 0.5, 81), (10.5, 0.5, 79), (11, 1, 77),
    (12, 1.5, 79), (13.5, 0.5, 76), (14, 1, 72), (15, 1, 76),
]
# seconds at which the flight passes its eight doors
DOORS = [1.375 + 0.375 * index for index in range(8)]
# start, begin of the fade and end of the stretches between which the film falls silent
SECTIONS = ((0.0, 4.46, 4.55), (4.55, 48.75, 48.98), (48.98, LENGTH + TAIL, LENGTH + TAIL))
samples = int((LENGTH + TAIL) * RATE)
buses = {name: numpy.zeros((samples, 2)) for name in ("dry", "pad", "hall", "room")}
kicks = []


def read_cut():
    text = (pathlib.Path(__file__).parent / "src" / "cut.glsl").read_text()
    table = numpy.array(re.findall(r"return vec3\(([-\d.]+), ([-\d.]+), ([-\d.]+)\);", text), dtype=float)
    clocks = numpy.arange(5.0, LENGTH, 0.002)
    places = numpy.searchsorted(table[:, 0], clocks, side="right").clip(1, len(table) - 1)
    before, after = table[places - 1], table[places]
    span = after[:, 0] - before[:, 0]
    part = (clocks - before[:, 0]) / span
    blend = part * part * (3.0 - 2.0 * part)
    moments = before[:, 1] + (after[:, 1] - before[:, 1]) * blend
    moments += part * (1.0 - part) * span * ((1.0 - part) * before[:, 2] - part * after[:, 2])

    return numpy.maximum.accumulate(moments), clocks


FILM, CLOCKS = read_cut()


def at(moment):
    return float(numpy.interp(moment, FILM, CLOCKS))


def clock(duration):
    return numpy.arange(int(duration * RATE)) / RATE


def pitch(note):
    return 440.0 * 2.0 ** ((numpy.asarray(note, dtype=float) - 69.0) / 12.0)


def fade(duration, attack, release):
    time = clock(duration)
    rise = numpy.clip(time / max(attack, 1e-4), 0.0, 1.0)
    fall = numpy.clip((duration - time) / max(release, 1e-4), 0.0, 1.0)

    return numpy.sin(0.5 * numpy.pi * rise) ** 2 * numpy.sin(0.5 * numpy.pi * fall) ** 2


def stereo(sound, pan=0.0):
    if sound.ndim == 2:
        return sound

    angle = 0.25 * numpy.pi * (1.0 + pan)

    return numpy.stack([sound * numpy.cos(angle), sound * numpy.sin(angle)], axis=1) * numpy.sqrt(2.0)


def place(sound, start, gain=1.0, pan=0.0, hall=0.3, room=0.0, bus="dry"):
    sound = stereo(sound, pan) * gain
    begin = int(round(start * RATE))

    if begin < 0:
        sound = sound[-begin:]
        begin = 0

    end = min(begin + len(sound), samples)
    sound = sound[: end - begin]
    buses[bus][begin:end] += sound
    buses["hall"][begin:end] += hall * sound
    buses["room"][begin:end] += room * sound


def table(frequency, weight):
    place_in_period = numpy.arange(TABLE) / TABLE
    count = int(min(20000.0 / frequency, 400))
    harmonics = numpy.arange(1, count + 1)
    amplitudes = weight(harmonics, harmonics * frequency)
    shape = numpy.zeros(TABLE)

    for harmonic, amplitude in zip(harmonics, amplitudes):
        if amplitude > 1e-5:
            shape += amplitude * numpy.sin(2.0 * numpy.pi * harmonic * place_in_period)

    return numpy.append(shape, shape[0])


def read(shape, phase):
    spot = (phase % 1.0) * TABLE
    index = spot.astype(int)
    part = spot - index

    return shape[index] * (1.0 - part) + shape[index + 1] * part


def saw(cutoff, slope=2.0):
    return lambda harmonics, frequencies: 1.0 / harmonics / (1.0 + (frequencies / cutoff) ** slope) ** 1.5


def choir_weight(harmonics, frequencies):
    formants = sum(
        gain * numpy.exp(-(((frequencies - center) / width) ** 2))
        for center, width, gain in ((620.0, 210.0, 1.0), (1080.0, 200.0, 0.5), (2600.0, 420.0, 0.14), (3300.0, 500.0, 0.07))
    )

    return (0.05 + formants) / harmonics**0.6


def organ_weight(harmonics, frequencies):
    drawbars = {1: 0.5, 2: 1.0, 4: 0.7, 6: 0.26, 8: 0.36, 12: 0.1, 16: 0.1, 24: 0.02, 32: 0.02}

    return numpy.array([drawbars.get(int(harmonic), 0.0) for harmonic in harmonics])


def ensemble(notes, duration, weight, attack=0.4, release=0.6, voices=3, spread=0.14, vibrato=0.0, octave=0):
    time = clock(duration)
    result = numpy.zeros((len(time), 2))

    for note in notes:
        for voice in range(voices):
            side = 0.0 if voices == 1 else 2.0 * voice / (voices - 1) - 1.0
            frequency = pitch(note + 12 * octave + spread * side)
            drift = 0.22 * vibrato * numpy.sin(2.0 * numpy.pi * (4.6 + 0.9 * random.random()) * time + 6.28 * random.random())
            drift *= numpy.clip(time / 0.5, 0.0, 1.0)
            phase = frequency * time + drift * frequency / 440.0 + random.random()
            result += stereo(read(table(frequency, weight), phase), 0.75 * side)

    return result * fade(duration, attack, release)[:, None] / numpy.sqrt(len(notes) * voices)


def filtered(sound, kind, *corners, order=2):
    sections = signal.butter(order, numpy.array(corners) if len(corners) > 1 else corners[0], kind, fs=RATE, output="sos")

    return signal.sosfilt(sections, sound, axis=0)


def gust(duration, path, width=0.8, wide=True):
    time = clock(duration)
    centers = 55.0 * 2.0 ** (numpy.arange(17) * 0.5)
    target = numpy.log2(numpy.maximum(path(time / duration), 20.0))
    result = numpy.zeros((len(time), 2))

    for center in centers:
        level = numpy.exp(-0.5 * ((numpy.log2(center) - target) / width) ** 2)

        if level.max() > 0.01:
            noise = random.standard_normal((len(time), 2))
            noise = noise if wide else numpy.repeat(noise[:, :1], 2, axis=1)
            band = filtered(noise, "bandpass", center * 0.84, min(center * 1.19, 22000.0), order=1)
            result += band * level[:, None] * numpy.sqrt(200.0 / center)

    return result


def bell(note, duration, partials, bright=1.0):
    time = clock(duration)
    result = numpy.zeros(len(time))

    for ratio, gain, decay in partials:
        frequency = pitch(note) * ratio

        if frequency < 18000.0:
            result += gain * bright ** numpy.log2(ratio + 1.0) * numpy.sin(2.0 * numpy.pi * frequency * time) * numpy.exp(-time / decay)

    return result * numpy.clip(time / 0.002, 0.0, 1.0) * numpy.clip((duration - time) / 0.05, 0.0, 1.0)


def celesta(note, duration=1.6, bright=1.0):
    return bell(note, duration, ((1.0, 1.0, 0.5), (2.0, 0.22, 0.3), (4.0, 0.3, 0.16), (7.1, 0.06, 0.05)), bright)


def glass(note, duration=3.0, bright=1.0):
    return bell(note, duration, ((1.0, 1.0, 1.1), (1.003, 0.7, 1.3), (2.76, 0.35, 0.45), (5.4, 0.18, 0.2), (8.93, 0.07, 0.09)), bright)


def church(note, duration=7.0):
    partials = (
        (0.5, 0.6, 3.6), (1.0, 1.0, 2.2), (1.2, 0.55, 1.6), (1.5, 0.35, 1.2), (2.0, 0.7, 1.1), (2.67, 0.25, 0.6),
        (3.0, 0.3, 0.7), (4.0, 0.25, 0.4), (5.33, 0.12, 0.25), (6.7, 0.06, 0.14),
    )

    return bell(note, duration, partials)


def pluck(note, duration=2.0, soft=0.5, decay=0.996):
    frequency = float(pitch(note))
    delay = RATE / frequency - 0.5
    whole = int(delay)
    part = delay - whole
    time = clock(duration)
    burst = numpy.zeros(len(time))
    burst[: whole + 1] = random.uniform(-1.0, 1.0, whole + 1)
    burst = filtered(burst, "lowpass", min(frequency * (2.0 + 9.0 * (1.0 - soft)), 16000.0), order=1)
    feedback = numpy.zeros(whole + 3)
    feedback[0] = 1.0
    feedback[whole] -= decay * 0.5 * (1.0 - part)
    feedback[whole + 1] -= decay * 0.5
    feedback[whole + 2] -= decay * 0.5 * part
    string = signal.lfilter([1.0], feedback, burst)
    string /= numpy.abs(string).max() + 1e-9

    return string * numpy.clip((duration - time) / 0.1, 0.0, 1.0)


def drum(start, end, fall, decay, click=0.2, duration=1.2):
    time = clock(duration)
    frequency = end + (start - end) * numpy.exp(-time / fall)
    body = numpy.sin(2.0 * numpy.pi * numpy.cumsum(frequency) / RATE) * numpy.exp(-time / decay)
    snap = filtered(random.standard_normal(len(time)), "bandpass", 900.0, 5000.0) * numpy.exp(-time / 0.012)

    return numpy.tanh(1.5 * body + click * snap) * numpy.clip((duration - time) / 0.05, 0.0, 1.0)


def snap(low, high, decay, duration=0.4):
    time = clock(duration)
    noise = filtered(random.standard_normal(len(time)), "bandpass", low, high)

    return noise * numpy.exp(-time / decay) * numpy.clip(time / 0.0006, 0.0, 1.0)


def glide(start, end, duration, bend=1.0, harmonics=(1.0,)):
    time = clock(duration)
    frequency = start * (end / start) ** ((time / duration) ** bend)
    phase = 2.0 * numpy.pi * numpy.cumsum(frequency) / RATE

    return sum(gain * numpy.sin((index + 1) * phase) for index, gain in enumerate(harmonics))


def boom(start, gain=1.0, depth=36.0, decay=1.1, hall=0.35):
    place(drum(depth * 4.0, depth, 0.05, decay, 0.5, 4.0 * decay), start, 0.75 * gain, hall=hall)
    rumble = gust(2.6, lambda part: 420.0 * numpy.exp(-3.0 * part) + 60.0, 0.9)
    place(rumble * numpy.exp(-clock(2.6) / 0.7)[:, None], start, 0.5 * gain, hall=0.5)


def crash(start, gain=1.0, decay=1.3, center=6000.0):
    sound = gust(4.0 * decay, lambda part: center * numpy.exp(-1.2 * part), 1.1)
    place(sound * numpy.exp(-clock(4.0 * decay) / decay)[:, None], start, 0.7 * gain, hall=0.5)


def swell(end, duration, gain=1.0, low=300.0, high=5000.0):
    release = 0.08
    sound = gust(duration + release, lambda part: low * (high / low) ** (part**1.4), 0.7)
    time = clock(duration + release)
    rise = numpy.minimum(time / duration, 1.0) ** 2.6 * numpy.clip((duration + release - time) / release, 0.0, 1.0)
    place(sound * rise[:, None], end - duration, gain, hall=0.4)


def rush(center, duration, gain=1.0, peak=1800.0, pan=0.0):
    time = clock(duration)
    shape = numpy.exp(-0.5 * ((time / duration - 0.5) / 0.16) ** 2)
    sound = gust(duration, lambda part: peak * numpy.exp(-7.0 * numpy.abs(part - 0.5)) + 160.0, 0.75)
    side = numpy.tanh(4.0 * (time / duration - 0.5)) * pan
    sound[:, 0] *= shape * numpy.sqrt(0.5 * (1.0 - side)) * 1.414
    sound[:, 1] *= shape * numpy.sqrt(0.5 * (1.0 + side)) * 1.414
    place(sound, center - 0.5 * duration, gain, hall=0.35)


def door(start, chord, gain=1.0):
    rush(start, 1.5, 0.5 * gain, 2600.0)
    place(drum(140.0, 41.0, 0.06, 0.5, 0.1), start, 0.5 * gain, hall=0.3)

    for index, note in enumerate(CHORDS[chord][1]):
        place(glass(note + 24, 3.0, 0.7), start + 0.03 * index, 0.05 * gain, 0.5 * (-1) ** index, hall=0.9)


def pads(start, chords, gain, cutoff, bars=1.0, octave=0, weight=None, vibrato=0.35, voices=4, spread=0.16):
    for index, name in enumerate(chords):
        duration = 4.0 * BEAT * bars
        notes = CHORDS[name][1]
        sound = ensemble(notes, duration + 0.9, weight or saw(cutoff), 0.35, 1.0, voices, spread, vibrato, octave)
        place(sound, start + index * duration - 0.1, gain, hall=0.4, bus="pad")


def bass(start, chords, gain, pattern=(0.0,), length=1.9, cutoff=260.0, bars=1.0, octave=0):
    for index, name in enumerate(chords):
        for beat in pattern:
            note = CHORDS[name][0] + 12 * octave
            sound = ensemble([note], length, saw(cutoff), 0.012, 0.12, 2, 0.05)
            place(sound, start + (index * 4.0 * bars + beat) * BEAT, gain, hall=0.06)


def theme(start, voice, gain, transpose=0, bars=(0, 1, 2, 3), order=(0, 1, 2, 3), hall=0.45, delay=0.0, bus="dry"):
    for position, bar in enumerate(order):
        if position not in bars:
            continue

        for beat, length, note in THEME:
            if 4 * bar <= beat < 4 * bar + 4:
                moment = start + (4 * position + beat - 4 * bar) * BEAT
                sound = 1.3 * voice(note + transpose, length * BEAT)
                place(sound, moment, gain, 0.0, hall, bus=bus)

                if delay > 0.0:
                    place(sound, moment + 0.375, gain * delay, -0.6, hall)
                    place(sound, moment + 0.75, gain * delay * delay, 0.6, hall)


def arpeggio(start, chords, voice, gain, step=0.25, shape=(0, 1, 2, 3, 2, 1), octaves=(1,), pan=0.6, rise=None, hall=0.4, bars=1.0):
    count = int(round(4.0 * BEAT * bars / step))

    for index, name in enumerate(chords):
        notes = [note + 12 * octave for octave in octaves for note in CHORDS[name][1]]

        for tick in range(count):
            moment = index * 4.0 * BEAT * bars + tick * step
            note = notes[shape[(index * count + tick) % len(shape)] % len(notes)]
            level = 1.0 if rise is None else rise(moment / (len(chords) * 4.0 * BEAT * bars))
            accent = 1.0 if tick % 4 == 0 else 0.72
            place(voice(note), start + moment, gain * level * accent, pan * numpy.sin(0.9 * tick + index), hall)


def kick(start, gain=1.0):
    kicks.append(start)
    place(drum(170.0, 46.0, 0.03, 0.22, 0.35, 0.7), start, 0.85 * gain, hall=0.03)


def flute(note, duration):
    time = clock(duration + 0.25)
    shake = 1.0 + 0.006 * numpy.sin(2.0 * numpy.pi * 5.0 * time) * numpy.clip(3.0 * time - 0.3, 0.0, 1.0)
    phase = 2.0 * numpy.pi * numpy.cumsum(pitch(note) * shake) / RATE
    tone = numpy.sin(phase) + 0.22 * numpy.sin(2.0 * phase) + 0.07 * numpy.sin(3.0 * phase)
    breath = filtered(random.standard_normal(len(time)), "bandpass", 0.8 * pitch(note), min(2.4 * pitch(note), 15000.0)) * 0.12

    return (tone + breath) * fade(duration + 0.25, 0.05, 0.28)


def lead(note, duration):
    return ensemble([note], duration + 0.25, saw(3600.0), 0.012, 0.25, 3, 0.1, 0.3).mean(axis=1) * 1.6


def violins(note, duration):
    return ensemble([note, note], duration + 0.35, saw(3200.0), 0.09, 0.35, 4, 0.09, 0.75).mean(axis=1) * 1.5


def horns(note, duration):
    return ensemble([note], duration + 0.3, saw(1100.0, 3.0), 0.05, 0.3, 3, 0.05, 0.25).mean(axis=1) * 1.7


def broken_glass():
    boom(0.07, 0.8, 41.0, 0.6)
    crash(0.07, 0.6, 0.8, 9000.0)
    place(snap(1400.0, 14000.0, 0.05), 0.07, 0.7, hall=0.4)

    for index in range(46):
        note = random.choice([81, 84, 86, 89, 93, 96, 98, 101, 105])
        moment = 0.07 + 0.012 * index * random.random() + 0.5 * random.random() ** 3
        place(glass(note, 1.4, 1.0), moment, 0.035 + 0.045 * random.random(), random.uniform(-0.95, 0.95), hall=0.6)

    place(ensemble([26, 38], 1.1, saw(170.0), 0.05, 0.3, 2, 0.04), 0.1, 0.3, hall=0.1, bus="pad")
    place(ensemble(CHORDS["Dm"][1], 1.0, choir_weight, 0.15, 0.3, 4, 0.13, 0.5), 0.15, 0.13, hall=0.7, bus="pad")
    place(glide(523.0, 98.0, 0.75, 0.7, (1.0, 0.3)) * fade(0.75, 0.05, 0.4), 0.1, 0.09, hall=0.6)

    for index, note in enumerate((93, 89, 86, 84, 81)):
        place(glass(note, 1.2, 0.6), 0.3 + 0.125 * index, 0.07, 0.8 * (-1) ** index, hall=0.9)

    swell(1.0, 0.6, 0.5, 300.0, 9000.0)


def flight():
    for index, moment in enumerate(DOORS):
        rush(moment, 0.42, 0.34, 3200.0, 0.8 * (-1) ** index)
        kick(moment - 0.375, 0.85)
        place(snap(7500.0, 15000.0, 0.03), moment - 0.1875, 0.16, 0.3 * (-1) ** index, hall=0.08)

        for voice, note in enumerate((62, 65, 69)):
            step = (0, 3, 5, 7, 8, 10, 12, 15)[index]
            place(ensemble([note + step], 0.3, saw(2200.0 + 250.0 * index), 0.004, 0.16, 3, 0.08), moment - 0.375, 0.12, 0.4 * (voice - 1), hall=0.3)

    for index, note in enumerate((65, 69, 72, 77, 81, 84)):
        place(pluck(note, 0.9, 0.4), 1.0 + 0.05 * index, 0.12, -0.5 + 0.2 * index, hall=0.4)

    splash = gust(0.8, lambda part: 3800.0 * numpy.exp(-2.0 * part) + 300.0, 1.0)
    place(splash * numpy.exp(-clock(0.8) / 0.2)[:, None], 1.4, 0.5, hall=0.4)

    for index, note in enumerate((74, 77, 81, 86, 89, 93)):
        place(celesta(note, 1.0), 1.75 + 0.055 * index, 0.13, -0.6 + 0.24 * index, hall=0.5)

    place(church(62, 3.0), 2.125, 0.3, hall=0.6)

    for index in range(4):
        place(snap(2600.0 - 800.0 * (index % 2), 7000.0, 0.011), 2.5 + 0.094 * index, 0.5, 0.5 * (-1) ** index, hall=0.12, room=0.4)

    place(bell(74, 0.9, ((1.0, 1.0, 0.3), (2.4, 0.7, 0.14), (3.9, 0.4, 0.08))), 2.5, 0.2, hall=0.35)
    place(snap(500.0, 6500.0, 0.09) + 0.5 * drum(260.0, 180.0, 0.02, 0.07, 0.0, 0.4), 2.875, 0.5, hall=0.35, room=0.3)

    for index, note in enumerate((74, 81, 86)):
        place(lead(note, 0.09), 2.875 + 0.094 * index, 0.11, 0.3 * (index - 1), hall=0.3)

    place(drum(66.0, 44.0, 0.09, 0.3, 0.0, 0.8), 3.25, 0.7, hall=0.2)

    for index in range(9):
        low = random.uniform(300.0, 900.0)
        bubble = glide(low, 1.9 * low, 0.07, 0.7) * fade(0.07, 0.006, 0.03)
        place(bubble, 3.25 + 0.3 * random.random(), 0.08, random.uniform(-0.9, 0.9), hall=0.35)

    for index, note in enumerate((88, 91, 96, 100, 103)):
        place(glass(note, 1.6, 1.0), 3.625 + 0.03 * index, 0.1, -0.8 + 0.4 * index, hall=0.8)

    swell(4.0, 1.4, 0.45, 300.0, 9000.0)
    boom(4.0, 0.8, 34.0, 0.5)
    place(glide(392.0, 30.0, 0.6, 1.5, (1.0, 0.4, 0.2)) * fade(0.6, 0.06, 0.12), 3.95, 0.3, hall=0.3)
    swell(4.52, 0.5, 0.6, 200.0, 5000.0)


def falling_drop():
    place(glide(1500.0, 620.0, 0.44, 0.8) * fade(0.44, 0.03, 0.04), 4.56, 0.018, hall=0.5)


def mirror_hall():
    pads(5.0, ["Dm"], 0.1, 900.0)
    place(ensemble([26, 38], 2.4, saw(160.0), 0.05, 0.6, 2, 0.04), 5.0, 0.3, hall=0.1, bus="pad")
    boom(5.0, 1.0)
    crash(5.0, 0.4, 0.9, 8000.0)

    for index in range(22):
        note = random.choice([74, 77, 81, 84, 86, 89, 93, 96, 98])
        moment = 5.0 + 0.02 * index + 0.55 * random.random() ** 2
        place(glass(note, 2.6, 0.9), moment, 0.05 + 0.03 * random.random(), random.uniform(-0.9, 0.9), hall=0.8)

    for index, note in enumerate((62, 65, 69, 74, 77, 81, 86, 89, 93, 98)):
        place(glass(note, 1.6, 0.6)[::-1][int(0.5 * RATE):], 5.6 + 0.07 * index, 0.05, 0.7 * (-1) ** index, hall=0.7)

    place(glide(180.0, 520.0, 0.4, 0.7) * fade(0.4, 0.05, 0.25), at(2.9), 0.08, hall=0.6)
    swell(7.0, 0.9, 0.5, 200.0, 4200.0)
    boom(7.0, 0.7, 41.0, 0.7)
    pads(7.0, ["Bb", "C"], 0.13, 1600.0, bars=0.5)
    bass(7.0, ["Bb", "C"], 0.3, [0.5 * index for index in range(4)], 0.24, 420.0, 0.5)
    voice = lambda note: pluck(note, 1.2, 0.4)
    arpeggio(7.0, ["Bb", "C"], voice, 0.14, 0.125, (0, 2, 1, 3, 2, 4, 3, 5), (1, 2), rise=lambda part: 0.5 + 0.5 * part, bars=0.5)

    for index in range(4):
        kick(7.0 + 0.5 * index, 0.75)
        place(snap(7500.0, 15000.0, 0.03), 7.25 + 0.5 * index, 0.18, 0.25, hall=0.06)

    for index in range(9):
        rush(at(4.65 + 0.25 * index), 0.3, 0.2, 2600.0, 0.9 * (-1) ** index)

    swell(9.0, 1.2, 0.5, 300.0, 7000.0)


def golden_meadow():
    chords = ["F", "C"]
    door(9.0, "F")
    pads(9.0, chords, 0.15, 1300.0)
    pads(9.0, chords, 0.05, 2600.0, octave=1)
    bass(9.0, chords, 0.26, (0.0, 2.0), 0.95, 240.0)
    arpeggio(9.0, chords, lambda note: pluck(note, 2.2, 0.55), 0.17, 0.25, (0, 1, 2, 3, 4, 3, 2, 1), (0, 1))
    theme(9.0, flute, 0.1, 0, (0, 1), (2, 3), 0.6)
    breeze = gust(4.0, lambda part: 900.0 + 500.0 * numpy.sin(5.0 * part) + 300.0 * numpy.sin(12.0 * part), 0.7)
    place(breeze * (0.6 + 0.4 * numpy.sin(1.7 * clock(4.0)))[:, None] * fade(4.0, 0.5, 0.6)[:, None], 9.0, 0.05, hall=0.2)

    for moment in (9.4, 9.55, 10.2, 11.3, 11.45, 12.1):
        chirp = glide(3300.0 + 900.0 * random.random(), 4700.0, 0.07, 1.0) * fade(0.07, 0.01, 0.04)
        place(chirp, moment, 0.018, random.uniform(-0.9, 0.9), hall=0.7)

    for index, note in enumerate((76, 79, 84, 88, 91, 96, 100)):
        place(glass(note, 2.0, 0.7), at(10.0) + 0.03 * index, 0.08, -0.9 + 0.3 * index, hall=0.7)

    for hop in range(3):
        for index, phase in enumerate((0.1, 0.47, 0.85, 0.22, 0.6, 0.97, 0.35)):
            drop = glide(420.0 + 70.0 * index, 1150.0 + 150.0 * index, 0.07, 0.6) * fade(0.07, 0.004, 0.05)
            place(drop, at(10.0 + 0.5 * (hop + 1.0 - phase)), 0.06, -0.8 + 0.27 * index, hall=0.5)

    for index, note in enumerate((52, 55, 60, 64, 67, 72, 76, 79, 84, 88)):
        place(pluck(note, 1.8, 0.4), 11.0 + 0.05 * index, 0.12, -0.5 + 0.1 * index, hall=0.6)

    for index, note in enumerate((86, 82, 77, 74, 70)):
        place(celesta(note + 12), at(14.7) + 0.05 * index, 0.05, 0.3, hall=0.7)


def storm_ocean():
    chords = ["Dm", "Bb"]
    swell(13.0, 1.2, 0.5, 200.0, 3000.0)
    door(13.0, "Dm")
    pads(13.0, chords, 0.15, 900.0)
    pads(17.0, ["Gm", "A"], 0.15, 1100.0, bars=0.5)
    bass(13.0, chords, 0.24, (0.0, 2.0), 0.98, 200.0)
    bass(17.0, ["Gm", "A"], 0.24, (0.0,), 0.98, 200.0, 0.5)
    time = clock(6.0)
    surge = 0.28 + 0.72 * numpy.exp(-0.5 * ((time - 3.2) / 0.9) ** 2)
    sea = gust(6.0, lambda part: 260.0 + 900.0 * numpy.exp(-0.5 * ((part - 0.54) / 0.15) ** 2) + 90.0 * numpy.sin(12.0 * part), 1.1)
    place(sea * (surge * fade(6.0, 0.4, 0.6))[:, None], 13.0, 0.2, hall=0.25)

    for index, name in enumerate(["Dm", "Bb", "Gm"]):
        root = CHORDS[name][0] + 12
        fifth = CHORDS[name][1][0]

        for tick, note in enumerate((root, root, fifth, root, root + 12, root, fifth, root)):
            note = note + 2 if index == 2 and tick > 3 else note
            sound = ensemble([note, note + 12], 0.24, saw(1500.0), 0.008, 0.12, 3, 0.07)
            place(sound, 13.0 + 2.0 * index + 0.25 * tick, 0.17 * (0.6 + 0.2 * index) * (1.0 if tick % 4 == 0 else 0.7), hall=0.25)

    for beat in (0.0, 1.5, 3.0, 4.0, 5.5, 6.5, 7.0, 7.5):
        place(drum(150.0, 62.0, 0.04, 0.4, 0.3, 1.4), 13.0 + 0.5 * beat, 0.42, 0.3 * numpy.sin(beat), hall=0.35)

    for moment, level in ((17.1, 0.5), (18.0, 0.8)):
        splash = gust(1.4, lambda part: 3800.0 * numpy.exp(-2.0 * part) + 300.0, 1.0)
        place(splash * numpy.exp(-clock(1.4) / 0.28)[:, None], at(moment), 0.55 * level, hall=0.4)
        place(glide(700.0, 160.0, 0.3, 0.6) * fade(0.3, 0.01, 0.2), at(moment), 0.12 * level, hall=0.5)

    for index, note in enumerate((74, 77, 81, 84, 89)):
        place(glass(note, 2.6, 0.8), at(18.55) + 0.09 * index, 0.09, -0.6 + 0.3 * index, hall=0.8)

    theme(13.0, horns, 0.12, -12, (0, 1), (0, 1), 0.5)
    swell(17.0, 1.5, 0.7, 250.0, 6000.0)
    boom(17.0, 1.0, 38.0, 1.0)
    crash(17.0, 0.6, 1.0, 5000.0)
    crack = gust(2.2, lambda part: 2600.0 * numpy.exp(-6.0 * part) + 110.0, 0.9)
    jolts = numpy.exp(-clock(2.2) / 0.6) * (0.55 + 0.45 * numpy.abs(numpy.sin(19.0 * clock(2.2) ** 0.8)))
    place(crack * jolts[:, None], at(21.5), 0.5, 0.3, hall=0.5)
    place(ensemble([69, 73, 76, 81], 1.1, choir_weight, 0.3, 0.4, 4, 0.14, 0.6), 18.0, 0.12, hall=0.6, bus="pad")


def starry_night():
    chords = ["Dm", "Bb"]
    door(19.0, "Dm")
    pads(19.0, chords, 0.14, 1700.0)
    pads(19.0, chords, 0.05, 3200.0, octave=1, vibrato=0.8)
    bass(19.0, chords, 0.22, (0.0, 1.5, 3.0), 0.7, 260.0)
    wheel = (0, 1, 2, 3, 4, 5, 6, 7, 6, 5, 4, 3, 2, 1)
    arpeggio(19.0, chords, lambda note: celesta(note, 1.2), 0.075, 0.125, wheel, (1, 2), 0.95, lambda part: 0.55 + 0.45 * part, 0.5)
    arpeggio(19.0, chords, lambda note: pluck(note, 1.4, 0.6), 0.1, 0.25, (0, 2, 1, 3), (0, 1), 0.4)
    theme(19.0, violins, 0.12, 0, (0, 1), (0, 1), 0.55)
    swell(21.0, 1.0, 0.4, 500.0, 8000.0)
    crash(21.0, 0.3, 1.1, 7500.0)
    place(ensemble([65, 70, 74, 77, 82], 2.1, choir_weight, 0.2, 0.7, 4, 0.13, 0.6), 21.0, 0.14, hall=0.6, bus="pad")

    for index in range(3):
        spiral = gust(1.6, lambda part: 900.0 + 1500.0 * part, 0.4)
        turn = numpy.sin(2.0 * numpy.pi * (0.625 * clock(1.6) + 0.25 * index))
        spiral[:, 0] *= 0.5 - 0.5 * turn
        spiral[:, 1] *= 0.5 + 0.5 * turn
        place(spiral * fade(1.6, 0.6, 0.6)[:, None], 19.3 + 1.1 * index, 0.05, hall=0.3)

    for index, note in enumerate((74, 76, 77, 79, 81, 84, 86, 88)):
        place(celesta(note, 1.8), 22.0 + 0.125 * index, 0.12, -0.8 + 0.21 * index, hall=0.6)


def cathedral():
    door(23.0, "F")
    place(church(65), 23.0, 0.3, hall=0.7)
    pads(23.0, ["F", "C"], 0.11, 1000.0, weight=organ_weight, vibrato=0.06, voices=2, spread=0.05)
    pads(23.0, ["F", "C"], 0.13, 1000.0, weight=choir_weight, vibrato=0.6)

    for start, note in ((23.0, 41), (25.0, 36), (27.0, 34), (28.0, 33)):
        length = 1.2 if start > 26.0 else 2.2
        place(ensemble([note - 12, note], length, organ_weight, 0.08, 0.3, 2, 0.03), start, 0.26, hall=0.25)

    for index in range(26):
        moment = at(32.75 + 0.8 * (index / 26.0) ** 0.8)
        place(glass(random.choice([84, 89, 93, 96, 101]), 0.8, 1.0), moment, 0.035, random.uniform(-0.8, 0.8), hall=0.7)

    swell(at(34.0), 0.9, 0.35, 900.0, 9000.0)
    crash(at(34.0), 0.25, 0.8, 9000.0)

    for index, note in enumerate((77, 81, 84, 89, 93, 96, 101)):
        place(glass(note, 3.4, 0.9), at(34.0) + 0.055 * index, 0.11, -0.9 + 0.3 * index, hall=0.8)

    boom(at(35.9), 0.7, 43.0, 0.9)
    crash(at(35.9), 0.4, 1.5, 6000.0)
    place(church(67), at(36.0), 0.28, hall=0.7)
    pads(27.0, ["Bb", "A"], 0.11, 1000.0, bars=0.5, weight=organ_weight, vibrato=0.06, voices=2, spread=0.05)
    pads(27.0, ["Bb", "A"], 0.12, 1000.0, bars=0.5, weight=choir_weight, vibrato=0.7, octave=1)
    theme(23.0, lambda note, duration: ensemble([note], duration + 0.2, organ_weight, 0.02, 0.2, 2, 0.03).mean(axis=1) * 1.4, 0.11, 0, (0, 1), (2, 3))

    for index in range(12):
        note = 74 + (0, 2, 3, 5, 7, 9, 10, 12, 14, 15, 17, 19)[index]
        place(glass(note, 1.4, 0.8), at(38.45) + 0.035 * index, 0.07, 0.8 * (-1) ** index, hall=0.6)

    place(church(76, 5.0), 28.5, 0.16, hall=0.7)


def golden_clockwork():
    chords = ["Dm", "Bb"]
    door(29.0, "Dm")

    for index in range(16):
        tick = 29.0 + 0.25 * index
        high = index % 2 == 0
        place(snap(2600.0 if high else 1700.0, 7000.0 if high else 4200.0, 0.011), tick, 0.4 if high else 0.26, 0.5 if high else -0.5, hall=0.12, room=0.4)
        place(bell(86 if high else 81, 0.12, ((1.0, 1.0, 0.02), (2.7, 0.6, 0.012), (6.1, 0.3, 0.006))), tick, 0.12, 0.5 if high else -0.5, hall=0.15)

    for index in range(8):
        clunk = drum(120.0, 78.0, 0.02, 0.09, 0.9, 0.4) + 0.3 * bell(38 + 7 * (index % 2), 0.4, ((1.0, 1.0, 0.16), (2.4, 0.7, 0.1), (3.9, 0.4, 0.06)))
        place(clunk, 29.0 + 0.5 * index, 0.3 if index % 4 == 0 else 0.2, hall=0.2, room=0.4)

    pads(29.0, chords, 0.08, 1100.0)
    bass(29.0, chords, 0.3, (0.0, 2.0), 0.4, 340.0)
    arpeggio(29.0, chords, lambda note: pluck(note, 0.45, 0.35, 0.985), 0.2, 0.25, (0, 2, 3, 2, 1, 3, 2, 3), (0, 1), 0.5, hall=0.25)
    theme(29.0, lambda note, duration: celesta(note + 12, 1.4), 0.13, 0, (0, 1), (0, 1), 0.4)
    theme(29.0, lambda note, duration: pluck(note, 0.5, 0.3, 0.985), 0.16, 0, (0, 1), (0, 1), 0.25)
    place(gust(0.6, lambda part: 2500.0 + 5000.0 * part, 0.4) * fade(0.6, 0.2, 0.3)[:, None], at(40.9), 0.12, hall=0.4)

    for index, moment in enumerate((41.5, 42.0, 42.5)):
        for click in range(4):
            place(snap(2000.0, 6000.0, 0.006), at(moment) + 0.022 * click, 0.22, 0.2 * index, hall=0.2, room=0.4)

        place(bell(69 + 5 * index, 1.4, ((1.0, 1.0, 0.4), (2.76, 0.5, 0.2), (5.4, 0.3, 0.1))), at(moment), 0.14, hall=0.4)

    swell(30.5, 0.6, 0.3, 400.0, 6000.0)
    boom(30.5, 0.7, 41.0, 0.8)
    place(church(62), 30.5, 0.3, hall=0.6)
    place(church(74, 5.0), 30.5, 0.14, hall=0.6)

    for index, note in enumerate((62, 65, 70, 74)):
        place(bell(note, 0.9, ((1.0, 1.0, 0.3), (2.4, 0.7, 0.14), (3.9, 0.4, 0.08))), 32.0 + 0.25 * index, 0.2, -0.4 + 0.27 * index, hall=0.35)
        place(snap(1500.0, 5000.0, 0.02), 32.0 + 0.25 * index, 0.3, hall=0.2, room=0.4)

    swell(33.0, 0.9, 0.4, 300.0, 5000.0)


def neon_city():
    chords = ["F", "C"]
    door(33.0, "F")
    time = clock(4.0)
    speed = numpy.clip((time - 0.3) / 1.0, 0.0, 1.0) * numpy.clip((3.7 - time) / 0.5, 0.0, 1.0)
    wind = gust(4.0, lambda part: 350.0 + 1500.0 * numpy.clip((4.0 * part - 0.3) / 1.5, 0.0, 1.0) + 160.0 * numpy.sin(16.0 * part), 0.8)
    place(wind * (0.15 + 0.85 * speed)[:, None], 33.0, 0.13, hall=0.15)
    place(glide(520.0, 95.0, 1.0, 0.8, (1.0, 0.3, 0.1)) * fade(1.0, 0.2, 0.5), 33.2, 0.08, hall=0.6)
    pads(33.0, chords, 0.13, 2400.0, vibrato=0.2)

    for index, name in enumerate(chords):
        root = CHORDS[name][0]

        for tick in range(16):
            moment = 33.0 + 2.0 * index + 0.125 * tick
            bite = 600.0 + 2200.0 * numpy.exp(-0.5 * ((moment - 35.2) / 0.9) ** 2)
            sound = ensemble([root + 12 if tick % 4 == 3 else root], 0.13, saw(bite), 0.004, 0.05, 2, 0.08)
            place(sound, moment, 0.3 if tick % 4 else 0.2, hall=0.03)

    for index in range(7):
        moment = 33.5 + 0.5 * index
        kick(moment, 0.95)
        place(snap(7500.0, 15000.0, 0.03), moment + 0.25, 0.22, 0.25, hall=0.05)

        if index % 2 == 0:
            place(snap(500.0, 6500.0, 0.09) + 0.5 * drum(260.0, 180.0, 0.02, 0.07, 0.0, 0.4), moment, 0.45, hall=0.35, room=0.3)

    for tick in range(28):
        if tick % 2 == 1:
            place(snap(8500.0, 16000.0, 0.012), 33.5 + 0.125 * tick, 0.1, -0.4, hall=0.04)

    synth = lambda note: ensemble([note], 0.3, saw(2800.0), 0.004, 0.22, 2, 0.08).mean(axis=1)
    arpeggio(33.0, chords, synth, 0.12, 0.125, (0, 2, 4, 5, 7, 5, 4, 2), (1, 2), 0.7, lambda part: 0.4 + 0.6 * min(2.0 * part, 1.0), 0.3)
    theme(33.0, lead, 0.12, 0, (0, 1), (2, 3), 0.35, 0.4)

    for index, note in enumerate((72, 77, 81, 84, 89, 93)):
        place(glass(note, 1.6, 0.9), 34.0 + 0.03 * index, 0.09, -0.8 + 0.3 * index, hall=0.6)

    for moment in (51.0, 52.0, 53.0):
        rush(at(moment), 0.6, 0.42, 3000.0, 0.5)

    crash(34.0, 0.25, 0.8, 8000.0)
    crash(35.0, 0.4, 1.2, 7500.0)

    for index, note in enumerate((67, 72, 79)):
        place(glide(float(pitch(note - 5)), float(pitch(note)), 0.12, 0.6) * fade(0.12, 0.005, 0.08), 36.0 + 0.25 * index, 0.16, hall=0.6)

    swell(37.0, 1.4, 0.6, 250.0, 7000.0)


def deep_sea():
    chords = ["Bb", "Gm"]
    boom(37.0, 1.0, 35.0, 1.2)
    plunge = gust(2.0, lambda part: 2600.0 * numpy.exp(-4.0 * part) + 180.0, 1.0)
    place(plunge * numpy.exp(-clock(2.0) / 0.45)[:, None], 37.0, 0.7, hall=0.3)

    for index in range(34):
        low = random.uniform(260.0, 900.0)
        length = 0.05 + 0.05 * random.random()
        bubble = glide(low, low * random.uniform(1.5, 2.3), length, 0.7) * fade(length, 0.006, 0.03)
        place(bubble, 37.03 + 1.8 * random.random() ** 2.0, random.uniform(0.02, 0.07), random.uniform(-0.9, 0.9), hall=0.35)

    pads(37.0, chords, 0.17, 700.0, vibrato=0.5)
    pads(37.0, chords, 0.08, 700.0, weight=choir_weight, octave=1, vibrato=0.8)

    for index, name in enumerate(chords):
        place(ensemble([CHORDS[name][0]], 2.3, saw(120.0), 0.3, 0.5, 2, 0.04), 37.0 + 2.0 * index, 0.4, hall=0.1, bus="pad")

    for index in range(5):
        place(drum(66.0, 44.0, 0.09, 0.2, 0.0, 0.8), 38.0 + 0.5 * index, 0.3, hall=0.2)

    for index, (moment, note) in enumerate(((37.5, 86), (38.0, 89), (38.75, 94), (39.5, 91), (40.25, 94), (40.75, 98))):
        place(glass(note, 3.0, 0.45), moment, 0.09, 0.6 * (-1) ** index, hall=1.0)

    for moment, low, high, length, level in ((38.1, 130.0, 210.0, 1.4, 0.1), (39.7, 220.0, 118.0, 1.2, 0.15)):
        song = glide(low, high, length, 1.7, (1.0, 0.5, 0.25, 0.12)) * (1.0 + 0.12 * numpy.sin(2.0 * numpy.pi * 5.0 * clock(length)))
        place(song * fade(length, 0.35, 0.5), moment, level, -0.3, hall=1.0)

    swell(40.0, 1.1, 0.25, 200.0, 1600.0)
    place(ensemble([58, 62, 67, 70, 74, 79], 1.6, choir_weight, 0.2, 0.9, 4, 0.14, 0.6), 40.0, 0.2, hall=0.7, bus="pad")

    for index, note in enumerate((79, 82, 86, 91, 94, 98, 94, 91)):
        place(glass(note, 2.2, 0.5), 39.75 + 0.125 * index, 0.06, numpy.sin(1.4 * index), hall=0.9)

    swell(41.0, 0.8, 0.3, 300.0, 6000.0)


def northern_lights():
    chords = ["F", "Dm"]
    door(41.0, "F")
    pads(41.0, chords, 0.1, 3000.0, octave=1, vibrato=0.5)
    pads(41.0, chords, 0.1, 900.0)
    place(ensemble([29, 41], 2.2, saw(150.0), 0.3, 0.5, 2, 0.04), 41.0, 0.24, hall=0.1, bus="pad")
    frost = gust(4.0, lambda part: 5200.0 + 2200.0 * numpy.sin(7.0 * part), 0.35)
    place(frost * fade(4.0, 0.5, 0.5)[:, None], 41.0, 0.05, hall=0.3)
    place(drum(210.0, 58.0, 0.03, 0.3, 1.0, 1.0), at(65.0), 0.6, hall=0.5)

    for index in range(13):
        moment = at(65.0) + 0.5 * (index / 13.0) ** 1.6
        place(snap(1800.0 + 250.0 * index, 9000.0, 0.012 + 0.01 * random.random()), moment, 0.34 * numpy.exp(-0.12 * index), random.uniform(-0.9, 0.9), hall=0.6)

    whine = glide(2400.0, 700.0, 0.5, 0.5) * numpy.exp(-clock(0.5) / 0.12)
    place(whine, at(65.02), 0.05, 0.4, hall=1.0)

    for index, note in enumerate((77, 84, 89, 93, 96, 101)):
        place(glass(note, 3.2, 1.0), at(66.0) + 0.012 * index, 0.1, -0.8 + 0.32 * index, hall=0.8)

    arpeggio(41.0, chords, lambda note: glass(note, 1.6, 0.6), 0.045, 0.25, (0, 2, 1, 3, 2, 5, 4, 6), (1, 2), 0.9, hall=0.8)
    theme(41.0, lambda note, duration: glass(note + 12, 2.0, 0.7), 0.09, 0, (0,), (2, 0), 0.9)
    swell(43.0, 1.5, 0.6, 300.0, 9000.0)
    boom(43.0, 0.8, 37.0, 1.2)
    crash(43.0, 0.5, 1.6, 8000.0)
    pads(43.0, ["Dm"], 0.17, 1000.0, weight=choir_weight, octave=1, vibrato=0.8)
    pads(43.0, ["Dm"], 0.12, 2600.0, vibrato=0.5)
    theme(41.0, violins, 0.12, 0, (1,), (2, 0), 0.6)

    for index, note in enumerate((86, 89, 93, 98)):
        place(glass(note, 2.4, 0.8), 44.0 + 0.25 * index, 0.09, 0.5 * (-1) ** index, hall=0.8)


def black_hole():
    door(45.0, "Bb", 0.7)
    time = clock(4.0)
    place(ensemble([22, 34], 2.1, saw(170.0), 0.5, 0.3, 3, 0.05), 45.0, 0.42, hall=0.1, bus="pad")
    place(ensemble([21, 33], 2.0, saw(170.0), 0.2, 0.2, 3, 0.05), 47.0, 0.42, hall=0.1, bus="pad")

    for index in range(15):
        moment = 45.25 + 0.25 * index
        name = "Bb" if moment < 47.0 else "A"
        level = 0.35 + 0.65 * index / 15.0
        notes = [CHORDS[name][1][index % 4] + 12, CHORDS[name][1][(index + 2) % 4]]
        place(ensemble(notes, 0.42, organ_weight, 0.02, 0.3, 2, 0.04), moment, 0.24 * level, 0.3 * (-1) ** index, hall=0.55)

    pads(45.0, ["Bb"], 0.11, 1200.0, weight=organ_weight, vibrato=0.05, voices=2, spread=0.05)
    place(ensemble(CHORDS["A"][1], 1.9, organ_weight, 0.1, 0.3, 2, 0.05), 47.0, 0.17, hall=0.5, bus="pad")

    for index, note in enumerate((86, 82, 81, 77, 74, 70, 69, 64)):
        sound = glide(float(pitch(note)), float(pitch(note)) * 0.62, 0.8, 2.2, (1.0, 0.3, 0.12)) * numpy.exp(-clock(0.8) / 0.32)
        place(sound * numpy.clip(clock(0.8) / 0.004, 0.0, 1.0), 45.5 + 0.4 * index, 0.1, 0.7 * numpy.sin(1.9 * index), hall=0.8)

    fire = gust(4.0, lambda part: 180.0 + 700.0 * numpy.exp(-0.5 * ((part - 0.55) / 0.15) ** 2), 0.9)
    place(fire * numpy.exp(-0.5 * ((time - 2.2) / 0.9) ** 2)[:, None], 45.0, 0.4, hall=0.25)
    swell(47.0, 1.5, 0.4, 150.0, 3000.0)
    boom(47.0, 0.9, 33.0, 1.2)

    for index in range(5):
        fall = glide(880.0 / 2.0**index, 440.0 / 2.0**index, 3.4, 1.0)
        window = numpy.exp(-0.5 * ((numpy.linspace(index, index + 1.0, len(fall)) - 2.5) / 1.1) ** 2)
        place(fall * window * numpy.clip(clock(3.4) / 1.2, 0.0, 1.0) * numpy.clip((3.4 - clock(3.4)) / 0.2, 0.0, 1.0), 45.5, 0.09, hall=0.4)

    place(glide(330.0, 41.0, 1.0, 1.4, (1.0, 0.2)) * fade(1.0, 0.3, 0.25), 47.9, 0.22, hall=0.3)


def ring_of_worlds():
    for beat in (49.0, 49.5):
        place(drum(82.0, 44.0, 0.05, 0.16, 0.0, 0.7), beat, 0.7, hall=0.12)
        place(drum(74.0, 40.0, 0.05, 0.14, 0.0, 0.7), beat + 0.2, 0.45, hall=0.12)

    place(glass(62, 4.0, 0.7), 49.1, 0.2, hall=0.9)
    place(ensemble([62], 2.0, choir_weight, 0.3, 0.8, 4, 0.12, 0.5), 49.1, 0.16, hall=0.7, bus="pad")

    for moment, notes, chord in ((at(82.0), (62, 70), "Bb"), (at(83.0), (62, 65, 70, 74), "Bb"), (51.0, (62, 65, 69, 74, 77, 81), "Dm")):
        place(drum(120.0, 45.0, 0.05, 0.4, 0.2, 1.4), moment, 0.6, hall=0.3)
        place(ensemble(CHORDS[chord][1], 1.1, choir_weight, 0.06, 0.6, 4, 0.13, 0.5), moment, 0.15, hall=0.6, bus="pad")

        for index, note in enumerate(notes):
            place(glass(note + 12, 3.0, 0.8), moment + 0.03 * index, 0.1, -0.8 + 1.6 * index / max(len(notes) - 1, 1), hall=0.8)

    pads(51.0, ["Dm"], 0.12, 1600.0)
    theme(51.0, violins, 0.13, 0, (0,), (0,), 0.55)
    theme(51.0, lambda note, duration: celesta(note + 12, 1.6), 0.08, 0, (0,), (0,), 0.6)
    arpeggio(51.0, ["Dm"], lambda note: celesta(note, 1.1), 0.07, 0.125, (0, 1, 2, 3, 4, 5, 6, 7), (1, 2), 0.9, lambda part: 0.4 + 0.6 * part, 0.5)

    for index in range(8):
        place(drum(150.0, 60.0, 0.04, 0.25, 0.3, 0.8), 52.0 + 0.125 * index, 0.16 + 0.05 * index, hall=0.25)

    swell(53.0, 1.8, 0.75, 250.0, 9000.0)


def galaxy():
    boom(53.0, 1.0, 37.0, 1.1)
    crash(53.0, 0.6, 1.8, 7000.0)
    chords = ["Bb", "F"]
    pads(53.0, chords, 0.15, 2600.0)
    pads(53.0, chords, 0.14, 1000.0, weight=choir_weight, octave=1, vibrato=0.7)
    pads(53.0, chords, 0.07, 1000.0, weight=organ_weight, vibrato=0.05, voices=2, spread=0.05)
    theme(53.0, violins, 0.16, 0, (0, 1), (1, 2), 0.5)
    theme(53.0, violins, 0.08, 12, (0, 1), (1, 2), 0.6)
    theme(53.0, horns, 0.13, -12, (0, 1), (1, 2), 0.4)
    theme(53.0, lambda note, duration: celesta(note + 12, 1.6), 0.09, 0, (0, 1), (1, 2), 0.6, 0.35)
    arpeggio(53.0, chords, lambda note: pluck(note, 1.2, 0.35), 0.13, 0.125, (0, 2, 4, 5, 7, 5, 4, 2), (0, 1), 0.7)
    bass(53.0, chords, 0.3, [0.5 * index for index in range(8)], 0.24, 420.0)

    for index in range(8):
        kick(53.0 + 0.5 * index, 0.9)

        if index % 2 == 1:
            place(snap(500.0, 6500.0, 0.1) + 0.5 * drum(240.0, 170.0, 0.02, 0.08, 0.0, 0.4), 53.0 + 0.5 * index, 0.4, hall=0.4, room=0.3)

        place(snap(8000.0, 15000.0, 0.025), 53.25 + 0.5 * index, 0.16, 0.3, hall=0.06)

    for index, chord in enumerate(chords):
        place(church(BELLS[chord]), 53.0 + 2.0 * index, 0.14, hall=0.6)

    swell(57.0, 1.6, 0.8, 200.0, 9000.0)


def supernova():
    boom(57.0, 1.3, 32.0, 1.3)
    crash(57.0, 0.7, 1.6, 6500.0)
    place(ensemble([48, 55, 60, 64, 72], 1.3, choir_weight, 0.04, 0.6, 4, 0.13, 0.5), 57.0, 0.2, hall=0.8, bus="pad")
    place(ensemble([57, 61, 64, 69, 73, 76], 1.1, saw(2600.0), 0.5, 0.06, 3, 0.14, 0.4), 58.0, 0.13, hall=0.4, bus="pad")
    place(ensemble([24, 36, 48], 1.2, saw(260.0), 0.03, 0.3, 3, 0.05), 57.0, 0.3, hall=0.15, bus="pad")
    place(ensemble([33, 45], 1.0, saw(260.0), 0.1, 0.05, 3, 0.05), 58.0, 0.3, hall=0.15, bus="pad")

    for index, note in enumerate((72, 79, 84, 88)):
        place(glass(note, 3.0, 0.7), 57.0 + 0.25 * index, 0.1, -0.6 + 0.4 * index, hall=1.0)

    for index in range(34):
        note = random.choice([81, 85, 88, 93, 97, 100, 105])
        reverse = glass(note, 1.2, 1.0)[::-1]
        place(reverse, 57.75 - 0.35 * random.random() ** 2, 0.02 + 0.03 * random.random(), random.uniform(-0.95, 0.95), hall=0.3)

    swell(58.93, 1.3, 1.0, 250.0, 9000.0)
    place(snap(2500.0, 12000.0, 0.02), 58.9, 0.35, hall=0.2)


def space(duration, brightness, early=0.0):
    time = clock(duration * 1.3)
    result = numpy.zeros((len(time), 2))
    edges = (60.0, 250.0, 800.0, 2400.0, 6000.0, 14000.0)

    for index in range(len(edges) - 1):
        noise = filtered(random.standard_normal((len(time), 2)), "bandpass", edges[index], edges[index + 1])
        decay = duration * (1.0 - (1.0 - brightness) * index / (len(edges) - 2)) / 6.9
        result += noise * numpy.exp(-time / decay)[:, None] * (0.6 if index == 0 else 1.0)

    result *= numpy.clip(time / 0.012, 0.0, 1.0)[:, None]
    result = numpy.concatenate([numpy.zeros((int(early * RATE), 2)), result])

    return result / numpy.sqrt((result**2).sum(axis=0).mean())


def convolve(sound, response):
    return numpy.stack([signal.fftconvolve(sound[:, side], response[:, side])[: len(sound)] for side in range(2)], axis=1)


def balance(sound, points):
    count = 8192
    frequencies = numpy.fft.rfftfreq(count, 1.0 / RATE)
    levels = numpy.interp(numpy.log2(numpy.maximum(frequencies, 10.0)), [numpy.log2(point[0]) for point in points], [point[1] for point in points])
    response = numpy.roll(numpy.fft.irfft(10.0 ** (levels / 20.0)), count // 2) * numpy.hanning(count)

    return numpy.stack([signal.oaconvolve(sound[:, side], response, mode="same") for side in range(2)], axis=1)


def curve(points):
    time = numpy.arange(samples) / RATE

    return numpy.interp(time, [point[0] for point in points], [point[1] for point in points])


def limit(sound, ceiling):
    peak = numpy.abs(sound).max(axis=1)
    reach = int(0.004 * RATE)
    held = numpy.maximum(peak / ceiling, 1.0) - 1.0
    blocks = numpy.pad(held, (0, -len(held) % reach)).reshape(-1, reach).max(axis=1)
    blocks = numpy.maximum(numpy.maximum(blocks, numpy.roll(blocks, 1)), numpy.roll(blocks, -1))

    for index in range(1, len(blocks)):
        blocks[index] = max(blocks[index], blocks[index - 1] * 0.955)

    gain = 1.0 / (1.0 + numpy.repeat(blocks, reach)[: len(peak)])
    smooth = numpy.hanning(reach) / numpy.hanning(reach).sum()
    gain = numpy.minimum(signal.oaconvolve(gain, smooth, mode="same"), 1.0)

    return numpy.clip(sound * gain[:, None], -ceiling, ceiling)


def master():
    ducked = numpy.ones(samples)

    for moment in kicks:
        begin = int(moment * RATE)
        dip = 1.0 - 0.5 * numpy.exp(-clock(0.45) / 0.13)
        ducked[begin : begin + len(dip)] = numpy.minimum(ducked[begin : begin + len(dip)], dip)

    large = space(3.4, 0.45, 0.024)
    small = space(0.7, 0.7, 0.004)
    mix = numpy.zeros((samples, 2))

    for begin, close, end in SECTIONS:
        part = curve([(begin - 0.0001, 0.0), (begin, 1.0), (end, 1.0), (end + 0.0001, 0.0)])[:, None]
        wet = 0.62 * convolve(buses["hall"] * part, large) + 0.5 * convolve(buses["room"] * part, small)
        wet = filtered(wet, "highpass", 120.0) * (0.6 + 0.4 * ducked)[:, None]
        closing = curve([(close, 1.0), (end, 0.0)])[:, None] if end < LENGTH else 1.0
        mix += (buses["dry"] * part + buses["pad"] * part * ducked[:, None] + wet) * closing

    under = curve([(0.0, 0.0), (14.2, 0.0), (14.5, 0.45), (16.7, 0.45), (17.0, 0.0), (36.96, 0.0), (37.1, 0.8), (40.3, 0.7), (41.0, 0.0)])
    dull = filtered(mix, "lowpass", 900.0, order=2)
    mix = mix * (1.0 - under)[:, None] + 1.25 * dull * under[:, None]
    mix = filtered(mix, "highpass", 28.0)
    mix = balance(mix, [(40.0, -6.5), (80.0, -5.0), (160.0, -0.5), (400.0, 0.0), (1500.0, 1.5), (4000.0, 5.0), (12000.0, 7.0)])
    whole = int(LENGTH * RATE)
    loop = mix[:whole].copy()
    rest = mix[whole:]
    loop[: len(rest)] += rest * 0.6
    level = numpy.sqrt(signal.oaconvolve((loop**2).mean(axis=1), numpy.ones(RATE // 5) / (RATE // 5), mode="same").clip(1e-9))
    squeeze = numpy.clip(level / 0.1, 1.0, None) ** -0.35
    fader = curve(
        [
            (0.0, 1.0), (0.3, 0.9), (1.0, 1.0), (4.5, 1.05), (4.56, 0.6), (4.99, 0.6), (5.0, 0.95), (7.0, 0.85), (9.0, 0.85), (13.0, 0.85),
            (16.9, 1.05), (17.8, 0.9), (19.0, 0.85), (21.0, 0.95), (23.0, 0.9), (26.4, 1.05), (29.0, 0.85), (32.5, 0.9), (33.4, 1.05),
            (37.0, 1.05), (37.8, 0.72), (40.0, 0.85), (41.0, 0.78), (42.9, 0.82), (43.0, 1.05), (45.0, 0.8), (47.0, 1.0), (48.7, 0.95),
            (49.0, 0.75), (52.9, 0.95), (53.0, 1.2), (57.0, 1.25), (59.0, 1.05), (68.0, 1.05),
        ]
    )

    return loop * (squeeze * fader[:whole])[:, None]


def main():
    for scene in (
        broken_glass, flight, falling_drop, mirror_hall, golden_meadow, storm_ocean, starry_night, cathedral, golden_clockwork, neon_city,
        deep_sea, northern_lights, black_hole, ring_of_worlds, galaxy, supernova,
    ):
        scene()
        print(scene.__name__, flush=True)

    loop = master()
    loop *= 0.16 / numpy.sqrt((loop**2).mean())
    loop = limit(loop, 0.89)

    with wave.open(sys.argv[1], "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((loop * 32767.0).astype("<i2").tobytes())


main()
