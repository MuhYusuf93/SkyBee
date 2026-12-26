"""Read Dart token boundaries for the localization audit without an SDK package.

The scanner keeps strings and their interpolated Dart code separate. It does
not infer arbitrary runtime strings or treat comments as message references.
"""

from dataclasses import dataclass
import re


IDENTIFIER = r"[A-Za-z][A-Za-z0-9_]*"
_WORD = re.compile(r"[A-Za-z_][A-Za-z0-9_]*|[0-9]+")
_INTERPOLATION = re.compile(r"[A-Za-z_][A-Za-z0-9_]*")
_OPEN = {"(": ")", "[": "]", "{": "}"}
_SEMANTIC = {"tr": 1, "message": 1, "localizedMessage": 1, "AppError": 0}


@dataclass(frozen=True)
class Token:
    value: str
    kind: str = "code"
    children: tuple = ()


class Scanner:
    def __init__(self, source):
        self.source = source
        self.index = 0

    def tokens(self, end=None):
        source = self.source
        while self.index < len(source):
            i = self.index
            value = source[i]
            if value.isspace():
                self.index += 1
            elif source.startswith("//", i):
                newline = source.find("\n", i)
                self.index = len(source) if newline < 0 else newline + 1
            elif source.startswith("/*", i):
                self.index += 2
                self.block_comment()
            elif value in "'\"" or (value == "r" and source[i + 1:i + 2] in ("'", '"')):
                yield self.string(raw=value == "r")
            elif value == end:
                self.index += 1
                return
            elif value in _OPEN:
                self.index += 1
                yield Token(value, "group", tuple(self.tokens(_OPEN[value])))
            else:
                word = _WORD.match(source, i)
                operator = source[i:i + 2]
                value = word[0] if word else operator if operator in ("=>", "==", "!=", "??", "?.") else value
                self.index += len(value)
                yield Token(value)
        if end:
            raise ValueError(f"Unclosed Dart group ending with {end}")

    def block_comment(self):
        depth = 1
        while self.index < len(self.source):
            pair = self.source[self.index:self.index + 2]
            if pair in ("/*", "*/"):
                self.index += 2
                depth += 1 if pair == "/*" else -1
                if depth == 0:
                    return
            else:
                self.index += 1
        raise ValueError("Unclosed Dart block comment")

    def string(self, *, raw):
        source = self.source
        self.index += int(raw)
        quote = source[self.index]
        delimiter = quote * 3 if source.startswith(quote * 3, self.index) else quote
        self.index += len(delimiter)
        start = self.index
        prefix = None
        fragments = []
        while self.index < len(source):
            i = self.index
            if source.startswith(delimiter, i):
                self.index += len(delimiter)
                return Token(prefix, "dynamic", tuple(fragments)) if prefix is not None else Token(source[start:i], "string")
            if not raw and source[i] == "\\":
                self.index += 2
            elif not raw and source.startswith("${", i):
                if prefix is None:
                    prefix = source[start:i]
                self.index += 2
                fragments.append(Token("{", "group", tuple(self.tokens("}"))))
            elif not raw and source[i] == "$" and (variable := _INTERPOLATION.match(source, i + 1)):
                if prefix is None:
                    prefix = source[start:i]
                self.index = variable.end()
            else:
                self.index += 1
        raise ValueError("Unclosed Dart string")


def comma_fields(tokens):
    fields = [[]]
    for token in tokens:
        if token.kind == "code" and token.value == ",":
            fields.append([])
        else:
            fields[-1].append(token)
    return fields


def message_values(tokens):
    """Follow key-valued ternaries, switches and parentheses in a key argument."""
    if not tokens:
        return
    if len(tokens) == 1:
        token = tokens[0]
        if token.kind in ("string", "dynamic"):
            yield token
        elif token.kind == "group" and token.value == "(":
            yield from message_values(token.children)
        return
    if tokens[0].value == "switch" and tokens[-1].kind == "group":
        for arm in comma_fields(tokens[-1].children):
            arrow = next((i for i, token in enumerate(arm) if token.value == "=>"), None)
            if arrow is not None:
                yield from message_values(arm[arrow + 1:])
        return
    depth = 0
    start = None
    for i, token in enumerate(tokens):
        if token.kind != "code":
            continue
        if token.value == "?":
            if depth == 0:
                start = i
            depth += 1
        elif token.value == ":" and depth:
            depth -= 1
            if depth == 0:
                yield from message_values(tokens[start + 1:i])
                yield from message_values(tokens[i + 1:])
                return


def references(tokens, callbacks):
    """Yield references in actual call arguments and persisted reason maps."""
    calls = _SEMANTIC | callbacks
    for i, token in enumerate(tokens):
        if token.children:
            yield from references(token.children, callbacks)
        if i + 1 < len(tokens) and token.kind == "code" and token.value in calls:
            arguments = tokens[i + 1]
            if arguments.kind == "group" and arguments.value == "(":
                arguments = comma_fields(arguments.children)
                index = calls[token.value]
                if len(arguments) > index:
                    for value in message_values(arguments[index]):
                        yield token.value, value
        if token.kind == "string" and token.value == "reason_key" and i + 2 < len(tokens):
            if tokens[i + 1].kind == "code" and tokens[i + 1].value == ":":
                arguments = comma_fields(tokens[i + 2:])
                for value in message_values(arguments[0]):
                    yield "reason_key", value
        if token.kind == "string" and (reason := re.search(r"\breason_key\s*=\s*['\"](" + IDENTIFIER + r")[\"']", token.value)):
            yield "reason_key", Token(reason[1], "string")


def enum_members(tokens, name, argument=None):
    for i in range(len(tokens) - 2):
        if tokens[i].value == "enum" and tokens[i + 1].value == name:
            body = next(token for token in tokens[i + 2:] if token.kind == "group" and token.value == "{")
            end = next((j for j, token in enumerate(body.children) if token.value == ";"), len(body.children))
            members = []
            for field in comma_fields(body.children[:end]):
                if not field:
                    continue
                if argument is None:
                    members.append(field[0].value)
                    continue
                constructor = field[1] if len(field) > 1 else None
                if constructor is None or constructor.kind != "group" or constructor.value != "(":
                    raise ValueError(f"Expected constructor argument of enum {name}.{field[0].value}")
                args = comma_fields(constructor.children)
                values = list(message_values(args[argument])) if argument < len(args) else []
                if len(values) != 1 or values[0].kind != "string":
                    raise ValueError(f"Expected literal constructor argument of enum {name}.{field[0].value}")
                members.append(values[0].value)
            return members
    return []


def literal_members(tokens, first, *, mapping=False, number=False, loop=None):
    """Extract a source list or literal map keys using its first member."""
    def is_literal(token):
        return token.kind == "code" and token.value.isdecimal() if number else token.kind == "string"

    for index, token in enumerate(tokens):
        if not token.children:
            continue
        opening = "{" if mapping else "["
        children = token.children
        selected = loop is None or (index >= 3 and [item.value for item in tokens[index - 3:index]] == ["final", loop, "in"])
        if selected and token.kind == "group" and token.value == opening and is_literal(children[0]) and children[0].value == first:
            for entry in comma_fields(children):
                if entry and is_literal(entry[0]) and (mapping or len(entry) == 1):
                    yield entry[0].value
        else:
            yield from literal_members(children, first, mapping=mapping, number=number, loop=loop)
