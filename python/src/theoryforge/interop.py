"""Reading a causal diagram written for DAGitty (API_SPEC.md section 35).

R's ``interop.R`` holds the same reader, token for token.
"""
from __future__ import annotations

import re

from .core import Theory

# The relations an arrow can take on import: the directed relations of the
# relation table that relate two constructs and need no third.
_ARROW_RELATIONS = ("causes", "increases", "decreases")
# The characters that end a name written without quotation marks, and the
# white space, ASCII only so that R reads it alike.
_SPECIAL = set('{}[]";=,<>-@')
_SPACE = set(" \t\n\r\f\v")
_GRAPH_TYPES = ("dag", "pdag", "mag", "pag", "graph", "digraph")
# The names DAGitty reads for the two marks that matter here, its short forms
# included. The first set marks a variable as unobserved, the second as held
# fixed by selection.
_LATENT = {"latent", "l", "unobserved", "u"}
_SELECTED = {"selected", "s"}
# Ancestral graphs carry edge marks and a meaning theoryforge has no relation
# for. A graph type is read before the text is split into tokens, so that the
# marks themselves do not decide the message.
_REFUSED_TYPE = re.compile(r"[ \t\n\r\f\v]*(mag|pag)[ \t\n\r\f\v]*([A-Za-z0-9_.]+[ \t\n\r\f\v]*)?\{")


def _fail(message: str) -> ValueError:
    return ValueError("read_dagitty " + message)


def _closing_quote(text: str, start: int) -> int:
    """The index of the quotation mark that closes the quoted text from ``start``, or -1.

    A mark after a backslash belongs to the text, since ``\\"`` is how DAGitty
    writes one there.
    """
    end = text.find('"', start)
    while end > 0 and text[end - 1] == "\\":
        end = text.find('"', end + 1)
    return end


def _tokens(text: str) -> list[tuple[str, str]]:
    """The tokens of ``text`` as ``(kind, value)`` pairs.

    The kinds are ``name`` (a quoted name loses its quotation marks, and ``\\"``
    inside it becomes ``"``), ``edge`` (``->``, ``<-``, ``<->`` or ``--``),
    ``{``, ``}``, ``=`` and ``attrs`` (a bracketed attribute list, kept
    whole). A semicolon or a comma separates like white space.
    """
    out: list[tuple[str, str]] = []
    i, n = 0, len(text)
    while i < n:
        ch = text[i]
        if ch in _SPACE or ch in ";,":
            i += 1
        elif ch == '"':
            end = _closing_quote(text, i + 1)
            if end < 0:
                raise _fail("found an unclosed quotation mark")
            out.append(("name", text[i + 1:end].replace('\\"', '"')))
            i = end + 1
        elif ch == "[":
            depth, j = 0, i
            while j < n:
                if text[j] == '"':
                    close = _closing_quote(text, j + 1)
                    if close < 0:
                        raise _fail("found an unclosed quotation mark")
                    j = close
                elif text[j] == "[":
                    depth += 1
                elif text[j] == "]":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            if j >= n:
                raise _fail("found an unclosed attribute list")
            out.append(("attrs", text[i:j + 1]))
            i = j + 1
        elif text.startswith("<->", i):
            out.append(("edge", "<->"))
            i += 3
        elif text.startswith("->", i) or text.startswith("<-", i) or text.startswith("--", i):
            out.append(("edge", text[i:i + 2]))
            i += 2
        elif ch in "{}=":
            out.append((ch, ch))
            i += 1
        elif ch in "<>-]@":
            raise _fail(f"cannot read '{ch}' at character {i + 1}")
        else:
            j = i
            while j < n and text[j] not in _SPACE and text[j] not in _SPECIAL:
                j += 1
            out.append(("name", text[i:j]))
            i = j
    return out


