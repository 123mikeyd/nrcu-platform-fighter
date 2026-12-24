"""Render the original fighter and menu sound bank. Needs numpy + scipy.

Everything here is synthesized from noise, tones and plucked strings. No recordings
are used, so the bank carries no third-party rights. Deterministic: same bytes each run.
Usage: python tools/render_fighter_sfx.py
"""
import wave
import zlib
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt

RATE = 44100
OUT = Path(__file__).resolve().parents[1] / 'assets' / 'fighter_sfx'
TAU = 2 * np.pi
BANK = {}


def cue(seconds, peak=0.8):
    def wrap(fn):
        BANK[fn.__name__] = (fn, seconds, peak)
        return fn
    return wrap


def noise(n, rng): return rng.uniform(-1, 1, n)


def band(x, lo, hi, order=2):
    return sosfilt(butter(order, [lo, min(hi, RATE * .49)], 'bandpass', fs=RATE, output='sos'), x)


def low(x, hz, order=2): return sosfilt(butter(order, hz, 'lowpass', fs=RATE, output='sos'), x)


def sweep(t, a, b, curve=1.0):
    """Sine whose pitch moves from a to b Hz over the whole sound."""
    u = np.linspace(0, 1, len(t)) ** curve
    return np.sin(TAU * np.cumsum(a + (b - a) * u) / RATE)


def hump(t, at, width): return np.exp(-((t - at) / width) ** 2)


def moving_band(t, rng, a, b, q=.55, steps=24):
    """Noise whose colour slides from a to b Hz: the core of every whoosh."""
    x = noise(len(t), rng)
    u = np.linspace(0, 1, len(t)) * (steps - 1)
    total = np.zeros(len(t))
    for i in range(steps):
        f = a * (b / a) ** (i / (steps - 1))
        total += band(x, f * (1 - q * .5), f * (1 + q * .5)) * np.clip(1 - abs(u - i), 0, 1)
    return total


def pluck(t, hz, rng, damp=.996, bright=.5):
    """Karplus-Strong string."""
    n = int(RATE / hz)
    buf = low(noise(n, rng), 1500 + 6000 * bright)
    out = np.empty(len(t))
    for i in range(len(t)):
        j = i % n
        out[i] = buf[j]
        buf[j] = damp * .5 * (buf[j] + buf[(j + 1) % n])
    return out / (abs(out).max() + 1e-9)


def drive(x, amount): return np.tanh(x * amount) / np.tanh(amount)
def thump(t, a, b, decay): return np.sin(TAU * (b * t + (a - b) / 38 * (1 - np.exp(-38 * t)))) * np.exp(-t * decay)
def crack(t, rng, hz, decay): return band(noise(len(t), rng), hz * .6, hz * 1.6) * np.exp(-t * decay)


# --- shared body sounds ---------------------------------------------------------
@cue(.16, .5)
def swing_light(t, r): return moving_band(t, r, 900, 2600) * hump(t, .07, .035)


@cue(.24, .62)
def swing_heavy(t, r): return moving_band(t, r, 380, 1500) * hump(t, .11, .052) + .25 * low(noise(len(t), r), 240) * hump(t, .12, .06)


@cue(.2, .6)
def kick_swing(t, r):
    cloth = band(noise(len(t), r), 2500, 6500) * (hump(t, .035, .012) + .7 * hump(t, .118, .01))
    return moving_band(t, r, 520, 1900) * hump(t, .085, .042) + .32 * cloth


@cue(.26, .6)
def spin_swing(t, r): return moving_band(t, r, 420, 1500) * (hump(t, .06, .03) + .85 * hump(t, .17, .035))


@cue(.17, .42)
def jump(t, r): return .7 * sweep(t, 190, 420) * hump(t, .045, .035) + .8 * moving_band(t, r, 500, 1700) * hump(t, .055, .035)


@cue(.24, .5)
def air_jump(t, r): return moving_band(t, r, 700, 3200) * hump(t, .06, .04) + .45 * sweep(t, 300, 720) * hump(t, .06, .045)


