"""Render the Hazır Ol starter sound bank with Python 3, no external libraries."""
from array import array
from math import exp, sin, tau, sqrt, tanh
from pathlib import Path
import random
import struct
import sys
import wave
import zipfile

RATE = 48000
ROOT = Path(__file__).resolve().parents[1]
BANK = ROOT / 'assets/sounds'
OUT = ROOT / 'build/izi_sounds'
OUT.mkdir(parents=True, exist_ok=True)
rng = random.Random(71)
preview = bytearray()
index = ['Start (s),Asset,Duration (ms),Peak,RMS']
paths = []


def tone(start, duration, hz, gain, end=None, decay=4, attack=.004,
         voice=0, vibrato=0, air=0):
    """A swept oscillator with a breath component and soft note edges."""
    phase = low = slow = 0.
    offset = round(start * RATE)
    count = min(round(duration * RATE), len(buf) - offset)
    for j in range(count):
        t = j / RATE
        u = j / count
        f = hz + ((end or hz)-hz) * u + vibrato*sin(tau*6*t)
        phase += tau*f/RATE
        env = min(1., t/attack, (count-1-j)/(RATE*.024)) * exp(-decay*u)
        sample = sin(phase)
        if voice:
            sample += voice*(.4*sin(phase*2) + .16*sin(phase*3))
        if air:
            low += .24*(rng.uniform(-1, 1)-low)
            slow += .055*(low-slow)
            sample += air*(low-slow)
        buf[offset+j] += gain * env * sample


def note(t, midi, length=.38, volume=1, glass=.16):
    f = 440 * 2**((midi-69)/12)
    tone(t, length, f, volume, decay=5, attack=.002)
    tone(t, length*.33, f*3.98, volume*.12, decay=7, attack=.001)
    tone(t+.005, length*.9, f*2.004, volume*glass, decay=3)
    tone(t, .032, f*1.45, volume*.22, f, air=.8, attack=.001)


def tune(notes, step, length, glass=.16):
    for k, pitch in enumerate(notes):
        note(k*step, pitch, length, .85 if k else 1, glass)


def puff(start, duration, gain):
    low = slow = 0.
    for j in range(round(duration*RATE)):
        low += .17 * (rng.uniform(-1, 1)-low)
        slow += .028 * (low-slow)
        buf[round(start*RATE)+j] += gain*(low-slow)*sin(j*3.14159265/(duration*RATE))**2


def save(path, data):
    with wave.open(str(path), 'wb') as w:
        w.setparams((1, 2, RATE, 0, 'NONE', 'not compressed'))
        w.writeframes(data)


