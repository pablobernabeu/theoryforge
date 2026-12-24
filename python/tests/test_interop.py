"""read_dagitty() (API_SPEC.md section 35). The R suite (test-interop.R) mirrors these tests,
and the parity check compares the two readers on fixtures/edge/dagitty.cases.json."""
import pytest

import theoryforge as tf


def _edges(theory) -> set:
    return {(p["from"], p["to"], "associates" if p["relation"] == "associates" else "directed")
            for p in theory.data.get("propositions", [])}


def test_a_diagram_becomes_constructs_and_propositions():
    t = tf.read_dagitty('dag { a [exposure] a -> "b c" -> d; e <- a; a <-> d; f -> {a d} }')
    assert [c["id"] for c in t.data["constructs"]] == ["a", "b c", "d", "e", "f"]
    assert [(p["id"], p["from"], p["to"], p["relation"]) for p in t.data["propositions"]] == [
        ("p1", "a", "b c", "causes"), ("p2", "b c", "d", "causes"), ("p3", "a", "e", "causes"),
        ("p4", "a", "d", "associates"), ("p5", "f", "a", "causes"), ("p6", "f", "d", "causes")]
    assert t.data["maturity"] == "draft"
    assert t.data["provenance"] == [{"step": "1", "action": "tf_read_dagitty",
                                     "detail": "5 constructs, 6 propositions"}]
    # A diagram cannot supply definitions, so the theory does not validate yet.
    with pytest.raises(ValueError, match="construct\\[0\\] missing/empty definition"):
        t.validate()


@pytest.mark.parametrize("name", ["panic-network.theory.yaml", "modality-switching.theory.yaml"])
def test_the_causal_dag_export_reads_back_as_the_same_edges(name):
    t = tf.read(tf.example_path(name))
    back = tf.read_dagitty(t.diagram("causal_dag"))
    assert _edges(back) == _edges(t)


def test_arrows_take_the_relation_asked_for_and_refuse_what_theoryforge_cannot_hold():
    assert tf.read_dagitty("x -> y", relation="decreases").data["propositions"][0]["relation"] == \
        "decreases"
    with pytest.raises(ValueError, match="^read_dagitty requires relation to be one of causes, "
                                         "increases, decreases$"):
        tf.read_dagitty("x -> y", relation="mediates")
    with pytest.raises(ValueError, match=r"undirected edge \(--\)"):
        tf.read_dagitty("x -- y")


@pytest.mark.parametrize("mark", ["latent", "l", "unobserved", "u", '"latent"', "u=1",
                                  'label="a, b",u', 'label="a \\" b",u',
                                  'latent pos="0,1"', "exposure latent", "exposure\tu",
                                  'pos="0,1" u', 'latent\npos="0,1"', 'pos = "0,1" l',
                                  'pos="0,1"unobserved', '"lat" + "ent"'])
def test_every_mark_dagitty_reads_as_unobserved_keeps_the_variable_out_of_adjustment(mark):
    # dagitty reads latent, l, unobserved and u as one mark, and its own help page
    # writes 'z [unobserved]' and 'z[u]'. White space separates attributes as a comma
    # does. z is the only confounder of x and y, so no set of observed variables
    # identifies the effect.
    for code in (f"dag {{ x -> y ; x <- z -> y ; x [exposure] y [outcome] z [{mark}] }}",
                 f"dag {{ x -> y ; {{z [{mark}]}} -> {{x y}} }}"):
        t = tf.read_dagitty(code)
        assert {c["id"]: c.get("x_latent") for c in t.data["constructs"]} == \
            {"x": None, "y": None, "z": True}
        t.add_prediction("h1", "x affects y", "existence",
                         claim={"kind": "effect", "x": "x", "y": "y", "sign": "nonzero"})
        claim = tf.entailments(t)["claims"][0]
        assert claim["identified"] is False
        assert claim["adjustment"] is None


@pytest.mark.parametrize("code", ["dag { x -> y; x -> w; w [selected] }",
                                  "dag { x -> y; x -> w; w [s] }",
                                  "dag { x -> {y w [s]} }",
                                  'dag { x -> y; x -> w; w [selected pos="0,1"] }',
                                  "dag { x -> y; x -> w; w [exposure s] }"])
def test_both_marks_of_a_selected_variable_are_refused(code):
    with pytest.raises(ValueError, match="^read_dagitty cannot read a selected variable; "
                                         "theoryforge holds no selection on a variable$"):
        tf.read_dagitty(code)


@pytest.mark.parametrize("value", ["label=latent", "label = u", 'label="u l, s"', 'label="a" + "u"',
                                   "beta=\nl", "latent2 s2"])
def test_the_value_of_an_attribute_marks_nothing(value):
    # dagitty joins quoted texts with a plus sign, so 'label="a" + "u"' is one label.
    t = tf.read_dagitty(f"dag {{ x -> y ; x [{value}] y [{value}, exposure] }}")
    assert [c.get("x_latent") for c in t.data["constructs"]] == [None, None]


@pytest.mark.parametrize("name", ['said "yes"', '"', '5" screen', 'a\\"b', "a\\b", '"a" and "b"'])
def test_a_name_with_quotation_marks_reads_back_from_the_causal_dag_export(name):
    # DAGitty writes a quotation mark inside a quoted name as \", and so does the
    # view. A backslash before any other character stands for itself.
    t = tf.new_theory("q", "Q")
    t.add_construct(name, "A", "d")
    t.add_construct("y", "Y", "d")
    t.add_proposition("p1", name, "y", "increases")
    back = tf.read_dagitty(t.diagram("causal_dag")).data
    assert [c["id"] for c in back["constructs"]] == [name, "y"]
    assert [(p["from"], p["to"]) for p in back["propositions"]] == [(name, "y")]


def test_a_variable_associated_only_with_itself_reads_as_a_construct_outside_the_graph():
    # DAGitty writes z <-> z without complaint. The association adds nothing, so
    # z is no vertex, as in the R suite.
    t = tf.read_dagitty("dag { x -> y; z <-> z }")
    assert [p["relation"] for p in t.data["propositions"]] == ["causes", "associates"]
    assert t.implications()["constructs"] == ["x", "y"]


def test_read_dagitty_reads_ten_thousand_edges_and_keeps_each_once():
    # Two groups of 100 give 10000 edges, drawn again with the arrow reversed and
    # once more as an association. The R suite reads the same text.
    a = " ".join(f"a{i}" for i in range(100))
    b = " ".join(f'"b {i}"' for i in range(100))
    t = tf.read_dagitty(f'dag {{ {{{a}}} -> {{{b}}}; {{{b}}} <- {{{a}}}; a0 <-> "b 0"; a0 -> "b 0" }}')
    props = t.data["propositions"]
    assert len(t.data["constructs"]) == 200
    assert len(props) == 10001
    ends = [(p["from"], p["to"], p["relation"]) for p in props]
    assert ends[0] == ("a0", "b 0", "causes")
    assert ends[1] == ("a0", "b 1", "causes")
    assert ends[100] == ("a1", "b 0", "causes")
    assert ends[10000] == ("a0", "b 0", "associates")
    assert props[10000]["id"] == "p10001"