def _attr_keys(attrs: str) -> list[str]:
    """The keys of a bracketed attribute list, such as ``latent`` and ``pos`` in ``[latent,pos="0,1"]``.

    An attribute is a key, or a key, ``=`` and a value, read as DAGitty reads
    them. White space or a semicolon ends either as a comma does, and may stand
    beside ``=``. The end of quoted text ends them too, unless ``+`` joins more
    quoted text to it, and so does a ``-``, which only begins a word.
    """
    text = attrs[1:-1]

    def past_space(i: int) -> int:
        while i < len(text) and (text[i] in _SPACE or text[i] == ";"):
            i += 1
        return i

    keys, is_value = [], False
    i = past_space(0)
    while i < len(text):
        if text[i] in ",=":
            is_value = text[i] == "="
            i = past_space(i + 1)
            continue
        if text[i] == '"':
            word = ""
            while True:
                end = _closing_quote(text, i + 1)
                word += text[i + 1:end]
                i = past_space(end + 1)
                more = past_space(i + 1) if text.startswith("+", i) else i
                if more == i or not text.startswith('"', more):
                    break
                i = more
        else:
            start = i
            i += 1
            while i < len(text) and text[i] not in _SPACE and text[i] not in ',;="-':
                i += 1
            word = text[start:i]
            i = past_space(i)
        if word and not is_value:
            keys.append(word)
        is_value = False
    return keys


def _body(tokens: list[tuple[str, str]]) -> list[tuple[str, str]]:
    """The statements of the graph: inside the braces after a graph type, or all of it."""
    if not (tokens and tokens[0][0] == "name" and tokens[0][1] in _GRAPH_TYPES):
        return tokens
    k = 1
    if k < len(tokens) and tokens[k][0] == "name":
        k += 1
    if k >= len(tokens) or tokens[k][0] != "{":
        return tokens
    depth = 0
    for end in range(k, len(tokens)):
        if tokens[end][0] == "{":
            depth += 1
        elif tokens[end][0] == "}":
            depth -= 1
            if depth == 0:
                if end != len(tokens) - 1:
                    raise _fail("cannot read anything after the graph's closing brace")
                return tokens[k + 1:end]
    raise _fail("found an unclosed brace")


