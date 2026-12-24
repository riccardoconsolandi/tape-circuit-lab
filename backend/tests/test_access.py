

def test_a_refused_value_is_explained_without_the_validator_heading():
    from app.access import reason
    from app.core import Circuit
    try:
        Circuit(parts=[dict(id='R1', a='a', b='0', value=-1)])
    except ValueError as error:
        text = reason(error)
    assert text.startswith('parts.0')
    assert 'validation error' not in text and 'http' not in text and 'Value error' not in text