@cue(.2, .55)
def wing_flap(t, r): return moving_band(t, r, 900, 260) * hump(t, .06, .032) + .5 * low(noise(len(t), r), 320) * hump(t, .06, .03)


@cue(.16, .6)
def ledge_catch(t, r): return crack(t, r, 1300, 70) + .7 * thump(t, 210, 120, 34)


@cue(.55, .5)
def respawn(t, r):
    a = sum(np.sin(TAU * f * t) * np.exp(-np.maximum(t - d, 0) * 8) * (t >= d) for f, d in [(523, 0), (659, .07), (988, .14)])
    return a * .3 + .25 * moving_band(t, r, 700, 4200) * hump(t, .16, .1)


@cue(.42, .7)
def launch(t, r): return moving_band(t, r, 1800, 420) * np.exp(-t * 6) * np.clip(t / .02, 0, 1) + .4 * thump(t, 170, 70, 13)


@cue(.24, .6)
def dash(t, r): return moving_band(t, r, 420, 2400) * hump(t, .08, .05) + .3 * thump(t, 130, 70, 24)


# --- Quark: ring constructs ------------------------------------------------------
def bell(t, hz, decay, ratio=2.76): return np.sin(TAU * hz * t + 1.6 * np.exp(-t * decay * 1.6) * np.sin(TAU * hz * ratio * t)) * np.exp(-t * decay)


@cue(.2, .55)
def quark_spark(t, r): return .7 * bell(t, 880, 24) + .55 * crack(t, r, 4200, 46) + .3 * moving_band(t, r, 900, 2600) * hump(t, .05, .03)


@cue(.22, .58)
def quark_spark_up(t, r): return .7 * bell(t, 1175, 21) + .5 * crack(t, r, 5000, 42) + .4 * sweep(t, 500, 1500) * hump(t, .06, .04)


@cue(.34, .72)
def quark_break(t, r): return .8 * bell(t, 440, 12) + .4 * bell(t, 661, 15) + .6 * crack(t, r, 2600, 24) + .7 * thump(t, 220, 82, 17)


@cue(.3, .62)
def quark_blade(t, r): return .5 * sweep(t, 1500, 420) * hump(t, .1, .06) + moving_band(t, r, 3200, 800) * hump(t, .1, .05) + .25 * bell(t, 1320, 16)


@cue(.32, .6)
def quark_ripple(t, r): return .6 * sweep(t, 300, 150) * np.exp(-t * 11) + .45 * bell(t, 587, 14) + .4 * band(noise(len(t), r), 700, 2400) * np.exp(-t * 17)


@cue(.44, .6)
def quark_field(t, r):
    gate = (np.sin(TAU * 29 * t) > .2) * .8 + .2
    return (band(noise(len(t), r), 1800, 6500) * gate * .7 + .35 * np.sin(TAU * 220 * t) * gate) * hump(t, .19, .13)


@cue(.36, .64)
def quark_phase(t, r): return .55 * sweep(t, 260, 1250, .7) * hump(t, .13, .09) + .8 * moving_band(t, r, 500, 4200) * hump(t, .15, .08)


@cue(.34, .62)
def quark_dive(t, r): return .7 * sweep(t, 1250, 210, .8) * hump(t, .13, .1) + .6 * moving_band(t, r, 3600, 500) * hump(t, .15, .09)


@cue(.42, .6)
def quark_ring(t, r): return .8 * bell(t, 784, 9, 2.01) + .4 * bell(t, 1175, 11, 2.01) + .2 * moving_band(t, r, 1500, 5200) * hump(t, .06, .04)


@cue(.46, .66)
def quark_leap(t, r):
    notes = [(587, 0), (784, .055), (1175, .11)]
    return sum(bell(np.maximum(t - d, 0), f, 10, 2.01) * (t >= d) for f, d in notes) * .5 + .5 * moving_band(t, r, 500, 4800) * hump(t, .15, .09)


@cue(.36, .66)
def quark_collapse(t, r):
    snap = np.maximum(t - .13, 0)
    pull = moving_band(t, r, 4200, 700) * np.clip(t / .13, 0, 1) ** 2 * (t < .13)
    return .8 * pull + (t >= .13) * (.8 * bell(snap, 392, 13, 2.01) + .7 * crack(t, r, 2200, 9) * np.exp(-snap * 30) * 3)


