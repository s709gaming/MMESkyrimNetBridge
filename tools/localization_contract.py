"""Ignore only display translation wrappers in existing gameplay contracts."""
import re
def unlocalize(source):
    return re.sub(r'MMELocalization\.Text\(("(?:\\.|[^"\\])*")\)',r'\1',source)


def papyrus_code(source):
    """Keep executable lines and quoted text when comparing script revisions."""
    # Match strings first so punctuation in messages stays part of the test.
    parts = r'"(?:\\.|[^"\\])*"|;/[\s\S]*?/;|;[^\n]*|\{[^}]*\}'
    code = re.sub(parts, lambda m: m[0] if m[0].startswith('"') else '', source)
    return '\n'.join(line.strip() for line in code.splitlines() if line.strip())