def read_dagitty(text: str, id: str = "dagitty-import",
                 title: str = "Causal diagram imported from DAGitty",
                 relation: str = "causes") -> Theory:
    """A theory holding the constructs and relations of a DAGitty diagram.

    ``text`` is model code as DAGitty writes it, such as
    ``dag { x -> m -> y; x <-> y }``, with or without the graph type and its
    braces. Each variable becomes a construct whose id and label are its name,
    in order of first appearance, and whose definition is left empty for the
    author to write. Each arrow becomes a proposition: ``a -> b`` and
    ``b <- a`` relate ``a`` to ``b`` by ``relation``, ``causes`` by default or
    ``increases`` or ``decreases`` when every arrow has that sign, and
    ``a <-> b`` is an association, a common cause the diagram leaves
    unexplained. A chain such as ``a -> b -> c`` gives one proposition per
    arrow, and a group in braces, as in ``a -> {b c}``, one per member.
    Propositions are numbered ``p1``, ``p2`` and so on in order of
    appearance, and a repeated edge is kept once. Bracketed attributes such
    as ``[exposure]``, ``[latent]`` or ``pos="0,1"``, and graph settings such
    as ``bb="0,0,1,1"``, are read and ignored, except that a variable marked
    as unobserved, which DAGitty reads from ``[latent]``, ``[unobserved]``,
    ``[l]`` or ``[u]``, keeps the mark as ``x_latent: true``. It stays a
    construct whose relations the theory states. ``entailments()`` never
    adjusts for it, while ``implications()`` may write a statement that holds
    it fixed, which needs a measure of it before data can test it.
    ``diagram("causal_dag")`` writes the mark back.

    The theory is at ``draft`` maturity and records the import in its
    provenance. It does not pass validation until each construct has a
    definition, which a diagram cannot supply. ``theory.diagram("causal_dag")``
    writes the propositions back as DAGitty code.

    References:
        Textor, J., van der Zander, B., Gilthorpe, M. S., Liśkiewicz, M., &
        Ellison, G. T. H. (2016). Robust causal inference using directed
        acyclic graphs: The R package 'dagitty'. International Journal of
        Epidemiology, 45(6), 1887-1894. https://doi.org/10.1093/ije/dyw341

    Raises:
        ValueError: when ``relation`` is not ``causes``, ``increases`` or
            ``decreases``, when the diagram holds an undirected edge (``--``),
            which theoryforge has no relation for, or is a MAG or a PAG, whose
            edge marks it cannot hold, when a variable is marked
            ``[selected]`` or ``[s]``, when an edge lacks a variable at one
            end, and when a quotation mark, an attribute list or a brace is
            left open.
    """
    if not isinstance(relation, str) or relation not in _ARROW_RELATIONS:
        raise _fail("requires relation to be one of " + ", ".join(_ARROW_RELATIONS))
    if not isinstance(text, str):
        raise TypeError("read_dagitty requires the model code as a string")
    refused = _REFUSED_TYPE.match(text)
    if refused:
        raise _fail(f"reads dag and pdag diagrams, not a {refused.group(1)}")
    tokens = _body(_tokens(text))

    # Each list keeps the order in which its entries first appear, and the set
    # beside it answers whether an entry is already there.
    names: list[str] = []
    named: set[str] = set()
    latent: set[str] = set()
    edges: list[tuple[str, str, str]] = []
    joined: set[tuple[str, str, str]] = set()

    def declare(name: str) -> None:
        if name not in named:
            named.add(name)
            names.append(name)

    def mark(members: list[str], keys: list[str]) -> None:
        """Apply the attribute keys of a variable, or of the group, to ``members``."""
        if not _SELECTED.isdisjoint(keys):
            raise _fail("cannot read a selected variable; theoryforge holds no selection "
                        "on a variable")
        if not _LATENT.isdisjoint(keys):
            latent.update(members)

    def group(k: int) -> tuple[list[str], int, list[str]]:
        """The variables of the group that starts at token ``k``, the next token's
        index and the keys of the attribute lists that follow it."""
        if k < len(tokens) and tokens[k][0] == "name":
            members = [tokens[k][1]]
            k += 1
        elif k < len(tokens) and tokens[k][0] == "{":
            members = []
            k += 1
            while k < len(tokens) and tokens[k][0] != "}":
                if tokens[k][0] == "name":
                    members.append(tokens[k][1])
                elif tokens[k][0] == "attrs":
                    # Inside the braces, a list belongs to the variable before it.
                    mark(members[-1:], _attr_keys(tokens[k][1]))
                else:
                    raise _fail("can read only variables inside a group in braces")
                k += 1
            if k >= len(tokens):
                raise _fail("found an unclosed brace")
            k += 1
        else:
            raise _fail("found an edge without a variable at one end")
        keys: list[str] = []
        while k < len(tokens) and tokens[k][0] == "attrs":
            keys += _attr_keys(tokens[k][1])
            k += 1
        for m in members:
            declare(m)
        return members, k, keys

    k = 0
    while k < len(tokens):
        kind = tokens[k][0]
        if kind == "name" and k + 1 < len(tokens) and tokens[k + 1][0] == "=":
            # A graph setting such as bb="0,0,1,1": its value is skipped.
            k += 3
            continue
        if kind == "edge":
            raise _fail("found an edge without a variable at one end")
        if kind in ("}", "="):
            raise _fail(f"cannot read '{tokens[k][1]}' here")
        if kind == "attrs":
            k += 1
            continue
        left, k, keys = group(k)
        if not (k < len(tokens) and tokens[k][0] == "edge"):
            # A variable declared on its own carries its own attributes.
            mark(left, keys)
        while k < len(tokens) and tokens[k][0] == "edge":
            op = tokens[k][1]
            if op == "--":
                raise _fail("cannot read an undirected edge (--); theoryforge holds directed "
                            "edges (->, <-) and associations (<->)")
            right, k, _ = group(k + 1)
            for a in left:
                for b in right:
                    edge = ((a, b, relation) if op == "->" else (b, a, relation) if op == "<-"
                            else (a, b, "associates"))
                    if edge not in joined:
                        joined.add(edge)
                        edges.append(edge)
            left = right

    theory = Theory({
        "schema_version": "1.1",
        "id": id,
        "title": title,
        "maturity": "draft",
        "constructs": [{"id": nm, "label": nm, "definition": "",
                        **({"x_latent": True} if nm in latent else {})} for nm in names],
        "propositions": [{"id": f"p{i}", "from": a, "to": b, "relation": rel}
                         for i, (a, b, rel) in enumerate(edges, start=1)],
        "provenance": [{"step": "1", "action": "tf_read_dagitty",
                        "detail": f"{len(names)} constructs, {len(edges)} propositions"}],
    })
    return theory