@cue(.16, .38)
def quark_fizzle(t, r): return band(noise(len(t), r), 900, 2800) * np.exp(-t * 34) + .4 * sweep(t, 420, 190) * np.exp(-t * 26)


@cue(1.5, .5)
def quark_charge(t, r):
    u = t / 1.5
    hum = np.sin(TAU * np.cumsum(110 + 330 * u ** 1.5) / RATE)
    tick = np.sin(TAU * np.cumsum(4 + 19 * u) / RATE) > .82
    return (.55 * hum + .25 * np.sin(TAU * np.cumsum(220 + 660 * u ** 1.5) / RATE)) * (.25 + .75 * u) + .4 * band(noise(len(t), r), 2600, 7000) * tick * u


@cue(.42, .74)
def quark_overload(t, r): return thump(t, 260, 74, 13) + .55 * crack(t, r, 2100, 17) + .5 * bell(t, 330, 11)


@cue(.95, .92)
def quark_overload_full(t, r):
    return 1.1 * thump(t, 320, 46, 5.2) + .8 * drive(low(noise(len(t), r), 1500) * np.exp(-t * 6), 2.4) + .5 * bell(t, 220, 5) + .35 * band(noise(len(t), r), 2500, 8000) * np.exp(-t * 10)


# --- Fleety: shoes, cloth and one coin --------------------------------------------
@cue(.14, .55)
def fleety_elbow(t, r): return moving_band(t, r, 700, 1900) * hump(t, .05, .028) + .4 * band(noise(len(t), r), 2800, 7000) * hump(t, .025, .01)


@cue(.3, .62)
def fleety_dash(t, r):
    squeak = np.sin(TAU * np.cumsum(1750 + 420 * np.sin(TAU * 23 * t)) / RATE) * hump(t, .028, .016)
    return moving_band(t, r, 360, 1900) * hump(t, .11, .06) + .28 * squeak + .5 * low(noise(len(t), r), 600) * np.exp(-t * 28)


@cue(.22, .5)
def fleety_pockets(t, r): return band(noise(len(t), r), 500, 1800) * (hump(t, .025, .012) + .8 * hump(t, .085, .012)) + .6 * moving_band(t, r, 520, 1900) * hump(t, .15, .035)


@cue(.4, .5)
def coin_earn(t, r): return .55 * np.sin(TAU * 1976 * t) * np.exp(-t * 26) + (t >= .075) * (.8 * np.sin(TAU * 2637 * t) + .25 * np.sin(TAU * 5274 * t)) * np.exp(-np.maximum(t - .075, 0) * 11)


@cue(.42, .52)
def coin_spend(t, r):
    x = sum((t >= d) * np.exp(-np.maximum(t - d, 0) * 38) * (np.sin(TAU * f * t) + .4 * np.sin(TAU * f * 1.51 * t)) for d, f in [(0, 2900), (.09, 2650), (.16, 2480), (.21, 2360), (.245, 2300)])
    return x * .6


@cue(.24, .7)
def fleety_check(t, r): return crack(t, r, 1700, 55) + .8 * thump(t, 330, 160, 28) + .35 * np.sin(TAU * 1480 * t) * np.exp(-t * 24)


@cue(.34, .6)
def fleety_rise(t, r): return moving_band(t, r, 420, 2900) * hump(t, .14, .08) + .4 * sweep(t, 240, 760) * hump(t, .13, .08)


@cue(.3, .62)
def fleety_stomp(t, r): return moving_band(t, r, 2300, 420) * hump(t, .13, .08) + .3 * sweep(t, 520, 170) * hump(t, .13, .08)


# --- Teknium -----------------------------------------------------------------------
@cue(1.15, .5)
def optic_charge(t, r):
    u = t / 1.15
    pulse = .55 + .45 * np.sin(TAU * np.cumsum(5 + 22 * u ** 2) / RATE)
    return (np.sin(TAU * np.cumsum(180 + 900 * u ** 2) / RATE) + .4 * np.sin(TAU * np.cumsum(361 + 1810 * u ** 2) / RATE)) * pulse * u ** 1.2


