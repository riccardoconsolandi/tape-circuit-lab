"""The sentences of reports and drawings, so that the editor can print them in its own language."""


class Words:
    """Looks up a sentence, fills its {names} and remembers what was asked.

    The backend writes English. The editor asks once for the phrases of a report, translates
    them with the catalogue its own windows use, and sends them back for the real export.
    """

    def __init__(self, given=None):
        given = {} if given is None else given
        if not isinstance(given, dict) or len(given) > 4000 or any(
                not isinstance(k, str) or not isinstance(v, str) or len(v) > 4000 for k, v in given.items()):
            raise ValueError('Expected translated phrases')
        self.given, self.asked = given, {}

    def __call__(self, text, **values):
        text = str(text)
        self.asked[text] = None
        text = self.given.get(text, text)
        # Plain replacement: str.format would evaluate attributes in a received sentence.
        for name, value in values.items():
            text = text.replace('{' + name + '}', str(value))
        return text