def finish(name, gain):
    path = (ROOT/'android/app/src/main/res/raw/izi_notif.wav'
            if name == 'izi_notif' else BANK / (name+'.wav'))
    path.parent.mkdir(parents=True, exist_ok=True)
    maximum = max(map(abs, buf))
    if name == 'izi_notif':
        # Preserve the auditioned Chirp's linear PCM and -5.7 dB trim.
        pcm = array('h', (round(round(26800*x/maximum)*gain) for x in buf))
    elif name == 'ui/ui_button_tap':
        scale = min(.59/maximum, .48/sqrt(sum(x*x for x in buf)/480))*gain
        pcm = array('h', (round(32767*x*scale) for x in buf))
    elif name == 'ui/lesson_popover_loop':
        scale = gain/maximum
        pcm = array('h', (round(32767*x*scale) for x in buf))
    else:
        scale = gain/maximum
        pcm = array('h', (round(32767*tanh(x*scale)) for x in buf))
    rms = sqrt(sum(x*x for x in pcm)/len(pcm))/32768
    peak = max(map(abs, pcm))/32768
    assert 0.005 < rms < .35 and peak < .89 and pcm[0] == pcm[-1] == 0
    if sys.byteorder == 'big':
        pcm.byteswap()
    raw = pcm.tobytes()
    save(path, raw)
    if name == 'izi_notif':
        # CAF v1, mono little-endian linear PCM. Reuse the Android samples.
        desc = struct.pack('>d4s5I', RATE, b'lpcm', 2, 2, 1, 1, 16)
        caf = (b'caff\x00\x01\x00\x00desc' + struct.pack('>Q', len(desc)) + desc
               + b'data' + struct.pack('>QI', len(raw)+4, 0) + raw)
        (ROOT/'ios/Runner/izi_notif.caf').write_bytes(caf)
    with wave.open(str(path)) as w:
        assert w.getparams()[:4] == (1, 2, RATE, len(buf))
        assert w.readframes(len(buf)) == raw
    index.append(f'{len(preview)/(2*RATE):.2f},{name},{len(buf)//48},{peak:.3f},{rms:.3f}')
    paths.append(path)
    preview.extend(raw)
    preview.extend(bytes(2*RATE//4))


def mallet(start, midi, length, gain):
    """Rounded wooden strike with a quieter, slightly detuned bell overtone."""
    f = 440 * 2**((midi-69)/12)
    tone(start, length, f, gain, decay=5, attack=.006)
    tone(start, length*.52, f*2.006, gain*.24, decay=5, attack=.003)
    tone(start, length*.20, f*3.87, gain*.085, decay=6, attack=.002)
    tone(start+.009, length*.85, f/2, gain*.29, decay=5, attack=.012)


# All times in the track list are milliseconds.
for name, ms, gain in [
    ('quiz/quiz_correct',550,.87), ('quiz/quiz_wrong',500,.61),
    ('ui/ui_option_select',150,.42), ('ui/ui_button_tap',88,.48),
    ('quiz/quiz_next',250,.38), ('lesson/lesson_complete',1600,.9),
    ('lesson/lesson_perfect',2200,1), ('izi/izi_hello',800,.5),
    ('izi/izi_speech',80,.21), ('izi/izi_wink',350,.5),
    ('izi/izi_whistle',450,.32), ('quiz/quiz_hint',650,.59),
    ('combo/combo_3',650,.81), ('combo/combo_5',900,.91),
    ('xp/xp_gain',350,.61), ('xp/xp_count',70,.26),
    ('xp/star_1',350,.6), ('xp/star_2',350,.6), ('xp/star_3',550,.7),
    ('chest/chest_hold',930,.48), ('chest/chest_open',850,.88),
    ('chest/diamond_collect',250,.55), ('streak/streak_fire',750,.64),
    ('ui/ui_popup_open',250,.4), ('streak/daily_goal_complete',1300,.9),
    ('ui/lesson_popover_open',250,.23), ('ui/lesson_popover_loop',4000,.08979),
    ('izi_notif',780,10**(-5.7/20)),
    ('quiz/progress_break',960,.54), ('quiz/progress_restore',880,.60),
]:
    buf = [0.] * (ms*48)
    key = name.split('/')[-1]
    if key == 'quiz_correct':
        tune([72,76],.126,.424,.26)
        note(.19,84,.34,.19)
    elif key == 'quiz_wrong':
        tune([64,60],.145,.355,.03)
        tone(.14,.28,263,.32,231,voice=.6)
    elif key == 'ui_button_tap':
        # Izi Pop: rising chirp with a short, airy attack.
        phase = 0.
        for i in range(len(buf)):
            u = i/(len(buf)-1)
            hz = 485 + 438*(1-exp(-5*u)) - 185*u*u
            phase += tau*hz/RATE
            buf[i] = sin(tau*.5*u)**.7*exp(-6*u)*(
                sin(phase) + .11*sin(phase*2) + .32*sin(phase*.5))
        # Match the noise offset of take 3 without changing later effects.
        bank_rng = rng
        rng = random.Random(71)
        for _ in range(round(.132*RATE)):
            rng.random()
        tone(0,.03,1010,.058,665,attack=.001,air=.6)
        rng = bank_rng
        for _ in range(round(.03*RATE)):
            rng.random()
    elif key == 'lesson_popover_open':
        mallet(0, 71, .17, 1)
        mallet(.068, 78, .182, .65)
    elif key == 'lesson_popover_loop':
        # Magic: a quiet swell under four soft chimes, fading before the loop.
        hz = 369.99
        for i in range(round(3.92*RATE)):
            t = i/RATE
            envelope = sin(tau*.5*t/3.92)**2
            buf[round(.02*RATE)+i] = envelope*.13*(
                sin(tau*hz*t + .17*sin(tau*1.25*t))
                + .29*sin(tau*(hz+1.12)*t) + .09*sin(tau*2*hz*t))
        for start, hz, level in [
            (.32, 739.99, .8), (.91, 1108.73, .41),
            (1.94, 932.33, .57), (2.31, 554.37, .48),
        ]:
            for ratio, volume in [(1, 1), (2.005, .1), (.5, .45), (1.003, .29)]:
                tone(start, 1.65, hz*ratio, level*volume, attack=.036, decay=6)
    elif key == 'izi_notif':
        # Izi Chirp: two curved pitch sweeps with fading reflections.
        for start, duration, low, control, end, level in [
            (0, .145, 655, 1000, 825, .85),
            (.183, .318, 760, 1370, 1175, 1),
        ]:
            phase = 0.
            for i in range(round(duration*RATE)):
                u = i/(duration*RATE)
                hz = low*(1-u)**2 + 2*control*u*(1-u) + end*u*u
                phase += tau*hz/RATE
                envelope = level*sin(tau*.5*u)**.78*exp(-1.55*u)
                sample = envelope*(sin(phase) + .09*sin(2*phase) + .21*sin(phase*.5))
                for delay, weight in [(0, 1), (.068, .125), (.153, .062), (.24, .026)]:
                    buf[round((start+delay)*RATE)+i] += weight*sample
    elif key in ('ui_option_select','ui_popup_open'):
        f, end = {'ui_option_select':(410,820),
                  'ui_popup_open':(255,665)}[key]
        tone(0,ms/1000,f,1,end,voice=.65,attack=.0015)
        tone(0,.03,730,.26,350,air=1)
        if key == 'ui_popup_open':
            tone(.082,.16,680,.37,510)
    elif key == 'quiz_next':
        puff(0,.23,.9)
        tone(.015,.21,310,.13,720,attack=.09,decay=1)
        tone(.17,.08,650,.18,410)
    elif key.startswith('lesson') or key.startswith('daily'):
        melody = {'lesson_complete':[72,76,79,74,76,81,79],
                  'lesson_perfect':[72,76,79,84,83,79,81,86,88,84],
                  'daily_goal_complete':[67,72,76,79,84]}[key]
        tune(melody,.15,.54,.22)
        for k in range(0,len(melody),2):
            tone(.15*k,.39,130.813 if k%4==0 else 196,.5,voice=.9)
        last = .15*(len(melody)-1)
        for i,p in enumerate([60,64,67,72,84]):
            note(last+.036*i,p,.7,.45,.32)
        if key == 'lesson_perfect':
            for i in range(7):
                note(1.55+.064*i,[88,91,96][i%3],.24,.24)
    elif key == 'izi_hello':
        tone(0,.23,430,.82,655,2,.035,1,14)
        tone(.235,.25,556,1,849,.85,.043,1,18)
        tone(.46,.33,844,.48,625,4,.028,.86,20)
    elif key == 'izi_speech':
        tone(0,.08,490,1,720,1,.009,1)
    elif key == 'izi_wink':
        tone(0,.075,870,.7,345)
        tune([88,95],.066,.28,.27)
    elif key == 'izi_whistle':
        tone(0,.154,960,1,1240,.9,.027,0,15,.24)
        tone(.178,.266,1350,1,1285,1,.022,0,24,.21)
    elif key == 'quiz_hint':
        tune([76,83,88],.085,.48,.3)
    elif key.startswith('combo'):
        notes = [72,76,79] if key=='combo_3' else [72,76,79,81,84]
        tune(notes,.101,.46,.3)
        if len(notes)==5:
            puff(.12,.56,.8)
            note(.45,72,.45,.48)
    elif key=='xp_gain':
        tune([79,88],.075,.275)
    elif key=='xp_count':
        tone(0,.07,925,1,1150,attack=.001)
    elif key.startswith('star'):
        note(0,{'star_1':72,'star_2':76,'star_3':79}[key],ms/1000,1,.42)
        if key=='star_3':
            tune([88,91,96],.085,.38,.17)
    elif key=='chest_hold':
        tone(0,.93,262,.33,785,.1,.75,1,5)
        for i,p in enumerate([60,64,67,72,76,79,84,88]):
            note(.865*(i/7)**.72,p,.19,.26+i*.065)
    elif key=='chest_open':
        tone(0,.14,220,1,116,voice=1,air=.65)
        puff(.035,.47,.91)
        note(.038,86,.14,.67)
        for i,p in enumerate([60,67,76,79,84]):
            note(.135+.056*i,p,.49,.85,.33)
    elif key=='diamond_collect':
        tune([86,95],.058,.19,.43)
        tone(.055,.158,2420,.24)
    elif key=='progress_break':
        # A tiny snap, a falling rubbery squeak and two quieter hinge creaks.
        tone(0,.045,1250,.32,420,air=2,attack=.001)
        tone(.018,.37,335,.85,102,decay=1.6,attack=.048,voice=1.6)
        tone(.024,.34,501,.34,152,decay=1.3,attack=.038,voice=1)
        puff(.07,.28,1.2)
        for start, pitch, level in [(.35,680,.24),(.65,510,.13)]:
            for i in range(6):
                tone(start+i*.022,.036,pitch-i*34,level,pitch-i*45,
                     voice=1.5,air=1,attack=.002)
    elif key=='progress_restore':
        # Wind up, swing back, then click into place at the sparkle.
        tone(.02,.36,155,.68,574,decay=.7,attack=.16,voice=1.2)
        puff(.12,.34,2.3)
        tone(.42,.095,485,.95,165,voice=.75,air=1.4,attack=.001)
        note(.43,83,.38,.68,.4)
        note(.49,90,.39,.46,.34)
    elif key=='streak_fire':
        puff(0,.57,1.5)
        tone(0,.57,105,.43,310,1.5,.17,1)
        for t in [.15,.235,.36,.44,.61]:
            tone(t,.057,880,.23,213,air=1.4)
        note(.33,79,.42,.38)
    else:
        raise ValueError(key)
    finish(name, gain)

assert len(set(paths)) == 30
save(OUT/'preview.wav',preview)
(OUT/'index.csv').write_text(chr(10).join(index))
with zipfile.ZipFile(OUT/'izi-30.zip','w',zipfile.ZIP_DEFLATED) as bundle:
    for path in paths:
        bundle.write(path, path.relative_to(ROOT))
    bundle.write(OUT/'index.csv','index.csv')
print(len(paths), 'validated sounds, preview seconds:',len(preview)/(RATE*2))
