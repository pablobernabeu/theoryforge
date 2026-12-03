# theoryforge (R)

Psychological theories are mostly stated in words, and a verbal theory
often leaves unclear what it asserts. Its constructs are loosely
defined, its predictions seldom say which result would count against
them, and a failed test can be absorbed by an assumption added after the
fact (Meehl, 1990; Scheel et al., 2021). theoryforge holds a theory as a
YAML or JSON file with a fixed schema: its constructs and their
measures, the propositions that relate them, the predictions derived
from those propositions, its auxiliary assumptions, its rival accounts
and its record of tests. From that file, the package computes what can
be checked mechanically.

It checks how completely the theory file states what a 12-item checklist
asks for, and it reads the propositions as a causal graph, from which it
derives the conditional independencies the graph implies and whether the
graph entails each claim the theory states. It compares the theory with
a rival account or with an earlier version of itself, grades how risky
each prediction’s claim is before data and how severely a recorded test
probed it, and writes the theory and hypotheses sections of a
preregistration and a dossier for reviewers. A literature layer maps a
bibliographic corpus into keyword themes and shows which of them share
words with the theory and its rivals.

These are checks of what the file states, and none of them shows that a
theory is true. The checklist score describes how completely the file
states what checklist 3.1 asks for. Most items read whether a field is
filled in or how a prediction is labelled, and stated claims are checked
against the causal graph. Test outcomes are read only by the parsimony
item, the weights are conventions, and no study has established what
difference between two scores is meaningful. The score does not show
that the theory is true or well reasoned. Since the weights are
conventions, the report also gives the lowest and highest score with
equal weights or with one weight halved or doubled. The causal reading
assumes that the propositions state every direct relation among the
constructs, with an association for each common cause they leave
unnamed. A word that a theory shares with a literature theme does not
show that the theory accounts for what the theme’s records report.

## Installation

