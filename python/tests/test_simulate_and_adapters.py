"""simulate(), embedding_redundancy(), osf_push() and render_report()."""
import math

import pytest

import theoryforge as tf


def test_simulate_records_every_knob(panic_path):
    # Two runs differing only in k produce different numbers, so a record that
    # omitted k could not be reproduced from what it reports.
    t = tf.read(panic_path)
    r = t.simulate(steps=3, dt=0.2, k=0.75, damping=0.25, init=2.0)
    assert list(r) == ["states", "dt", "steps", "k", "damping", "init", "initial_state", "method",
                       "ignored", "assumed_positive", "opposed", "trajectory"]
    assert (r["dt"], r["steps"], r["k"], r["damping"], r["init"]) == (0.2, 3, 0.75, 0.25, 2.0)
    assert r["initial_state"] == [2.0, 2.0, 2.0]
    assert r["method"] == "exact"
    # At k = 1.5 the feedback loop grows fast enough for three Euler steps of
    # 0.2 to fall short of the exact solution by more than 5 per cent.
    with pytest.warns(UserWarning, match="depart from the exact solution"):
        other = t.simulate(steps=3, dt=0.2, k=1.5, damping=0.25, init=2.0, method="euler")
    assert other["trajectory"] != r["trajectory"]


def test_simulate_refuses_duplicate_construct_ids():
    # R indexed the first occurrence and Python the last, so the same file gave
    # two different trajectories.
    t = tf.new_theory("dupe", "Duplicated ids")
    t.add_construct("c1", "One", "d").add_construct("c1", "One again", "d")
    with pytest.raises(ValueError) as exc:
        t.simulate()
    assert str(exc.value) == "simulate requires unique construct ids; duplicate construct id: c1"


_STEPS_MSG = "simulate requires steps to be a whole number of at least 0"
_INIT_MSG = ("simulate requires init to be a finite number or a mapping from construct ids to "
             "finite numbers")


@pytest.mark.parametrize("knobs, message", [
    # R ran two steps for 2.5 and echoed 2.5, Python raised TypeError; R
    # stopped on -1 while Python returned one row; True ran one step in both.
    ({"steps": 2.5}, _STEPS_MSG),
    ({"steps": -1}, _STEPS_MSG),
    ({"steps": True}, _STEPS_MSG),
    ({"steps": float("nan")}, _STEPS_MSG),
    ({"steps": float("inf")}, _STEPS_MSG),
    ({"steps": "3"}, _STEPS_MSG),
    # A negative dt was accepted by both; NaN gave NaN rows in R and a raw
    # ValueError from rnd() in Python.
    ({"dt": 0}, "simulate requires dt to be a finite number greater than 0"),
    ({"dt": -0.1}, "simulate requires dt to be a finite number greater than 0"),
    ({"dt": float("nan")}, "simulate requires dt to be a finite number greater than 0"),
    ({"dt": float("inf")}, "simulate requires dt to be a finite number greater than 0"),
    ({"dt": True}, "simulate requires dt to be a finite number greater than 0"),
    ({"k": float("nan")}, "simulate requires k to be a finite number"),
    ({"k": float("-inf")}, "simulate requires k to be a finite number"),
    ({"k": "1"}, "simulate requires k to be a finite number"),
    ({"damping": float("nan")}, "simulate requires damping to be a finite number"),
    ({"damping": None}, "simulate requires damping to be a finite number"),
    # R recycled init = c(1, 2, 3) into nine-value rows; Python raised TypeError.
    ({"init": [1.0, 2.0, 3.0]}, _INIT_MSG),
    ({"init": float("nan")}, _INIT_MSG),
    ({"init": False}, _INIT_MSG),
    ({"init": "1"}, _INIT_MSG),
    # A mapping needs finite numbers under nonempty string keys, which is all
    # an R name can be.
    ({"init": {"c_arousal": float("inf")}}, _INIT_MSG),
    ({"init": {"c_arousal": True}}, _INIT_MSG),
    ({"init": {"c_arousal": "1"}}, _INIT_MSG),
    ({"init": {"": 1.0}}, _INIT_MSG),
    ({"init": {1: 1.0}}, _INIT_MSG),
])
def test_simulate_refuses_invalid_knobs(panic_path, knobs, message):
    # The R suite asserts the same messages for the same knobs.
    t = tf.read(panic_path)
    with pytest.raises(ValueError) as exc:
        t.simulate(**knobs)
    assert str(exc.value) == message


def test_simulate_accepts_whole_steps_of_any_integral_type(panic_path):
    np = pytest.importorskip("numpy")
    t = tf.read(panic_path)
    ref = t.simulate(steps=3)["trajectory"]
    # An integral float runs as many steps as the integer and is echoed as given.
    r = t.simulate(steps=3.0)
    assert r["trajectory"] == ref and r["steps"] == 3.0 and isinstance(r["steps"], float)
    # numpy integers are not int but are numbers.Integral.
    assert t.simulate(steps=np.int64(3))["trajectory"] == ref
    assert t.simulate(steps=0)["trajectory"] == [[1.0, 1.0, 1.0]]