@cue(.62, .85)
def optic_fire(t, r):
    saw = 2 * ((t * 146) % 1) - 1
    return drive(.7 * saw * np.exp(-t * 6) + .7 * sweep(t, 2100, 190, .5) * np.exp(-t * 8) + .5 * noise(len(t), r) * np.exp(-t * 13), 1.7)


@cue(.42, .7)
def force_push(t, r): return .9 * thump(t, 150, 58, 11) + .7 * moving_band(t, r, 260, 1500) * hump(t, .1, .07)


@cue(.7, .55)
def electric(t, r):
    spark = (noise(len(t), r) > .985).astype(float)
    buzz = np.sign(np.sin(TAU * 118 * t)) * (.5 + .5 * np.sign(np.sin(TAU * 31 * t)))
    return (band(np.convolve(spark, np.exp(-np.arange(180) / 40.), 'same'), 1500, 8000) * 1.6 + .4 * band(buzz, 300, 5000)) * np.clip((.7 - t) / .12, 0, 1)


@cue(.3, .55)
def shadow_dash(t, r): return moving_band(t, r, 2600, 480) * hump(t, .1, .06) + .35 * sweep(t, 420, 95) * hump(t, .1, .07)


@cue(.46, .5)
def holy_charge(t, r): return sum(np.sin(TAU * f * t) for f in (392, 494, 587)) / 3 * (t / .46) ** 1.3 + .25 * moving_band(t, r, 1500, 6000) * (t / .46)


@cue(.55, .75)
def holy_burst(t, r): return sum(np.sin(TAU * f * t) for f in (392, 587, 784, 1175)) / 4 * np.exp(-t * 6) + .7 * thump(t, 210, 70, 11) + .5 * moving_band(t, r, 700, 4500) * hump(t, .08, .06)


@cue(.24, .5)
def lob(t, r): return moving_band(t, r, 600, 1500) * hump(t, .07, .04) + .4 * sweep(t, 330, 620) * hump(t, .08, .05)


@cue(.95, .92)
def explosion(t, r): return drive(low(noise(len(t), r), 900) * np.exp(-t * 5.2) * 1.4 + 1.1 * thump(t, 170, 38, 5.6), 2.1) + .3 * band(noise(len(t), r), 1500, 6000) * np.exp(-t * 15)


# --- Sovthpaw ------------------------------------------------------------------------
def chord(t, r, notes, damp, gain): return drive(sum(pluck(t, f, r, damp, .8) for f in notes) / len(notes) * 1.6, gain)


@cue(.85, .8)
def power_chord(t, r): return chord(t, r, (110, 164.8, 220), .9985, 5) * np.exp(-t * 2.6)


@cue(.46, .66)
def sound_wave(t, r): return chord(t, r, (220, 330), .996, 3) * np.exp(-t * 6) * (.75 + .25 * np.sin(TAU * 17 * t))


@cue(.4, .66)
def snapline(t, r): return .8 * pluck(t, 330, r, .992, 1) * np.exp(-t * 7) + .5 * sweep(t, 300, 1900, .6) * hump(t, .09, .05) + .5 * crack(t, r, 3500, 40)


@cue(.3, .7)
def guitar_swing(t, r): return moving_band(t, r, 260, 1100) * hump(t, .13, .06) + .3 * pluck(t, 98, r, .985, .4) * np.exp(-t * 11)


@cue(.9, .5)
def sound_orb(t, r): return (.6 * np.sin(TAU * 165 * t + 2 * np.sin(TAU * 6 * t)) + .4 * np.sin(TAU * 247.5 * t) + .2 * chord(t, r, (165,), .998, 2)) * np.clip(t / .05, 0, 1) * np.clip((.9 - t) / .3, 0, 1)


@cue(1.1, .42)
def chord_charge(t, r): return drive(pluck(t, 110, r, .9993, .6) * .6 + .5 * np.sin(TAU * 110 * t), 1 + 1.5) * (.3 + .7 * t / 1.1) * (.8 + .2 * np.sin(TAU * 9 * t))


