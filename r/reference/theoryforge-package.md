# theoryforge: systematic theory development

Psychological theories are mostly stated in words, and a verbal theory
often leaves unclear what it asserts. Its constructs are loosely
defined, its predictions seldom say which result would count against
them, and a failed test can be absorbed by an assumption added after the
fact (Meehl, 1990; Scheel et al., 2021). theoryforge holds a theory as a
YAML or JSON file with a fixed schema: its constructs and their
measures, the propositions that relate them, the predictions derived
from those propositions, its auxiliary assumptions, its rival accounts
and its record of tests. From that file, the package computes what can
be checked mechanically. These are checks of what the file states, and
none of them shows that a theory is true.

The sections below follow a theory from building to testing and to the
literature. [Get
started](https://pablobernabeu.github.io/theoryforge/r/articles/theoryforge.html)
works through them on an example, and the [methodology
article](https://pablobernabeu.github.io/theoryforge/r/articles/methodology.html)
gives the reasoning and sources behind every check.

## Building a theory

[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
starts a theory, and the builders
[`tf_add_construct()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_construct.md),
[`tf_add_proposition()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_proposition.md),
[`tf_add_prediction()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_prediction.md),
[`tf_add_phenomenon()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_phenomenon.md),
[`tf_add_assumption()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_assumption.md),
[`tf_add_alternative()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_alternative.md),
[`tf_add_evidence()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_evidence.md)
and
[`tf_add_test_outcome()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_test_outcome.md)
add to it, each recording its step in the theory's provenance.
[`tf_set_formal_model()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_set_formal_model.md)
records a formal model. Each builder returns a modified copy.
[`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md)
and
[`tf_write()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_write.md)
read and write YAML or JSON, and
[`tf_read_dagitty()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_dagitty.md)
makes a theory of a causal diagram drawn in DAGitty, whose constructs
then need definitions.
[`tf_content_hash()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_content_hash.md)
gives the SHA-256 digest of the theory's content, which identifies the
file that a preregistration or a dossier describes.
[`tf_example_names()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_names.md)
and
[`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md)
list and locate the bundled examples.

## Checking a theory

[`tf_validate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_validate.md)
checks the fields the schema requires and their allowed values, and with
`full = TRUE` also every type, reference, claim and unknown field.
[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
runs a 12-item checklist of how completely the file is specified, with
the checklist score, its range with equal weights or one weight halved
or doubled and a gate that blocks when an item marked as a blocker
fails, and
[`tf_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_report.md)
writes the result as JSON or HTML.
[`tf_redundancy_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_redundancy_check.md)
flags a pair of constructs when their definitions are near duplicates,
when one definition is contained in the other, when the two carry the
same label or when every measure of one is listed for the other.
[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
compares definitions with an embedding model that you supply. The
checklist reads what the file states. It cannot judge whether a
definition is apt or a mechanism plausible.

## Deriving and comparing

[`tf_implications()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_implications.md)
reads the propositions as a causal graph, with directed relations as
arrows and associations as unexplained covariance, and lists the
conditional independencies the graph implies. A graph with a feedback
loop is read by sigma-separation when `cycles = "sigma"`.
[`tf_entailments()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_entailments.md)
reads each claim of a prediction or phenomenon against the graph and
says whether the graph entails it, contradicts it or leaves it open.
[`tf_equivalent_models()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_equivalent_models.md)
lists the causal directions that no test of conditional independence can
settle.
[`tf_discriminate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_discriminate.md)
sets the theory against a rival and lists the claims, independencies and
signs that would tell the two apart.
[`tf_appraise_amendment()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_appraise_amendment.md)
calls an amendment progressive, degenerating or neutral by fixed rules
that borrow Lakatos's terms, and the verdict holds only if what the two
versions declare is true.
[`tf_simulate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_simulate.md)
runs the construct network as one linear dynamical system consistent
with the signs the propositions state. The causal reading assumes that
the propositions state every direct relation among the constructs, with
an association for each common cause they leave unnamed.

## Testing

[`tf_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_severity.md)
grades each prediction by the form of its claim before data.
[`tf_compile_sem()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_compile_sem.md)
writes lavaan model syntax with labelled paths, the signs the theory
states and a definition of each effect a claim concerns.
[`tf_preregister()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_preregister.md)
writes the theory and hypotheses sections of a preregistration, and the
study design, analysis plan and inference criteria remain the author's.
Once a test outcome records an estimate and its standard error,
[`tf_post_data_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_post_data_severity.md)
computes how severely a bounded prediction passed.

## Diagrams and reports

[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
writes ten views of a theory as Graphviz DOT, DAGitty code or SVG, and
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
draws its DOT and SVG views.
[`tf_dossier()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_dossier.md)
gathers the results in one Markdown document for reviewers,
[`tf_render_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_report.md)
wraps it in a Quarto report and
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
deposits it in an OSF project.

## The literature layer

[`tf_read_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_corpus.md)
reads a corpus of bibliographic records, and
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
assembles one from OpenAlex, the only step of the literature layer that
needs a network connection.
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
maps its keyword co-occurrence, themes and co-citation.
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
marks each theme under-theorised, covered or crowded by how many of the
theory and its rivals share a word with it. A shared word does not show
that an account explains what the theme's records report.
[`tf_lit_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_lit_diagram.md)
draws these maps, and
[`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
lists the candidate DOIs that the theory does not yet cite.

## The Python package

A [Python package](https://pablobernabeu.github.io/theoryforge/python/)
of the same name offers each function without the prefix `tf_`, except
that
[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
is `new_theory()`. Both follow one specification
([API_SPEC.md](https://github.com/pablobernabeu/theoryforge/blob/main/API_SPEC.md)),
and continuous integration checks that they give the same results for
the same file.
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md),
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md),
[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
and
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
depend on a service, an embedding model or a renderer outside the
package, so their results can differ between the two.

## References

Meehl, P. E. (1990). Appraising and amending theories: The strategy of
Lakatosian defense and two principles that warrant it. *Psychological
Inquiry*, *1*(2), 108–141.
[doi:10.1207/s15327965pli0102_1](https://doi.org/10.1207/s15327965pli0102_1)

Scheel, A. M., Tiokhin, L., Isager, P. M., & Lakens, D. (2021). Why
hypothesis testers should spend less time testing hypotheses.
*Perspectives on Psychological Science*, *16*(4), 744–755.
[doi:10.1177/1745691620966795](https://doi.org/10.1177/1745691620966795)

## See also

Useful links:

- <https://github.com/pablobernabeu/theoryforge>

- <https://pablobernabeu.github.io/theoryforge/r/>

- Report bugs at <https://github.com/pablobernabeu/theoryforge/issues>

## Author

Pablo Bernabeu, author and maintainer (<pcbernabeu@gmail.com>,
[ORCID](https://orcid.org/0000-0003-1083-2460)).