def test_simulate_stops_with_the_step_and_state_where_it_diverges(panic_path):
    # Within the app's own ranges. Python raised OverflowError from rnd() at
    # step 228, where 1e6 times the state first exceeds the double range, and
    # R returned rows of Inf and then NaN. Both twins now stop at that step.
    t = tf.read(panic_path)
    with pytest.raises(ValueError) as exc:
        t.simulate(steps=240, dt=2, k=10, damping=0, init=10, method="euler")
    assert str(exc.value) == (
        "simulate diverged at step 228: state 'c_arousal' is not finite; reduce dt or k"
    )
    # One step fewer runs to completion with every value finite, and warns
    # that the Euler steps have left the exact solution.
    with pytest.warns(UserWarning, match="depart from the exact solution"):
        r = t.simulate(steps=227, dt=2, k=10, damping=0, init=10, method="euler")
    assert len(r["trajectory"]) == 228


@pytest.mark.parametrize("method", ["euler", "exact"])
@pytest.mark.parametrize("steps", [0, 10])
def test_simulate_checks_the_initial_state_for_divergence(panic_path, method, steps):
    # An init of 1e303 is finite and passes the knob checks, but a million
    # times it is not, so rnd() raised OverflowError on row 0, while R wrote a
    # row of Inf with steps = 0 and otherwise stopped at step 1, blaming dt or
    # k. Both twins now test row 0 as they test every update, and name the
    # only knob that shapes it. The R suite asserts the same message.
    t = tf.read(panic_path)
    for init in (1e303, -1e303):
        with pytest.raises(ValueError) as exc:
            t.simulate(steps=steps, init=init, method=method)
        assert str(exc.value) == (
            "simulate diverged at step 0: state 'c_arousal' is not finite; reduce init"
        )
    # An init whose scaled form stays finite runs as before.
    assert t.simulate(steps=0, init=1e300, method=method)["trajectory"] == [[1e300] * 3]


def test_simulate_sums_each_product_left_to_right():
    # CPython 3.12+'s sum() compensates rounding error, while R adds the
    # products left to right, so in fast-growing regimes the twins drifted
    # apart beyond the 1e-9 parity tolerance (421 of this run's values). R and
    # a left fold give -69972264.681408 here, compensated sum() ...409, so the
    # value is compared exactly, on every Python version CI runs. The method
    # is named so that the test keeps checking the Euler sums once the default
    # changes. The R suite asserts the same value with expect_identical().
    t = tf.new_theory("fb", "Feedback")
    for c in "abcde":
        t.add_construct(c, c.upper(), "d")
    edges = [("a", "b", "increases"), ("b", "c", "causes"), ("c", "a", "increases"),
             ("a", "c", "increases"), ("a", "d", "increases"), ("b", "d", "increases"),
             ("c", "d", "decreases"), ("e", "d", "increases"), ("d", "a", "decreases"),
             ("d", "e", "increases")]
    for i, (f, to, rel) in enumerate(edges, 1):
        t.add_proposition(f"p{i}", f, to, rel)
    with pytest.warns(UserWarning, match="depart from the exact solution"):
        r = t.simulate(steps=500, k=1, dt=0.1, method="euler")
    assert r["trajectory"][341][3] == -69972264.681408


def test_simulate_deterministic(panic_path):
    r = tf.read(panic_path).simulate(steps=5, dt=0.1)
    assert r["states"] == ["c_arousal", "c_perceived_threat", "c_avoidance"]
    assert len(r["trajectory"]) == 6  # steps + 1
    assert r["trajectory"][0] == [1.0, 1.0, 1.0]
    assert tf.read(panic_path).simulate(steps=5, dt=0.1) == r  # deterministic


def test_simulate_inert_when_uncoupled(weak_path):
    # weak-demo's only proposition is associative (sign 0) -> pure damping decay, equal states
    r = tf.read(weak_path).simulate(steps=3)
    last = r["trajectory"][-1]
    assert last[0] == last[1]  # both constructs decay identically


def test_embedding_redundancy_with_fake_embedder(weak_path):
    vocab = ["drive", "internal", "goals", "act", "person"]

    def embed(s):
        s = s.lower()
        return [float(s.count(w)) for w in vocab]

    rows = tf.read(weak_path).embedding_redundancy(embed)
    assert rows and "cosine" in rows[0]
    assert {rows[0]["a"], rows[0]["b"]} == {"k_motivation", "k_drive"}


