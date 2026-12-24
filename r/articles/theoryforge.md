# Get started with theoryforge

Theories in the behavioural sciences often define their constructs too
loosely to measure, state claims that no result could contradict and
survive a failed test by adding an assumption that protects them.
`theoryforge` holds a theory as a structured file of constructs,
propositions, predictions, rival accounts and test outcomes, and
computes what that file commits the theory to. It checks how completely
the file states what a checklist of criteria drawn from the methodology
literature asks for, derives the independencies and signed effects its
causal graph implies, grades how risky each prediction is and how
severely it has been tested, and appraises, by fixed rules that borrow
Lakatos’s terms, whether an amendment adds content or only shields the
theory from an anomaly.

``` r

library(theoryforge)
```

## A worked result

The package includes a deliberately underspecified theory of motivation.
[`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md)
gives the path of each example, and
[`tf_example_names()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_names.md)
lists them. Running the checklist on the theory gives its checklist
score, the range of scores that equal weights or one weight halved or
doubled would give, its gate and the items it does not pass.

``` r

weak <- tf_read(tf_example_path("weak-theory.theory.yaml"))
report <- tf_check(weak)

report$aggregate_score
```

    [1] 2.2

``` r

report$aggregate_range
```

    [1] 1.1 3.9

``` r

report$gate
```

    [1] "blocked"

``` r

open_items <- Filter(function(item) item$status != "pass", report$items)
data.frame(
  item = vapply(open_items, function(item) item$id, character(1)),
  status = vapply(open_items, function(item) item$status, character(1)),
  if_failed = vapply(open_items, function(item) item$severity_if_fail, character(1))
)
```

                     item status if_failed
    1      falsifiability   fail   blocker
    2           precision   warn   warning
    3       risk_severity   warn   warning
    4           parsimony    n/a   warning
    5      non_redundancy   warn   warning
    6   construct_clarity   warn   warning
    7               scope   warn   warning
    8         logical_why   warn   warning
    9  causal_testability   warn   warning
    10      diagnosticity   warn   warning
    11      formalisation   warn   warning
    12   derivation_chain   fail   blocker