# --- GGB ------------------------------------------------------------------------------
@cue(.28, .64)
def chomp(t, r): return sum((t >= d) * (.8 * crack(t, r, 1300, 0) * np.exp(-np.maximum(t - d, 0) * 70) + .7 * np.sin(TAU * 240 * t) * np.exp(-np.maximum(t - d, 0) * 46)) for d in (.03, .15))


@cue(.26, .6)
def goo_shot(t, r): return np.sin(TAU * np.cumsum(230 + 260 * np.exp(-t * 24) + 60 * np.sin(TAU * 26 * t)) / RATE) * np.exp(-t * 13) + .5 * band(noise(len(t), r), 400, 1500) * np.exp(-t * 26)


@cue(.24, .58)
def jelly(t, r): return np.sin(TAU * np.cumsum(170 + 190 * (t / .24) + 40 * np.sin(TAU * 31 * t)) / RATE) * hump(t, .08, .055) + .4 * moving_band(t, r, 500, 1600) * hump(t, .08, .04)


@cue(.6, .7)
def wing_gust(t, r): return moving_band(t, r, 320, 1100, .9) * hump(t, .2, .15) + .5 * low(noise(len(t), r), 260) * hump(t, .18, .12)


@cue(.6, .66)
def steel(t, r): return sum(np.sin(TAU * f * t) * np.exp(-t * d) for f, d in ((410, 7), (1093, 10), (1721, 14), (2489, 19))) * .4 + .5 * crack(t, r, 3000, 60)


# --- Mephisto --------------------------------------------------------------------------
@cue(.32, .55)
def dream_swipe(t, r): return moving_band(t, r, 2400, 700) * hump(t, .11, .06) + .35 * (np.sin(TAU * 311 * t) + np.sin(TAU * 370 * t)) * hump(t, .12, .08)


@cue(.42, .62)
def guardian_swipe(t, r): return moving_band(t, r, 700, 240) * hump(t, .17, .08) + .55 * np.sin(TAU * 78 * t + 1.5 * np.sin(TAU * 39 * t)) * hump(t, .18, .1)


@cue(.5, .58)
def dream_teleport(t, r): return .6 * moving_band(t, r, 600, 5200) * hump(t, .13, .09) + .4 * (sweep(t, 740, 311) + sweep(t, 880, 370)) * np.exp(-t * 7) * .6


@cue(.7, .48)
def dream_barrier(t, r): return sum(np.sin(TAU * f * t + np.sin(TAU * 5 * t)) for f in (233, 311, 466)) / 3 * np.clip(t / .06, 0, 1) * np.exp(-t * 3.4)


@cue(.6, .56)
def slumber(t, r): return sum((t >= d) * np.sin(TAU * f * t) * np.exp(-np.maximum(t - d, 0) * 7) for f, d in ((932, 0), (740, .09), (622, .18), (466, .27))) * .5 + .15 * moving_band(t, r, 3500, 900) * hump(t, .2, .15)


# --- Flownium ---------------------------------------------------------------------------
@cue(.26, .62)
def servo_swing(t, r): return moving_band(t, r, 420, 1400) * hump(t, .11, .05) + .3 * np.sign(np.sin(TAU * np.cumsum(140 + 260 * t / .26) / RATE)) * hump(t, .06, .04)


@cue(.85, .7)
def thruster(t, r): return drive(band(noise(len(t), r), 120, 1700) * (np.clip(t / .05, 0, 1) * np.clip((.85 - t) / .35, 0, 1)), 1.8) + .3 * np.sin(TAU * 62 * t) * np.exp(-t * 3)


@cue(1.2, .5)
def cannon_charge(t, r):
    u = t / 1.2
    return (np.sin(TAU * np.cumsum(90 + 420 * u ** 2) / RATE) + .3 * np.sign(np.sin(TAU * np.cumsum(45 + 210 * u ** 2) / RATE))) * (.25 + .75 * u)


@cue(.6, .88)
def cannon_fire(t, r): return drive(thump(t, 280, 52, 8) + .7 * band(noise(len(t), r), 200, 3200) * np.exp(-t * 11), 1.9) + .3 * sweep(t, 1500, 260, .5) * np.exp(-t * 12)