def test_embedding_redundancy_reads_numpy_vectors_as_the_numbers_they_hold():
    # The cosine was computed in the vector's own type, so half-precision vectors
    # gave an infinite cosine and int8 ones overflowed.
    np = pytest.importorskip("numpy")
    t = tf.new_theory("t", "T")
    t.add_construct("c1", "One", "one").add_construct("c2", "Two", "two")

    def rows(vecs, dtype, **kwargs):
        return t.embedding_redundancy(lambda d: np.array(vecs[d], dtype=dtype), **kwargs)

    signed = {"one": [0.6, 0.8], "two": [0.8, -0.5]}
    assert rows(signed, np.float64) == [{"a": "c1", "b": "c2", "cosine": 0.0848, "flag": "ok"}]
    # float16 holds each entry to about three digits, and the cosine of the
    # entries it holds is computed in full.
    half = {d: [float(np.float16(x)) for x in v] for d, v in signed.items()}
    want = t.embedding_redundancy(lambda d: half[d])
    assert want[0]["cosine"] == pytest.approx(0.0848, abs=1e-3)
    for dtype in (np.float16, np.float32):
        assert rows(half, dtype) == want
    whole = {"one": [100, 20], "two": [90, 30]}
    for dtype in (np.int8, np.uint8, np.int64, np.float16):
        got = rows(whole, dtype)
        assert got == [{"a": "c1", "b": "c2", "cosine": 0.992278, "flag": "review"}]
        assert type(got[0]["cosine"]) is float
    # The threshold is read as a number too. In half precision, 0.0849 is 0.08489990,
    # which the cosine of 0.084885 does not reach, although it rounds to it there.
    assert rows(half, np.float64, threshold=np.float16(0.0849))[0]["flag"] == "ok"


def test_embedding_redundancy_refuses_unequal_length_vectors():
    # R recycled the shorter vector and Python truncated the longer, two
    # confident wrong cosines from the same embedder. The R suite asserts the
    # same message.
    t = tf.new_theory("t", "T")
    t.add_construct("c1", "One", "one two").add_construct("c2", "Two", "three")
    vecs = {"one two": [1.0, 2.0], "three": [1.0, 2.0, 3.0]}
    with pytest.raises(ValueError) as exc:
        t.embedding_redundancy(lambda d: vecs[d])
    assert str(exc.value) == (
        "embedding_redundancy requires equal-length nonempty embedding vectors; "
        "constructs c1 and c2 have lengths 2 and 3"
    )


def test_osf_push_dry_run(panic_path):
    out = tf.read(panic_path).osf_push()
    assert out["dry_run"] is True
    assert out["request"]["filename"] == "panic-network-2026.dossier.md"
    assert out["request"]["method"] == "PUT"


def test_osf_push_filename_falls_back_when_id_is_null_or_empty():
    # A null id must not stringify into 'None.dossier.md' (nor an empty one
    # into '.dossier.md'); R falls back to 'theory.dossier.md' in both cases.
    for d in ({"id": None, "title": "T"}, {"id": "", "title": "T"}, {"title": "T"}):
        out = tf.Theory(dict(d)).osf_push()
        assert out["request"]["filename"] == "theory.dossier.md"


def test_osf_push_percent_encodes_filename(panic_path):
    # Mirrors the R tf_osf_push test so the dry-run request dicts stay
    # parity-identical for filenames with reserved characters.
    out = tf.read(panic_path).osf_push(node="abc12", filename="my theory&notes.md")
    assert "name=my%20theory%26notes.md" in out["request"]["url"]
    assert out["request"]["filename"] == "my theory&notes.md"


def test_render_report_writes_qmd(panic_path, tmp_path):
    p = tf.read(panic_path).render_report(tmp_path / "report")
    assert p.endswith(".qmd")
    text = open(p, encoding="utf-8").read()
    assert text.startswith('---\ntitle: "theoryforge dossier: Network theory of panic disorder"')
    assert "## Checklist\n" in text
    # The text of each heading is escaped as Markdown text (API_SPEC.md section 23).
    assert "# Preregistration\\: Network theory of panic disorder" in text


def test_embedding_redundancy_refuses_a_vector_without_a_direction_and_a_bad_threshold():
    # A NaN gave a cosine of NaN flagged 'ok', and an all-zero vector a cosine
    # of 0 for identical definitions. The R suite asserts the same messages.
    t = tf.new_theory("t", "T")
    t.add_construct("c1", "One", "one").add_construct("c2", "Two", "two")
    # A norm that underflows to 0 or overflows to an infinity is refused too,
    # although every entry is finite.
    for bad in ([math.nan, 1.0], [0.0, 0.0], [math.inf, 1.0], ["0.5", 1.0], [1e-200, 1e-200],
                [1e200, 1e200]):
        vecs = {"one": [1.0, 1.0], "two": bad}
        with pytest.raises(ValueError) as exc:
            t.embedding_redundancy(lambda d, vecs=vecs: vecs[d])
        assert str(exc.value) == ("embedding_redundancy requires finite, nonzero embedding "
                                  "vectors; the vector of construct c2 is not")
    for threshold in ("0.5", 1.5, math.nan):
        with pytest.raises(ValueError, match="^embedding_redundancy requires a threshold from -1 to 1$"):
            t.embedding_redundancy(lambda d: [1.0, 2.0], threshold=threshold)
