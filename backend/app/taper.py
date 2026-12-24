"""Potentiometer track law, shared by the models and the board."""


def taper(position, law='linear'):
    """Ideal continuous track fraction from terminal a to the wiper."""
    if isinstance(position, bool) or not isinstance(position, (int, float)) or not 0 <= position <= 1:
        raise ValueError('Potentiometer position must be within 0..1')
    if law == 'linear':
        return position
    if law == 'log':
        return (81.0**position - 1) / 80
    if law == 'reverse-log':
        return 1 - taper(1 - position, 'log')
    raise ValueError('Expected linear, log or reverse-log')