@cue(.3, .52)
def bomb_arm(t, r): return sum((t >= d) * np.sin(TAU * 1320 * t) * np.exp(-np.maximum(t - d, 0) * 48) for d in (0, .1)) + .5 * thump(t, 190, 110, 26)


# --- Doge Man, Don, Witcheer ----------------------------------------------------------------
@cue(.7, .78)
def flame_rise(t, r): return drive(band(noise(len(t), r), 160, 2300) * hump(t, .2, .16), 1.7) + .4 * sweep(t, 130, 420) * hump(t, .18, .13)


@cue(.55, .8)
def super_wind(t, r): return moving_band(t, r, 180, 1300) * np.clip(t / .4, 0, 1) ** 2 * np.clip((.55 - t) / .1, 0, 1) + .5 * sweep(t, 70, 210) * (t / .55) ** 2 * np.clip((.55 - t) / .08, 0, 1)


@cue(.65, .66)
def cyclone(t, r): return moving_band(t, r, 420, 900, .8) * (.45 + .55 * np.sin(TAU * 8.5 * t) ** 2) * np.clip(t / .05, 0, 1) * np.clip((.65 - t) / .2, 0, 1)


@cue(.38, .66)
def ki_blast(t, r): return .8 * sweep(t, 900, 240, .6) * np.exp(-t * 10) + .6 * moving_band(t, r, 2600, 600) * np.exp(-t * 12) + .5 * thump(t, 200, 80, 17)


@cue(1.1, .55)
def spirit_gather(t, r): return sum(np.sin(TAU * f * t + 2 * np.sin(TAU * 3 * t)) for f in (147, 220, 294)) / 3 * (t / 1.1) ** .7 * np.clip((1.1 - t) / .2, 0, 1) + .2 * moving_band(t, r, 700, 3800) * t / 1.1


@cue(.4, .5)
def coin_toss(t, r): return (np.sin(TAU * 2093 * t) + .5 * np.sin(TAU * 3140 * t)) * np.exp(-t * 15) * (.7 + .3 * np.sin(TAU * 34 * t)) + .3 * moving_band(t, r, 900, 2400) * hump(t, .05, .03)


@cue(.55, .52)
def absorb(t, r): return .7 * sweep(t, 780, 260) * hump(t, .2, .13) + .5 * moving_band(t, r, 3800, 700) * hump(t, .22, .13)


@cue(.2, .58)
def cane_swing(t, r): return moving_band(t, r, 1100, 3000, .35) * hump(t, .08, .035)


# --- menus -----------------------------------------------------------------------------------
@cue(.06, .3)
def ui_move(t, r): return np.sin(TAU * 1180 * t) * np.exp(-t * 95)


@cue(.17, .45)
def ui_pick(t, r): return np.sin(TAU * 784 * t) * np.exp(-t * 34) + (t >= .05) * np.sin(TAU * 1175 * t) * np.exp(-np.maximum(t - .05, 0) * 30)


@cue(.15, .4)
def ui_back(t, r): return np.sin(TAU * 660 * t) * np.exp(-t * 36) + (t >= .045) * np.sin(TAU * 440 * t) * np.exp(-np.maximum(t - .045, 0) * 32)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    total = 0
    for name, (fn, seconds, peak) in sorted(BANK.items()):
        t = np.arange(round(seconds * RATE)) / RATE
        x = np.asarray(fn(t, np.random.default_rng(zlib.crc32(name.encode()))), float)
        x = x - x.mean()
        x *= np.minimum(1, t / .0012) * np.minimum(1, (seconds - t) / min(.02, seconds * .2))
        if not np.isfinite(x).all(): raise ValueError(name)
        x *= peak / abs(x).max()
        data = np.round(x * 32767).astype('<i2').tobytes()
        with wave.open(str(OUT / (name + '.wav')), 'wb') as f:
            f.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
            f.writeframes(data)
        total += len(data)
    print(len(BANK), 'sounds', total, 'bytes')


if __name__ == '__main__':
    main()