The gate is blocked because two items that the checklist treats as
blockers failed. The theory’s one prediction, ‘Motivated people exist’,
is typed as an existence claim, and the falsifiability item reads that
label: no prediction is typed point, interval or directional. The
prediction also cites no proposition from which it would follow. To
unblock the gate, the author would state a prediction that rules out
some result, such as a direction or a bounded range of an effect, type
it accordingly and derive it from a proposition. The warnings name the
remaining work. Motivation and Drive are defined in nearly the same
words and would have to be merged or defined apart. Neither construct
has a measure or a stated scope, and the one proposition is an
association without a mechanism. The `development_roadmap` view of
[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
draws the same list as an ordered worklist.

The checklist score describes how completely the file states what
checklist 3.1 asks for. Most items read whether a field is filled in or
how a prediction is labelled, and stated claims are checked against the
causal graph. Test outcomes are read only by the parsimony item, the
weights are conventions, and no study has established what difference
between two scores is meaningful. The score does not show that the
theory is true or well reasoned.

The checklist score is a mean of the item scores under conventional
weights. The gate reports whether either blocking item failed: at least
one prediction is typed point, interval or directional, and every
prediction cites declared propositions whose graph entails any claim it
states, with no stated phenomenon contradicted. The labels are the
author’s and are not checked against the statements. A passing gate does
not show that the theory is true or well reasoned. A claim that names a
construct on a feedback loop or downstream of one is left unread by
default and not checked, and the derivation chain then warns without
blocking the gate.

## Reading and validating a theory

The rest of this vignette reads a theory of modality switching in
grounded conceptual processing. Five constructs are linked by four
causal propositions. Sensorimotor experience with a concept drives the
activation of a modality-specific perceptual system, and that activation
both raises the cost of switching modality between consecutive trials
and eases conceptual access, which familiarity with the word form eases
as well.

``` r

theory <- tf_read(tf_example_path("modality-switching.theory.yaml"))
```

[`tf_validate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_validate.md)
returns `TRUE` invisibly when the theory is valid and otherwise stops
with a message that lists every problem. With the default
`full = FALSE`, it checks the structure: the required fields, the
allowed values of each enumerated field, that every top-level field is
one the schema defines and that each collection is a list. `full = TRUE`
adds the referential checks, that ids are unique and that every
reference between constructs, propositions, predictions, alternatives,
assumptions, evidence and test outcomes names a declared id, and then
checks the type of every other field, the form of each claim and whether
the bounds of each prediction fit its type. The calls below wrap it in
[`isTRUE()`](https://rdrr.io/r/base/Logic.html) to show the result.

``` r

isTRUE(tf_validate(theory))
```

    [1] TRUE

``` r

isTRUE(tf_validate(theory, full = TRUE))
```

    [1] TRUE

A prediction that cites a proposition the theory never declares passes
the structural check, since every required field is present, and only
the full pass reports it. The message counts entries from 0, so
`prediction[0]` is the first prediction.

``` r

broken <- theory
broken$predictions[[1]]$derives_from <- list("p_missing")
isTRUE(tf_validate(broken))
```

    [1] TRUE

``` r

tf_validate(broken, full = TRUE)
```

    Error:
    ! invalid theory object: prediction[0] derives_from 'p_missing' is not a known proposition

## Identifying a theory by its content

[`tf_content_hash()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_content_hash.md)
returns the SHA-256 digest of the theory’s content written in a
canonical form. Two files that hold the same theory have the same hash,
whatever their layout, comments, key order or format, and any change to
a value changes it. The preregistration and the dossier both print it,
so a reader can check that the theory file in hand is the one a document
describes. The Python package’s `content_hash()` gives the same digest.

``` r

tf_content_hash(theory)
```

    [1] "sha256:c8109f9b8b7ca5df9c28ea0b42d799a4e9e608cad9cb0641e6030f9cd7bbb630"

A theory can record its own hash under `version$content_hash`, which the
hash leaves out of the content it digests. The full validation then
compares the recorded hash with the content, so an edit made after the
hash was recorded is reported.

``` r

recorded <- theory
recorded$version$content_hash <- tf_content_hash(recorded)
isTRUE(tf_validate(recorded, full = TRUE))
```

    [1] TRUE

``` r

recorded$constructs[[1]]$definition <- paste(
  recorded$constructs[[1]]$definition, "Edited after registration."
)
tf_validate(recorded, full = TRUE)
```

    Error:
    ! invalid theory object: version content_hash does not match the theory's content

## The checklist

[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
scores the theory against the checklist the package ships, version 3.1,
whose twelve items each test one criterion drawn from the methodology
literature. Each item has the status `"pass"`, `"warn"`, `"fail"` or
`"n/a"`, the last for an item with nothing to assess, such as the
parsimony of a theory that adds no assumption to answer an anomaly. An
`"n/a"` item has a `NULL` score.

``` r

report <- tf_check(theory)

report$checklist_version
```

    [1] "3.1"

``` r

report$aggregate_score
```

    [1] 87.1

``` r

report$aggregate_range
```

    [1] 83.5 89.2

``` r

report$coverage
```

    [1] 0.92

``` r

report$gate
```

    [1] "pass"

``` r

data.frame(
  item = vapply(report$items, function(item) item$id, character(1)),
  status = vapply(report$items, function(item) item$status, character(1)),
  score = vapply(report$items, function(item) {
    if (is.null(item$score)) NA_real_ else item$score
  }, numeric(1))
)
```

                     item status score
    1      falsifiability   pass 1.000
    2           precision   pass 0.500
    3       risk_severity   pass 0.613
    4           parsimony    n/a    NA
    5      non_redundancy   pass 1.000
    6   construct_clarity   pass 1.000
    7               scope   pass 1.000
    8         logical_why   pass 1.000
    9  causal_testability   pass 1.000
    10      diagnosticity   pass 0.500
    11      formalisation   pass 1.000
    12   derivation_chain   pass 1.000

The checklist score, `aggregate_score`, is the weighted mean of the
applicable items’ scores, on a scale of 0 to 100, and the coverage is
the share of the checklist’s weight that applied. The weights are a
convention, so `aggregate_range` gives the lowest and the highest score
over the checklist’s weights, equal weights and each applicable item’s
weight halved and then doubled with the others unchanged. The range is
the extremes of these weightings and not an interval for the score, and
the choices made in coding the file and the constants of the claim-form
rubric lie outside it. A score whose range is wide depends on the
convention more than one whose range is narrow. The score is
compensatory, since a high score on one item offsets a low score on
another. The gate is not. It is `"blocked"` when an item marked as a
blocker fails, `"pass"` otherwise, and `"advisory"` for a theory whose
maturity is `draft`. The derivation chain warns, without blocking the
gate, when a prediction’s or a phenomenon’s claim names a construct on a
feedback loop or downstream of one, which
[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
leaves unread by default, and `tf_check(theory, cycles = "sigma")` reads
such claims by sigma-separation. The article [Methodological
foundations](https://pablobernabeu.github.io/theoryforge/r/articles/methodology.html)
sets out each item, its supporting literature and how its score is
computed.

[`tf_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_report.md)
returns the same result as a string, in JSON by default or as an HTML
fragment for a web page with `format = "html"`.

## Building a theory

A theory’s `maturity` field records its stage as `building`,
`developing` or `testing`, or as `draft`, which makes the checklist’s
gate advisory.
[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
starts an empty theory, and the builders
[`tf_add_construct()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_construct.md),
[`tf_add_proposition()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_proposition.md),
[`tf_add_prediction()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_prediction.md),
[`tf_add_phenomenon()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_phenomenon.md),
[`tf_add_alternative()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_alternative.md),
[`tf_add_assumption()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_assumption.md),
[`tf_add_evidence()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_evidence.md),
[`tf_add_test_outcome()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_test_outcome.md)
and
[`tf_set_formal_model()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_set_formal_model.md)
add to it. Each returns a modified copy and records a step in the
theory’s provenance log, so the steps compose with the native pipe and
the original object stays as it was.

``` r

built <- tf_theory("panic-demo", "A demonstration theory of panic") |>
  tf_add_construct("c_arousal", "Physiological arousal",
                   "Bodily activation in response to a stressor.",
                   measurement = "heart rate variability",
                   boundary_conditions = "awake adults") |>
  tf_add_construct("c_threat", "Perceived threat",
                   "Appraised danger of bodily sensations.",
                   measurement = "self-report appraisal scale",
                   boundary_conditions = "awake adults") |>
  tf_add_proposition("p1", "c_arousal", "c_threat", "increases",
                     mechanism = "Activation raises the salience of threat cues.") |>
  tf_add_prediction("h1", "Arousal raises threat appraisal.", "directional",
                    derives_from = "p1",
                    claim = list(kind = "effect", x = "c_arousal",
                                 y = "c_threat", sign = "positive"))

isTRUE(tf_validate(built, full = TRUE))
```

    [1] TRUE

``` r

do.call(rbind, lapply(built$provenance, as.data.frame))
```

      step             action     detail
    1    1          tf_theory panic-demo
    2    2   tf_add_construct  c_arousal
    3    3   tf_add_construct   c_threat
    4    4 tf_add_proposition         p1
    5    5  tf_add_prediction         h1

The type of a prediction names the form of its claim. An `existence`
prediction asserts that an effect or relation exists, without a
direction, and a `directional` one asserts a sign or an order. An
`interval` prediction asserts that a quantity lies in a stated range,
and a `point` prediction asserts one value, with the tolerance that
measurement requires. `bounds` states the region, and the full
validation checks that it fits the type, so an existence prediction
takes none. A `claim` states the prediction in a form the causal reading
can check against the propositions, as the article [Developing and
testing a
theory](https://pablobernabeu.github.io/theoryforge/r/articles/developing-and-testing.html)
shows.

How a theory is encoded decides what the package derives from it. A
`moderates` proposition states that its `from` modifies the effect of
other causes on its `to`, and the causal graph reads it as an edge
without a sign from the moderator to the outcome. The relation it
modifies keeps its sign, but every effect of the moderator on that
outcome is left open, including a main effect the theory also states,
even when that main effect is encoded as a signed proposition of its
own, since an edge has a sign only when every proposition that states it
gives it one. A theory whose main effect matters can record the
interaction in the `functional_form` of the proposition it modifies, or
in a prediction’s statement, at the cost of a graph that does not show
it. Whether a relation that a proposition states is also entered as a
prediction is the encoder’s choice too, and it changes the hypotheses
that the preregistration lists.

[`tf_add_alternative()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_alternative.md)
registers a rival account, which can state propositions of its own over
the theory’s constructs. A prediction that names the rival in
`diagnostic_vs` declares that it discriminates between the two, and the
checklist checks that declaration against the rival’s propositions.

``` r

built <- built |>
  tf_add_alternative(
    "alt_reverse", "Threat drives arousal",
    propositions = list(list(id = "r1", from = "c_threat", to = "c_arousal",
                             relation = "increases"))
  )
length(built$alternatives[[1]]$propositions)
```

    [1] 1

[`tf_write()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_write.md)
saves a theory as JSON when the path ends in `.json` and as YAML
otherwise. The file reads back as the same theory, with the same content
hash, in R and in Python.

``` r

path <- tempfile(fileext = ".json")
tf_write(built, path)
identical(tf_content_hash(tf_read(path)), tf_content_hash(built))
```

    [1] TRUE

## Starting from a DAGitty diagram

Many causal theories are first drawn as a diagram in
[DAGitty](https://dagitty.net) ([Textor et al.,
2016](https://doi.org/10.1093/ije/dyw341)).
[`tf_read_dagitty()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_dagitty.md)
reads its model code and returns a theory with one construct for each
variable and one proposition for each edge. An arrow becomes `causes`,
or `increases` or `decreases` when `relation` says so, and `<->` becomes
`associates`. The theory has the maturity `draft`, and it is not valid
until every construct has a definition, which a diagram cannot supply.

FAIR theory specifies a theory as a findable, accessible, interoperable
and reusable digital object in a public archive ([Van Lissa et al.,
2026](https://doi.org/10.1177/17456916251401850)). Its worked example of
self-determination theory, in the theorytools package ([Van Lissa,
2025](https://doi.org/10.32614/CRAN.package.theorytools)), keeps the
diagram in a DAGitty file and the construct definitions in a CSV table
beside it. The example below imports the modality-switching graph in
that form. The two files are written out as text so that the code runs
as shown, and in practice each would be read from its file.

``` r

dagitty_file <- "dag {
  sensorimotor_experience -> modality_activation
  modality_activation -> switch_cost
  modality_activation -> conceptual_access
  lexical_familiarity -> conceptual_access
}"
definitions <- read.csv(text = "Concept,Synonym,Definition,Operationalization
Sensorimotor experience,,Perceptual and motor engagement with the referent of a concept.,Perceptual strength ratings
Modality activation,,Recruitment of one modality's perceptual system while a word is understood.,Interference from a concurrent load
Switch cost,,The extra time taken when consecutive trials address different modalities.,Switch-minus-repeat response time
Conceptual access,,The speed with which the meaning of a word becomes available.,Semantic categorisation latency",
  stringsAsFactors = FALSE)

imported <- tf_read_dagitty(
  dagitty_file,
  id = "modality-switching-fair",
  title = "Modality switching in grounded conceptual processing",
  relation = "increases"
)
key <- gsub(" ", "_", tolower(trimws(definitions$Concept)))
for (i in seq_along(imported$constructs)) {
  row <- match(imported$constructs[[i]]$id, key)
  if (!is.na(row)) {
    imported$constructs[[i]]$label <- trimws(definitions$Concept[row])
    imported$constructs[[i]]$definition <- trimws(definitions$Definition[row])
  }
}

ids <- vapply(imported$constructs, function(c) c$id, character(1))
defined <- vapply(imported$constructs, function(c) nzchar(c$definition), logical(1))
ids[!defined]
```

    [1] "lexical_familiarity"

The table names its concepts in words, and the diagram in identifiers,
so each concept is matched to a construct by its name lower-cased with
spaces replaced by underscores. One construct, lexical familiarity, has
no row in the table and is listed above. The operationalisation column
is left out, because it describes measures in prose, whereas a
construct’s `measurement` lists indicator names that the lavaan syntax
uses as columns of the data. The merge edits the theory’s fields
directly, so the provenance log records the import and not the
definitions.

With the missing definition added, the theory validates in full. Its
gate is advisory, since its maturity is `draft`, and the checklist
reports what the diagram could not supply: a prediction that forbids
some result, measures, scope conditions and mechanisms.

``` r

imported$constructs[[match("lexical_familiarity", ids)]]$definition <-
  "How well established the form of a word is for a reader."
isTRUE(tf_validate(imported, full = TRUE))
```

    [1] TRUE

``` r

imported_report <- tf_check(imported)
imported_report$gate
```

    [1] "advisory"

``` r

Filter(function(item) item$status != "pass", imported_report$items) |>
  vapply(function(item) paste(item$id, item$status), character(1))
```

     [1] "falsifiability fail"    "precision warn"         "risk_severity warn"    
     [4] "parsimony n/a"          "construct_clarity warn" "scope warn"            
     [7] "logical_why warn"       "diagnosticity warn"     "formalisation warn"    
    [10] "derivation_chain n/a"  

The graph alone already commits the imported theory to the conditional
independencies and the untestable causal directions that the article
[Developing and testing a
theory](https://pablobernabeu.github.io/theoryforge/r/articles/developing-and-testing.html)
derives for the full modality-switching theory, since the two share a
graph. The `causal_dag` view of
[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
writes a theory back in DAGitty’s syntax, keeping its directed edges,
its associations and any variable marked as latent.

## Screening constructs for redundancy

[`tf_redundancy_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_redundancy_check.md)
compares the definitions of every pair of constructs by the words they
share, through the Jaccard similarity and the overlap coefficient, and
returns the pairs sorted by descending similarity. A pair is flagged
`"review"` when its definitions are near duplicates or one is contained
in the other, which suggests that two names cover one construct. It also
flags two constructs that carry one label, and a pair in which every
measure listed for one construct is also listed for the other, since
data from those measures cannot tell the two apart. The `reason` column
names the grounds of each flag. The comparison of definitions is
lexical, so a definition reworded into other words passes it.

``` r

head(tf_redundancy_check(theory), 3)
```

                          a                     b similarity overlap flag reason
    1 c_modality_activation         c_switch_cost      0.150   0.273   ok       
    2   c_conceptual_access c_lexical_familiarity      0.053   0.111   ok       
    3 c_modality_activation   c_conceptual_access      0.053   0.111   ok       

[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
compares the definitions by the cosine similarity of vectors from an
embedder that the caller supplies, such as a language model. Here, a toy
bag-of-words embedder stands in for one.

``` r

vocab <- c("bodily", "activation", "appraised", "danger", "salience")
embedder <- function(definition) {
  words <- strsplit(tolower(definition), "[^a-z]+")[[1]]
  vapply(vocab, function(w) sum(words == w), numeric(1))
}
tf_embedding_redundancy(built, embedder)
```

              a        b   cosine flag
    1 c_arousal c_threat 0.408248   ok

## Drawing the theory

[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
returns one of ten views of the theory. The graph views are Graphviz
DOT, which any Graphviz tool renders. The nomological network draws each
proposition as an edge labelled with its id and relation.

``` r

cat(tf_diagram(theory, type = "nomological_net"))
```

    digraph nomological_net {
      graph [rankdir=LR, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      "c_sensorimotor_experience" [label="Sensorimotor\nexperience with a\nconcept", fillcolor="#E4F1F1", color="#1E7B7B"];
      "c_modality_activation" [label="Modality-specific\nperceptual\nactivation", fillcolor="#E4F1F1", color="#1E7B7B"];
      "c_switch_cost" [label="Cost of switching\nmodality between\nconsecutive trials", fillcolor="#E4F1F1", color="#1E7B7B"];
      "c_conceptual_access" [label="Ease of conceptual\naccess", fillcolor="#E4F1F1", color="#1E7B7B"];
      "c_lexical_familiarity" [label="Lexical\nfamiliarity with\nthe word form", fillcolor="#E4F1F1", color="#1E7B7B"];
      "c_sensorimotor_experience" -> "c_modality_activation" [label="p1: increases"];
      "c_modality_activation" -> "c_switch_cost" [label="p2: increases"];
      "c_modality_activation" -> "c_conceptual_access" [label="p3: increases"];
      "c_lexical_familiarity" -> "c_conceptual_access" [label="p4: increases"];
    }

[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
returns the DOT as a DiagrammeR widget for the viewer and for R
Markdown, or as an SVG string with `as = "svg"`. The packages it uses
are optional and listed in Suggests. The figure below is drawn from the
DOT above.

``` r

cat(
  '<div class="tf-figure tf-diagram">',
  tf_render_diagram(theory, "nomological_net", as = "svg"),
  '</div>',
  sep = ""
)
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNTQ0cHQiIGhlaWdodD0iMTYwcHQiIHZpZXdib3g9IjAuMDAgMC4wMCA1NDQuMTEgMTYwLjQwIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMTQ2KSI+PHRpdGxlPgpub21vbG9naWNhbF9uZXQKPC90aXRsZT4KPCEtLSBjX3NlbnNvcmltb3Rvcl9leHBlcmllbmNlIC0tPjxnIGlkPSJub2RlMSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19zZW5zb3JpbW90b3JfZXhwZXJpZW5jZQo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNOTcuMzYyNiwtMTMwLjQwMTVDOTcuMzYyNiwtMTMwLjQwMTUgMTIuMjExOSwtMTMwLjQwMTUgMTIuMjExOSwtMTMwLjQwMTUgNi4yMTE5LC0xMzAuNDAxNSAuMjExOSwtMTI0LjQwMTUgLjIxMTksLTExOC40MDE1IC4yMTE5LC0xMTguNDAxNSAuMjExOSwtODkuMTk4NSAuMjExOSwtODkuMTk4NSAuMjExOSwtODMuMTk4NSA2LjIxMTksLTc3LjE5ODUgMTIuMjExOSwtNzcuMTk4NSAxMi4yMTE5LC03Ny4xOTg1IDk3LjM2MjYsLTc3LjE5ODUgOTcuMzYyNiwtNzcuMTk4NSAxMDMuMzYyNiwtNzcuMTk4NSAxMDkuMzYyNiwtODMuMTk4NSAxMDkuMzYyNiwtODkuMTk4NSAxMDkuMzYyNiwtODkuMTk4NSAxMDkuMzYyNiwtMTE4LjQwMTUgMTA5LjM2MjYsLTExOC40MDE1IDEwOS4zNjI2LC0xMjQuNDAxNSAxMDMuMzYyNiwtMTMwLjQwMTUgOTcuMzYyNiwtMTMwLjQwMTUiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTQuNzg3MyIgeT0iLTExMy43IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPlNlbnNvcmltb3RvcjwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1NC43ODczIiB5PSItMTAwLjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+ZXhwZXJpZW5jZQp3aXRoIGE8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTQuNzg3MyIgeT0iLTg3LjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+Y29uY2VwdDwvdGV4dD48L2c+PCEtLSBjX21vZGFsaXR5X2FjdGl2YXRpb24gLS0+PGcgaWQ9Im5vZGUyIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpjX21vZGFsaXR5X2FjdGl2YXRpb24KPC90aXRsZT4KPHBhdGggZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTI5NC40NDg0LC0xMzAuNDAxNUMyOTQuNDQ4NCwtMTMwLjQwMTUgMjEyLjg5NjMsLTEzMC40MDE1IDIxMi44OTYzLC0xMzAuNDAxNSAyMDYuODk2MywtMTMwLjQwMTUgMjAwLjg5NjMsLTEyNC40MDE1IDIwMC44OTYzLC0xMTguNDAxNSAyMDAuODk2MywtMTE4LjQwMTUgMjAwLjg5NjMsLTg5LjE5ODUgMjAwLjg5NjMsLTg5LjE5ODUgMjAwLjg5NjMsLTgzLjE5ODUgMjA2Ljg5NjMsLTc3LjE5ODUgMjEyLjg5NjMsLTc3LjE5ODUgMjEyLjg5NjMsLTc3LjE5ODUgMjk0LjQ0ODQsLTc3LjE5ODUgMjk0LjQ0ODQsLTc3LjE5ODUgMzAwLjQ0ODQsLTc3LjE5ODUgMzA2LjQ0ODQsLTgzLjE5ODUgMzA2LjQ0ODQsLTg5LjE5ODUgMzA2LjQ0ODQsLTg5LjE5ODUgMzA2LjQ0ODQsLTExOC40MDE1IDMwNi40NDg0LC0xMTguNDAxNSAzMDYuNDQ4NCwtMTI0LjQwMTUgMzAwLjQ0ODQsLTEzMC40MDE1IDI5NC40NDg0LC0xMzAuNDAxNSIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNTMuNjcyNCIgeT0iLTExMy43IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPk1vZGFsaXR5LXNwZWNpZmljPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI1My42NzI0IiB5PSItMTAwLjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+cGVyY2VwdHVhbDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNTMuNjcyNCIgeT0iLTg3LjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+YWN0aXZhdGlvbjwvdGV4dD48L2c+PCEtLSBjX3NlbnNvcmltb3Rvcl9leHBlcmllbmNlJiM0NTsmZ3Q7Y19tb2RhbGl0eV9hY3RpdmF0aW9uIC0tPjxnIGlkPSJlZGdlMSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KY19zZW5zb3JpbW90b3JfZXhwZXJpZW5jZS0mZ3Q7Y19tb2RhbGl0eV9hY3RpdmF0aW9uCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTEwOS4zOTY1LC0xMDMuOEMxMzUuNTc2MSwtMTAzLjggMTY2Ljk5ODgsLTEwMy44IDE5My44MjYxLC0xMDMuOCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMTkzLjkwMTEsLTEwNi4yNTAxIDIwMC45MDEsLTEwMy44IDE5My45MDEsLTEwMS4zNTAxIDE5My45MDExLC0xMDYuMjUwMSI+PC9wb2x5Z29uPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjE1NS4zMDQ1IiB5PSItMTA2LjgiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+cDE6CmluY3JlYXNlczwvdGV4dD48L2c+PCEtLSBjX3N3aXRjaF9jb3N0IC0tPjxnIGlkPSJub2RlMyIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19zd2l0Y2hfY29zdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNDk5LjExNDgsLTEzMS40MDE1QzQ5OS4xMTQ4LC0xMzEuNDAxNSA0MTMuOTY0MSwtMTMxLjQwMTUgNDEzLjk2NDEsLTEzMS40MDE1IDQwNy45NjQxLC0xMzEuNDAxNSA0MDEuOTY0MSwtMTI1LjQwMTUgNDAxLjk2NDEsLTExOS40MDE1IDQwMS45NjQxLC0xMTkuNDAxNSA0MDEuOTY0MSwtOTAuMTk4NSA0MDEuOTY0MSwtOTAuMTk4NSA0MDEuOTY0MSwtODQuMTk4NSA0MDcuOTY0MSwtNzguMTk4NSA0MTMuOTY0MSwtNzguMTk4NSA0MTMuOTY0MSwtNzguMTk4NSA0OTkuMTE0OCwtNzguMTk4NSA0OTkuMTE0OCwtNzguMTk4NSA1MDUuMTE0OCwtNzguMTk4NSA1MTEuMTE0OCwtODQuMTk4NSA1MTEuMTE0OCwtOTAuMTk4NSA1MTEuMTE0OCwtOTAuMTk4NSA1MTEuMTE0OCwtMTE5LjQwMTUgNTExLjExNDgsLTExOS40MDE1IDUxMS4xMTQ4LC0xMjUuNDAxNSA1MDUuMTE0OCwtMTMxLjQwMTUgNDk5LjExNDgsLTEzMS40MDE1IiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjQ1Ni41Mzk0IiB5PSItMTE0LjciIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+Q29zdApvZiBzd2l0Y2hpbmc8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDU2LjUzOTQiIHk9Ii0xMDEuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5tb2RhbGl0eQpiZXR3ZWVuPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjQ1Ni41Mzk0IiB5PSItODguMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5jb25zZWN1dGl2ZQp0cmlhbHM8L3RleHQ+PC9nPjwhLS0gY19tb2RhbGl0eV9hY3RpdmF0aW9uJiM0NTsmZ3Q7Y19zd2l0Y2hfY29zdCAtLT48ZyBpZD0iZWRnZTIiIGNsYXNzPSJlZGdlIj48dGl0bGU+CmNfbW9kYWxpdHlfYWN0aXZhdGlvbi0mZ3Q7Y19zd2l0Y2hfY29zdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0zMDYuNDQzNywtMTA0LjA2MDFDMzMzLjUwMDcsLTEwNC4xOTM1IDM2Ni42MTE2LC0xMDQuMzU2NyAzOTQuODQ0LC0xMDQuNDk1OSIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMzk0Ljg5OCwtMTA2Ljk0NjEgNDAxLjkxLC0xMDQuNTMwNyAzOTQuOTIyMiwtMTAyLjA0NjEgMzk0Ljg5OCwtMTA2Ljk0NjEiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzNTIuMDQwMiIgeT0iLTEwNi44IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPnAyOgppbmNyZWFzZXM8L3RleHQ+PC9nPjwhLS0gY19jb25jZXB0dWFsX2FjY2VzcyAtLT48ZyBpZD0ibm9kZTQiIGNsYXNzPSJub2RlIj48dGl0bGU+CmNfY29uY2VwdHVhbF9hY2Nlc3MKPC90aXRsZT4KPHBhdGggZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTUwMy4wNzg5LC01Mi4yMDJDNTAzLjA3ODksLTUyLjIwMiA0MTAsLTUyLjIwMiA0MTAsLTUyLjIwMiA0MDQsLTUyLjIwMiAzOTgsLTQ2LjIwMiAzOTgsLTQwLjIwMiAzOTgsLTQwLjIwMiAzOTgsLTIzLjM5OCAzOTgsLTIzLjM5OCAzOTgsLTE3LjM5OCA0MDQsLTExLjM5OCA0MTAsLTExLjM5OCA0MTAsLTExLjM5OCA1MDMuMDc4OSwtMTEuMzk4IDUwMy4wNzg5LC0xMS4zOTggNTA5LjA3ODksLTExLjM5OCA1MTUuMDc4OSwtMTcuMzk4IDUxNS4wNzg5LC0yMy4zOTggNTE1LjA3ODksLTIzLjM5OCA1MTUuMDc4OSwtNDAuMjAyIDUxNS4wNzg5LC00MC4yMDIgNTE1LjA3ODksLTQ2LjIwMiA1MDkuMDc4OSwtNTIuMjAyIDUwMy4wNzg5LC01Mi4yMDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDU2LjUzOTQiIHk9Ii0zNS4xIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPkVhc2UKb2YgY29uY2VwdHVhbDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI0NTYuNTM5NCIgeT0iLTIxLjkiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+YWNjZXNzPC90ZXh0PjwvZz48IS0tIGNfbW9kYWxpdHlfYWN0aXZhdGlvbiYjNDU7Jmd0O2NfY29uY2VwdHVhbF9hY2Nlc3MgLS0+PGcgaWQ9ImVkZ2UzIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpjX21vZGFsaXR5X2FjdGl2YXRpb24tJmd0O2NfY29uY2VwdHVhbF9hY2Nlc3MKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMzA2LjQ0MzcsLTg1LjA3MDhDMzMyLjc0MzEsLTc1LjczNjggMzY0Ljc2MjEsLTY0LjM3MjkgMzkyLjQ2MTMsLTU0LjU0MjEiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjM5My42MjY5LC01Ni43MjgyIDM5OS40MDQyLC01Mi4wNzggMzkxLjk4NzksLTUyLjExMDQgMzkzLjYyNjksLTU2LjcyODIiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzNTIuMDQwMiIgeT0iLTgxLjgiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+cDM6CmluY3JlYXNlczwvdGV4dD48L2c+PCEtLSBjX2xleGljYWxfZmFtaWxpYXJpdHkgLS0+PGcgaWQ9Im5vZGU1IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpjX2xleGljYWxfZmFtaWxpYXJpdHkKPC90aXRsZT4KPHBhdGggZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTI4OC4yMTM5LC01My40MDE1QzI4OC4yMTM5LC01My40MDE1IDIxOS4xMzA4LC01My40MDE1IDIxOS4xMzA4LC01My40MDE1IDIxMy4xMzA4LC01My40MDE1IDIwNy4xMzA4LC00Ny40MDE1IDIwNy4xMzA4LC00MS40MDE1IDIwNy4xMzA4LC00MS40MDE1IDIwNy4xMzA4LC0xMi4xOTg1IDIwNy4xMzA4LC0xMi4xOTg1IDIwNy4xMzA4LC02LjE5ODUgMjEzLjEzMDgsLS4xOTg1IDIxOS4xMzA4LC0uMTk4NSAyMTkuMTMwOCwtLjE5ODUgMjg4LjIxMzksLS4xOTg1IDI4OC4yMTM5LC0uMTk4NSAyOTQuMjEzOSwtLjE5ODUgMzAwLjIxMzksLTYuMTk4NSAzMDAuMjEzOSwtMTIuMTk4NSAzMDAuMjEzOSwtMTIuMTk4NSAzMDAuMjEzOSwtNDEuNDAxNSAzMDAuMjEzOSwtNDEuNDAxNSAzMDAuMjEzOSwtNDcuNDAxNSAyOTQuMjEzOSwtNTMuNDAxNSAyODguMjEzOSwtNTMuNDAxNSIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNTMuNjcyNCIgeT0iLTM2LjciIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+TGV4aWNhbDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNTMuNjcyNCIgeT0iLTIzLjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+ZmFtaWxpYXJpdHkKd2l0aDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNTMuNjcyNCIgeT0iLTEwLjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+dGhlCndvcmQgZm9ybTwvdGV4dD48L2c+PCEtLSBjX2xleGljYWxfZmFtaWxpYXJpdHkmIzQ1OyZndDtjX2NvbmNlcHR1YWxfYWNjZXNzIC0tPjxnIGlkPSJlZGdlNCIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KY19sZXhpY2FsX2ZhbWlsaWFyaXR5LSZndDtjX2NvbmNlcHR1YWxfYWNjZXNzCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTMwMC4yMzIzLC0yNi4wNTMxQzMyNC41Mzg3LC0yNS44NTIyIDM1NC43NjQ2LC0yNS44OTggMzgxLjc3MDIsLTI2LjggMzg0LjY5NTgsLTI2Ljg5NzcgMzg3LjY4NDYsLTI3LjAxNjkgMzkwLjcwMzEsLTI3LjE1MyIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMzkwLjY3MjcsLTI5LjYwNDMgMzk3Ljc4NCwtMjcuNDk5MSAzOTAuOTEyLC0yNC43MTAxIDM5MC42NzI3LC0yOS42MDQzIj48L3BvbHlnb24+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMzUyLjA0MDIiIHk9Ii0yOS44IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPnA0OgppbmNyZWFzZXM8L3RleHQ+PC9nPjwvZz48L3N2Zz4=)

The `causal_dag` view writes the directed relations and the associations
in DAGitty’s syntax, for [dagitty.net](https://dagitty.net) and the
dagitty package, and
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
does not draw it.

``` r

cat(tf_diagram(theory, type = "causal_dag"))
```

    dag {
      c_sensorimotor_experience -> c_modality_activation
      c_modality_activation -> c_switch_cost
      c_modality_activation -> c_conceptual_access
      c_lexical_familiarity -> c_conceptual_access
    }

## Next steps

The article [Developing and testing a
theory](https://pablobernabeu.github.io/theoryforge/r/articles/developing-and-testing.html)
appraises an amendment and derives what a theory’s causal graph commits
it to, from its implied independencies to the results that would tell it
from a rival, and then preregisters it, grades its tests and assembles
the dossier. [Mapping the
literature](https://pablobernabeu.github.io/theoryforge/r/articles/literature.html)
maps a corpus of publications against a theory, and [Browser
apps](https://pablobernabeu.github.io/theoryforge/r/articles/app.html)
describes the two apps that run the packages without an installation.

## Two languages, one specification

A Python package of the same name implements the same
[specification](https://github.com/pablobernabeu/theoryforge/blob/main/API_SPEC.md),
with the same function names without the `tf_` prefix, apart from
`new_theory()` for
[`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md).
The deterministic functions, from validation and the checklist to the
causal reading, the preregistration and the dossier, are checked against
shared expected outputs, so the two languages give the same results. The
helpers that depend on a network service, an embedder or a renderer
([`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md),
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md),
[`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
and
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md))
can differ between them.
