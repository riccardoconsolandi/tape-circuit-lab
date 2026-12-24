"""Reading key=value pairs of SPICE model cards."""
import math
import re

SCALE = {'':1,'t':1e12,'g':1e9,'meg':1e6,'k':1e3,'m':1e-3,'u':1e-6,'n':1e-9,'p':1e-12,'f':1e-15}


def parameters(text, allowed):
    '''Read key=value pairs with SPICE scales. Only listed names are accepted.'''
    params = {}
    for pair in re.sub(r'\s*=\s*','=',text).replace(',',' ').split():
        item = re.fullmatch(r'([a-z]+)=([+-]?(?:\d+(?:\.\d*)?|\.\d+)(?:e[+-]?\d+)?)([a-z]*)',pair,re.ASCII)
        if not item or item[1] not in allowed or item[3] not in SCALE or item[1] in params:
            raise ValueError('Unsupported or duplicate model parameter: '+pair)
        value = float(item[2])*SCALE[item[3]]
        if not math.isfinite(value):
            raise ValueError('Invalid model parameter')
        params[item[1]] = value
    if not params:
        raise ValueError('Empty model')
    return params