theoryforge is on
[CRAN](https://CRAN.R-project.org/package=theoryforge). Beyond base R,
it needs only jsonlite and yaml:

``` r

install.packages("theoryforge")
```

The development version installs from GitHub, from the package’s
subdirectory of the
[repository](https://github.com/pablobernabeu/theoryforge) it shares
with the Python package:

``` r

# install.packages("remotes")
remotes::install_github("pablobernabeu/theoryforge", subdir = "r/theoryforge")
```

## Quick start

The package includes four example theories and two literature corpora,
and
[`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md)
gives the path of each, so the code below runs straight after
installation. It builds a small theory, checks it and asks what its
causal graph says, then takes a bundled theory of panic disorder through
the rest of the workflow.

``` r

library(theoryforge)

# Build a small theory. Each builder records its step in the provenance.
theory <- tf_theory("panic_demo", "A demonstration theory of panic") |>
  tf_add_construct("arousal", "Physiological arousal",
                   "bodily signs of sympathetic activation",
                   measurement = "heart_rate", boundary_conditions = "adults") |>
  tf_add_construct("threat", "Perceived threat",
                   "appraisal of bodily sensations as dangerous",
                   measurement = "bsiq", boundary_conditions = "adults") |>
  tf_add_proposition("p1", "arousal", "threat", "increases",
                     mechanism = "rising arousal is read as evidence of danger") |>
  tf_add_prediction("pred1", "Higher arousal raises perceived threat.", "directional",
                    derives_from = "p1",
                    claim = list(kind = "effect", x = "arousal", y = "threat",
                                 sign = "positive"))
tf_validate(theory, full = TRUE)  # stops with every problem it finds

# Run the checklist and list the items that do not pass.
report <- tf_check(theory)
report[c("aggregate_score", "aggregate_range", "gate")]
status <- vapply(report$items, `[[`, "", "status")
names(status) <- vapply(report$items, `[[`, "", "id")
status[status %in% c("warn", "fail")]

# Ask what the causal graph of the propositions says of the claim.
tf_entailments(theory)$claims[[1]]$verdict

# The bundled panic network has a feedback loop, so its implied independencies are
# read by sigma-separation. Its amended version is appraised against it.
v1 <- tf_read(tf_example_path("panic-network.theory.yaml"))
v2 <- tf_read(tf_example_path("panic-network-2026-v2.theory.yaml"))
implied <- tf_implications(v1, cycles = "sigma")$implications
vapply(implied, `[[`, "", "statement")
tf_appraise_amendment(v2, v1)$verdict

# Prepare a test: the riskiness of each claim's form, then the theory and hypotheses
# sections of a preregistration, in Markdown.
tf_severity(v1)
cat(tf_preregister(v1, cycles = "sigma"))

# Set the theory's words against the themes of the demonstration corpus.
corpus <- tf_read_corpus(tf_example_path("panic-corpus.yaml"))
themes <- tf_landscape(v1, corpus)$themes
data.frame(theme = vapply(themes, `[[`, "", "id"),
           status = vapply(themes, `[[`, "", "status"))
```

The items that warn or fail name what the theory has not yet stated.
Precision asks for point or interval claims whose bounds state the
region they allow, risk_severity for claims whose form forbids more
outcomes, diagnosticity for a rival that a prediction tells apart from
the theory and formalisation for a formal model. The gate blocks only
when a blocker item (falsifiability or derivation_chain) fails, and
never for a theory at draft maturity. A theory of your own is read with
[`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md)
from the path of its YAML or JSON file. The [Get
started](https://pablobernabeu.github.io/theoryforge/r/articles/theoryforge.html)
article introduces the workflow at more length.

## Functions by stage of the workflow

The [reference
index](https://pablobernabeu.github.io/theoryforge/r/reference/)
documents each function.

### Build

[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
starts a theory, and the `tf_add_*()` builders add constructs,
propositions, predictions, phenomena, auxiliary assumptions,
alternatives, evidence and test outcomes, each recording its step in the
theory’s provenance.
[`tf_set_formal_model()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_set_formal_model.md)
records a formal model. Each builder returns a modified copy and leaves
its input as it was.
[`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md)
and
[`tf_write()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_write.md)
read and write YAML or JSON, and
[`tf_read_dagitty()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_dagitty.md)
makes a theory of a causal diagram drawn in DAGitty, whose constructs
then need definitions.
[`tf_content_hash()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_content_hash.md)
gives the SHA-256 digest of the theory’s content, which the
preregistration and the dossier carry so that a reader can confirm which
file they describe.
[`tf_example_names()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_names.md)
and
[`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md)
list and locate the bundled examples.

### Check

[`tf_validate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_validate.md)
checks the fields the schema requires and their allowed values, and with
`full = TRUE` also every type, reference, claim and unknown field.
[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
runs the checklist. Each of its 12 items has a status, a score and a
weight, and the report adds the checklist score, a weighted mean of the
item scores, its range with equal weights or one weight halved or
doubled and a gate that blocks when a blocker item fails.
[`tf_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_report.md)
gives the same as JSON or as an HTML fragment.
[`tf_redundancy_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_redundancy_check.md)
flags a pair of constructs when their definitions are near duplicates,
when one definition is contained in the other, when the two carry the
same label or when every measure of one is listed for the other.
[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
compares definitions with an embedding model that you supply. The
checklist reads what the file states. It cannot judge whether a
definition is apt or a mechanism plausible, and a lexical screen misses
a definition reworded into other words.

### Derive and compare

[`tf_implications()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_implications.md)
reads the propositions as a causal graph, with directed relations as
arrows and associations as unexplained covariance, and lists the
conditional independencies the graph implies. It refuses a graph with a
feedback loop unless `cycles = "sigma"`, which reads the graph by
sigma-separation. Those statements hold if each loop settles to a unique
equilibrium. The statements concern constructs. A conditional
independence tested on fallible measures is rejected too often, so a
latent-variable model is the better test.
[`tf_entailments()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_entailments.md)
reads each claim of a prediction or phenomenon against the graph and
says whether the graph entails it, contradicts it or leaves it open. For
an effect that no feedback loop reaches, it also says whether adjusting
for some of the constructs identifies the effect in observational data
and names a minimal such set.
[`tf_equivalent_models()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_equivalent_models.md)
lists the causal directions that no test of conditional independence can
settle.
[`tf_discriminate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_discriminate.md)
sets the theory against a rival, either an alternative that states its
own propositions or another theory, and lists the claims, independencies
and signs that would tell the two apart.
[`tf_appraise_amendment()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_appraise_amendment.md)
compares two versions of a theory and calls the amendment progressive or
degenerating by fixed rules that borrow the terms of Lakatos (1970), or
neutral, the package’s label for one that meets neither rule. The
verdict holds only if what the two versions declare is true.
[`tf_simulate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_simulate.md)
runs the construct network as one linear dynamical system consistent
with the signs the propositions state, with one coupling gain and
unsigned relations taken as positive. Whether a feedback loop grows or
settles is set by the gain against the damping, which the theory does
not state, and the trajectory is not fitted to data.

### Test

[`tf_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_severity.md)
grades each prediction by the form of its claim before data, from an
existence claim, which forbids least, to a point claim.
[`tf_compile_sem()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_compile_sem.md)
writes lavaan model syntax, with a labelled path for each directed
relation, the sign each states as a comment, a definition of each effect
that a claim concerns and a note on identification.
[`tf_preregister()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_preregister.md)
writes the theory and hypotheses sections of a preregistration in
Markdown, with the sampling plan the file records, the implied
independencies and, for each hypothesis, its claim, adjustment set and
rivals. The study design, the analysis plan and the inference criteria
are left to the author. Once a test outcome records an estimate and its
standard error,
[`tf_post_data_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_post_data_severity.md)
computes how severely a bounded prediction passed (Mayo & Spanos, 2006),
the minimum over two bounds being the package’s own extension. It uses a
normal approximation, which overstates the severity of an estimate
inside the region when the standard error comes from a small sample, and
it does not account for selection.

### Document

[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
writes ten views of a theory as Graphviz DOT, DAGitty code or SVG: the
nomological network, the causal graph, the provenance, a roadmap of the
checklist items still to meet, the pipeline from predictions to test
results, the theory’s constructs, scope and rivals, the workflow from
constructs to tests, the overlap of construct scopes, the checklist and
the riskiness of each prediction.
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
draws a view in the viewer, or returns it as SVG with `as = "svg"`. Its
DOT views need the suggested package DiagrammeR, and SVG output also
DiagrammeRsvg.
[`tf_dossier()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_dossier.md)
gathers the checklist, the severities, the test record, the causal
reading, the rivals, the provenance and the preregistration in one
Markdown document for reviewers.
[`tf_render_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_report.md)
wraps the dossier in a Quarto document, and
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
deposits it in an OSF project, as a dry run unless asked otherwise.

### Literature

[`tf_read_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_corpus.md)
reads a corpus of bibliographic records.
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
maps keyword co-occurrence, themes and co-citation. Its default method
takes connected components, which join most keywords of a real corpus
into one theme, so it warns when that happens. The `"simple_centres"`
method forms bounded themes and places each on the strategic diagram by
its centrality and density (Coulter et al., 1998).
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
marks each theme under-theorised, covered or crowded by how many of the
theory and its registered rivals share a word with it, and names the
words.
[`tf_lit_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_lit_diagram.md)
draws the co-occurrence, co-citation and landscape maps.
[`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
lists the DOIs among a set of candidates that the theory does not yet
cite.
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md),
the only function of the literature layer that needs a network
connection, assembles a corpus from OpenAlex. The match of words is
lexical. It shows that a theme and an account use a word in common, and
it misses an account that names the same idea in other words.

### Apps

The [R app](https://pablobernabeu.github.io/theoryforge/apps/r/) runs
this package in the browser through
[webR](https://docs.r-wasm.org/webr/latest/), with nothing to install,
and the [Python
app](https://pablobernabeu.github.io/theoryforge/apps/py/) runs the
Python package through Pyodide. Each has a theory editor, with forms
beside the YAML source, and runs the package’s operations on the theory,
from the checklist to the literature map. Every result comes with the R
or Python code that reproduces it, and every figure can be saved as SVG
or PNG.

## Two languages, one specification

The [Python
package](https://pablobernabeu.github.io/theoryforge/python/) of the
same name offers the same functions. Each Python name drops the prefix
`tf_`, so
[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
is `check()`, except that
[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
is `new_theory()`. The proposition builder’s `from` is `frm` in Python,
which reserves the word. Python also offers each function that takes a
theory as a method of it, as in `theory.check()`, and its builders
change the theory in place. Both packages follow one specification,
[`API_SPEC.md`](https://github.com/pablobernabeu/theoryforge/blob/main/API_SPEC.md),
which sets out each algorithm and output format. Continuous integration
compares the outputs of the two packages on every example and on a set
of malformed and awkward theories, so the same file with the same
settings gives the same verdicts, the same numbers and byte-identical
diagrams and documents in both. The functions that depend on something
outside the package can differ:
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
on OpenAlex,
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
on OSF,
[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
on the embedding model and
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
on the renderer.

## Citation

``` r

citation("theoryforge")
```

The DOI that CRAN assigned to the package is
<https://doi.org/10.32614/CRAN.package.theoryforge>, and it covers every
version. The [About
page](https://pablobernabeu.github.io/theoryforge/r/articles/about.html)
gives the same citation with a BibTeX entry. The repository also
includes `CITATION.cff`, which GitHub uses for its ‘Cite this
repository’ button.

## References

Coulter, N., Monarch, I., & Konda, S. (1998). Software engineering as
seen through its research literature: A study in co-word analysis.
*Journal of the American Society for Information Science*, *49*(13),
1206–1223.
<https://doi.org/10.1002/(SICI)1097-4571(1998)49:13%3C1206::AID-ASI7%3E3.0.CO;2-F>

Lakatos, I. (1970). Falsification and the methodology of scientific
research programmes. In I. Lakatos & A. Musgrave (Eds.), *Criticism and
the growth of knowledge* (pp. 91–196). Cambridge University Press.
<https://doi.org/10.1017/CBO9781139171434.009>

Mayo, D. G., & Spanos, A. (2006). Severe testing as a basic concept in a
Neyman–Pearson philosophy of induction. *The British Journal for the
Philosophy of Science*, *57*(2), 323–357.
<https://doi.org/10.1093/bjps/axl003>

Meehl, P. E. (1990). Appraising and amending theories: The strategy of
Lakatosian defense and two principles that warrant it. *Psychological
Inquiry*, *1*(2), 108–141. <https://doi.org/10.1207/s15327965pli0102_1>

Scheel, A. M., Tiokhin, L., Isager, P. M., & Lakens, D. (2021). Why
hypothesis testers should spend less time testing hypotheses.
*Perspectives on Psychological Science*, *16*(4), 744–755.
<https://doi.org/10.1177/1745691620966795>

## Licence

MIT. See the [full licence
text](https://pablobernabeu.github.io/theoryforge/r/LICENSE.html).

## Contributing

Issues and pull requests are welcome. The [contributing
guide](https://github.com/pablobernabeu/theoryforge/blob/main/.github/CONTRIBUTING.md)
describes the development setup and the conventions the package follows,
and everyone taking part is asked to honour the [Code of
Conduct](https://github.com/pablobernabeu/theoryforge/blob/main/.github/CODE_OF_CONDUCT.md).
