import base64
import io

import numpy as np
import pytest
import soundfile as sf

from app.core import lowpass
from app.lab import analyze, level_match


def test_only_the_louder_side_is_turned_down():
    tone = np.sin(np.linspace(0, 200*np.pi, 4096))
    factors = level_match(tone, .25*tone+3)  # an offset is not loudness
    assert factors['wet'] == 1 and factors['dry'] == pytest.approx(.25)
    assert level_match(.5*tone, tone) == pytest.approx(dict(dry=1, wet=.5))


def test_silence_cannot_be_matched():
    tone = np.sin(np.linspace(0, 20, 128))
    assert level_match(tone, np.zeros(128)) is None
    assert level_match(np.zeros(128), tone) is None


def test_an_audio_run_reports_factors_that_equalise_the_two_players():
    rate = 48000
    tone = .5*np.sin(2*np.pi*4000*np.arange(4800)/rate)
    data = io.BytesIO()
    sf.write(data, tone, rate, format='WAV', subtype='DOUBLE')
    result = analyze(lowpass(), 'audio', 'out', dict(
        wav=base64.b64encode(data.getvalue()).decode(), amplitude=1))
    factors = result['level_match']
    levels = {}
    for key in ('dry', 'wet'):
        samples, _ = sf.read(io.BytesIO(base64.b64decode(result[key])))
        levels[key] = np.std(samples)*factors[key]
    assert factors['wet'] == 1 and factors['dry'] < .5, 'a 4 kHz tone is well above the 159 Hz corner'
    assert levels['dry'] == pytest.approx(levels['wet'], rel=2e-3)
