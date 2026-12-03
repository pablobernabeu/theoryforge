# Developing and testing a theory

The Get started vignette reads, validates, scores and builds a theory.
This article continues with the stages of developing and testing it. It
appraises an amendment, derives what the theory’s causal graph commits
it to, compares the theory with a rival, writes the theory and
hypotheses sections of a preregistration, grades a test after the data
and assembles the dossier. The examples read the theories that ship with
the package through
[`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md),
so every chunk needs only `theoryforge`, apart from those that draw a
diagram with
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md),
which also need the optional DiagrammeR and DiagrammeRsvg packages and
are skipped without them.

## Developing: appraising an amendment

A theory changes as it meets data, and the question is whether a change
strengthens it.
[`tf_appraise_amendment()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_appraise_amendment.md)
compares an amended version with its prior version, the version before
the new predictions were stated, and classifies the change as
progressive, degenerating or neutral, by fixed rules that borrow the
terms of Lakatos’s methodology of research programmes.

``` r

v1 <- tf_read(tf_example_path("panic-network.theory.yaml"))
v2 <- tf_read(tf_example_path("panic-network-2026-v2.theory.yaml"))

appraisal <- tf_appraise_amendment(v2, v1)
str(appraisal[c("verdict", "new_predictions", "corroborated_new", "dropped",
                "ad_hoc_assumptions", "content_lost", "implications_lost",
                "implications_lost_unrefuted", "signs_lost")])
```

    List of 9
     $ verdict                    : chr "neutral"
     $ new_predictions            : chr "pred4"
     $ corroborated_new           : chr "pred4"
     $ dropped                    : chr "pred_indep"
     $ ad_hoc_assumptions         : chr(0) 
     $ content_lost               : chr(0) 
     $ implications_lost          : chr "c_arousal _||_ c_avoidance | c_perceived_threat"
     $ implications_lost_unrefuted: chr(0) 
     $ signs_lost                 : chr "effect of c_perceived_threat on c_avoidance: positive"

The first version implies that arousal and avoidance are independent
given perceived threat and states that independence as `pred_indep`,
which a test refuted. The second drops `pred_indep`, adds a direct path
from arousal to avoidance and derives from it a new prediction that a
registered test corroborates. It gives up one implied independence, the
refuted one. It also gives up a sign. Both versions say that perceived
threat causes arousal without saying in which direction, so in the
second version the new path opens a route from threat to avoidance
through arousal whose sign is not stated. The first version entails that
raising perceived threat raises avoidance, and the second does not, so
the amendment loses unrefuted content and is `neutral`. Stating that
threat increases arousal in both versions would make it `progressive`.

The verdict is `progressive` when a corroborated new prediction adds
content, no content is lost, no ad hoc assumption is added, no
corroborated prediction is dropped and no failed prediction is weakened.
It is never `progressive` when the causal graph of either version cannot
be read, since the content of the two cannot then be compared. It is
`degenerating` when an ad hoc assumption is added or a failed prediction
is weakened and no corroborated new prediction adds content. Any other
combination is `neutral`, theoryforge’s label for an amendment that
meets neither rule. A new prediction adds no content when it derives
from no proposition or only articulates what the prior version already
held, and a prediction under a new id with the same statement and type
is reported as `renamed`. An assumption added for an anomaly is ad hoc
when it protects no new prediction other than that anomaly, or when some
of those predictions have been tested and none is corroborated. While
all of them are untested, it is `pending`. An assumption rewritten under
its id is appraised as a new one is, and one moved unchanged to another
id is not appraised. Any change of wording counts, even one that keeps
the meaning, so a core assumption reworded under its id is appraised
and, when it protects a prediction that failed in the prior, is read as
answering it. Each appraised assumption that answers an anomaly is
listed in `assumptions` with its `change`, `new` or `revised`.

The verdict holds only if what the two files declare is true, the test
outcomes and the `added_for` and `protects` of each assumption above
all. The appraisal reads no dates and nothing about where the data came
from, so it cannot tell a prediction from an accommodation of data
already seen, and deciding which version is the prior is the caller’s
responsibility. Read `refuted_new` and `corroborated_new_severity` with
the verdict: one corroborated new prediction among many that failed, or
a pass whose own estimate lies outside the claimed region, is enough for
`progressive`.
[`?tf_appraise_amendment`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_appraise_amendment.md)
lists the other fields of the result, and the article ‘Methodological
foundations’ gives the full rule.

## Testing

Testing starts from what the theory commits itself to. The testing
sections read the modality-switching theory, whose causal graph is
acyclic. Three of its four predictions and its one phenomenon state
machine-readable claims, and its two rivals state propositions of their
own. Where a feedback loop matters, the sections read the panic-network
theory instead.

``` r

switching <- tf_read(tf_example_path("modality-switching.theory.yaml"))
```

### The claim-form rubric

[`tf_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_severity.md)
grades each prediction before any data, by the form of its claim. The
base risk rises with the strength of the claim, from `existence` to
`point`. A directional prediction is discounted for the correlations a
field shows anyway, and a prediction that names a registered rival in
`diagnostic_vs` gains a small bonus.

``` r

tf_severity(switching)
```

      prediction_id        type risk_score computed_severity
    1         pred1 directional        0.4               0.3
    2         pred2    interval        0.7               0.7
    3         pred3       point        0.4               0.4
    4         pred4    interval        0.7               0.8

The values, the discount and the bonus are the package’s conventions.
The rubric reads only the declared type and the named rivals, so it
ranks claims by their form and says nothing about how severely a claim
has been tested, which depends on the design and the data. Post-data
severity, further below, reads the data.

### What the causal graph implies

A theory’s propositions together form a graph, and the graph implies
conditional independencies that the theory does not state.
[`tf_implications()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_implications.md)
derives them. Each directed relation is an arrow, and an association is
a bidirected edge, covariance the theory leaves unexplained. The graph
is read as complete: every pair of constructs in it that no proposition
joins is read as having no direct effect on each other and no
unexplained association. Every such pair yields one statement when some
set of other constructs separates it, usually the parents of both. The
statements are consequences of the graph as encoded, so they are the
theory’s commitments only if its authors meant those omissions. When
every relation is directed, these statements are the basis set, from
which every other independence the graph implies follows when the
distribution has the composition property, as a multivariate normal one
does.

``` r

statements <- function(implied) {
  writeLines(vapply(implied$implications, function(i) i$statement, character(1)))
}
statements(tf_implications(switching))
```

    c_sensorimotor_experience _||_ c_switch_cost | c_modality_activation
    c_sensorimotor_experience _||_ c_conceptual_access | c_modality_activation, c_lexical_familiarity
    c_sensorimotor_experience _||_ c_lexical_familiarity
    c_modality_activation _||_ c_lexical_familiarity | c_sensorimotor_experience
    c_switch_cost _||_ c_conceptual_access | c_modality_activation, c_lexical_familiarity
    c_switch_cost _||_ c_lexical_familiarity | c_modality_activation

Switch cost and conceptual access are the two children of a fork at
modality activation, so the theory says that their correlation is due to
that shared cause and vanishes once it is held fixed. Sensorimotor
experience and lexical familiarity meet only at the collider at
conceptual access, so the theory says they are unrelated with nothing
held fixed. The first statement is not among the theory’s predictions,
whereas the second is stated as `pred4`. Evidence against either would
count against the theory as encoded, including the omissions the
statement rests on.

The basis set conditions on the parents of both constructs, which can be
more than a single test needs. `given = "minimal"` prunes each
conditioning set until none of its members can be dropped.

``` r

statements(tf_implications(switching, given = "minimal"))
```

    c_sensorimotor_experience _||_ c_switch_cost | c_modality_activation
    c_sensorimotor_experience _||_ c_conceptual_access | c_modality_activation
    c_sensorimotor_experience _||_ c_lexical_familiarity
    c_modality_activation _||_ c_lexical_familiarity
    c_switch_cost _||_ c_conceptual_access | c_modality_activation
    c_switch_cost _||_ c_lexical_familiarity

A minimal set holds fewer constructs, and that matters because the
constructs are measured with error. Error in a conditioning construct
leaves part of the dependence that holding it fixed should remove, so a
conditional statement tested on observed scores is rejected too often,
and more often the larger the sample ([Westfall & Yarkoni,
2016](https://doi.org/10.1371/journal.pone.0152719)). Take a chain whose
two paths have standardised coefficients of .5, with the middle
construct measured at a reliability of .8. The chunk below computes the
partial correlation of the two ends given the observed middle and the
rate at which a test at the 5 per cent level rejects the true statement.

``` r

r_observed <- 0.5 * sqrt(0.8)            # each end with the observed middle
partial <- (0.5 * 0.5 - r_observed^2) / (1 - r_observed^2)
n <- c(200, 500, 1000)
z <- atanh(partial) * sqrt(n - 4)
data.frame(n = n, partial = round(partial, 4),
           rejected = round(pnorm(z - 1.96) + pnorm(-z - 1.96), 2))
```

         n partial rejected
    1  200  0.0625     0.14
    2  500  0.0625     0.29
    3 1000  0.0625     0.51

The minimal statements suit tests of single pairs. They are no longer a
basis set, so their tests are not to be combined into one test of the
model, as the tests of a basis set can be. A conditional statement is
better tested in a latent-variable model, which takes the measurement
error into account, and each statement can be tested in such a model
separately ([Thoemmes et al.,
2018](https://doi.org/10.1037/met0000147)).

A graph with a feedback loop is refused by default. The panic-network
theory has a loop between arousal and perceived threat.

``` r

tf_implications(v1)
```

    Error:
    ! implications requires an acyclic causal graph; cycle found: c_arousal -> c_perceived_threat -> c_arousal; set cycles to 'sigma' to derive sigma-separation statements

``` r

looped <- tf_implications(v1, cycles = "sigma")
lapply(looped$feedback, unlist)
```

    [[1]]
    [1] "c_arousal"          "c_perceived_threat"

``` r

statements(looped)
```

    c_arousal _||_ c_avoidance | c_perceived_threat

The d-separation criterion, which dagitty applies to any graph, is
guaranteed to hold in a model with feedback only in special cases, a
linear model among them. Sigma-separation holds whenever each feedback
loop settles into a unique equilibrium ([Bongers et al.,
2021](https://doi.org/10.1214/21-AOS2064)), and `cycles = "sigma"`
applies it. A theory that posits alternative stable states, such as a
calm state and a panic state that each sustain themselves, violates that
assumption, and its statements are then not guaranteed.

### What the causal graph entails

A prediction or a phenomenon can state its claim in machine-readable
form, as the effect of one construct on another or the association
between two, with a sign.

``` r

str(switching$predictions[[1]]$claim)
```

    List of 4
     $ kind: chr "effect"
     $ x   : chr "c_modality_activation"
     $ y   : chr "c_switch_cost"
     $ sign: chr "positive"

[`tf_entailments()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_entailments.md)
reads each claim against the graph. The signs of the routes between the
two constructs decide whether the graph entails the claim, contradicts
it or leaves it undetermined, and `via` names the propositions the
verdict rests on. For an effect claim that no feedback loop reaches,
`adjustment` gives a smallest set of constructs whose adjustment would
identify the effect in observational data, or a minimal set when more
than 12 constructs are candidates. Here it is the empty set. For other
claims, it is `NA`. `identified` reports identification by adjustment
alone, so an effect without such a set may still be identified by other
means, such as the front-door criterion, and a set for a cause or an
outcome marked latent assumes a measure of it.

``` r

entailed <- tf_entailments(switching)
listed <- function(x) if (identical(x, NA)) NA_character_ else paste(unlist(x), collapse = ", ")
data.frame(
  id = vapply(entailed$claims, function(c) c$id, character(1)),
  kind = vapply(entailed$claims, function(c) c$kind, character(1)),
  sign = vapply(entailed$claims, function(c) c$sign, character(1)),
  verdict = vapply(entailed$claims, function(c) c$verdict, character(1)),
  via = vapply(entailed$claims, function(c) listed(c$via), character(1)),
  adjustment = vapply(entailed$claims, function(c) listed(c$adjustment), character(1))
)
```

         id        kind     sign  verdict    via adjustment
    1 pred1      effect positive entailed     p2           
    2 pred3      effect positive entailed     p3           
    3 pred4 association     zero entailed              <NA>
    4   ph1 association positive entailed p1, p3       <NA>

The derived signs hold when the graph is the causal structure, with no
common cause of two constructs left out unless an association stands for
it, and when each directed relation acts in its stated direction
whatever the other inputs, as in a linear model or a uniformly monotone
one. A verdict whose `faithfulness` is `TRUE` also assumes that effects
do not cancel exactly, along a route of unknown sign or between routes
of opposite signs, and the preregistration and the dossier end its line
with `unless effects cancel exactly`. Under `cycles = "sigma"`, the sign
of an effect further assumes that the system with the intervened
construct held fixed settles, which the stability of the system as
observed does not ensure. The function shows what the propositions
commit the theory to and does not show whether a claim holds in data.
The checklist’s derivation-chain item counts a prediction whose claim
the graph contradicts or leaves open as not derived from the
propositions it cites.

### Equivalent models

Graphs that imply the same conditional independencies are Markov
equivalent, and no test of conditional independence can tell them apart
([Andersson et al., 1997](https://doi.org/10.1214/aos/1031833662)). In
structural equation modelling, this is the problem of equivalent models
([MacCallum et al., 1993](https://doi.org/10.1037/0033-2909.114.1.185)).
[`tf_equivalent_models()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_equivalent_models.md)
marks each directed edge as compelled, pointing the same way in every
equivalent graph, or reversible.

``` r

equivalent <- tf_equivalent_models(switching)
str(equivalent$v_structures)
```

    List of 1
     $ :List of 3
      ..$ a       : chr "c_modality_activation"
      ..$ collider: chr "c_conceptual_access"
      ..$ b       : chr "c_lexical_familiarity"

``` r

data.frame(
  proposition = vapply(equivalent$edges, function(e) listed(e$propositions), character(1)),
  from = vapply(equivalent$edges, function(e) e$from, character(1)),
  to = vapply(equivalent$edges, function(e) e$to, character(1)),
  status = vapply(equivalent$edges, function(e) e$status, character(1))
)
```

      proposition                      from                    to     status
    1          p1 c_sensorimotor_experience c_modality_activation reversible
    2          p2     c_modality_activation         c_switch_cost reversible
    3          p3     c_modality_activation   c_conceptual_access  compelled
    4          p4     c_lexical_familiarity   c_conceptual_access  compelled

The collider at conceptual access compels the two edges into it. The
other two edges are reversible, so no test of conditional independence
can tell whether sensorimotor experience drives modality activation or
the reverse. Telling the direction apart needs an intervention, a
temporal order or distributional assumptions such as non-Gaussian
errors. The function does not know which constructs a study manipulates,
so an edge out of a construct that an experiment sets is listed as
reversible all the same. The rule covers acyclic graphs of directed
relations, so for a theory with a feedback loop or an association the
record says why it was not computed.

``` r

tf_equivalent_models(v1)$reason
```

    [1] "feedback_loop"

### Comparing the theory with a rival

A registered alternative can state its own propositions over the
theory’s constructs, under `alternatives[].propositions`. In grounding
by interaction, perceptual activation follows access to the concept
instead of feeding it.

``` r

rival <- switching$alternatives[[1]]
do.call(rbind, lapply(rival$propositions, as.data.frame))
```

      id                      from                    to  relation
    1 g1 c_sensorimotor_experience c_modality_activation increases
    2 g2       c_conceptual_access c_modality_activation increases
    3 g3     c_modality_activation         c_switch_cost increases
    4 g4     c_lexical_familiarity   c_conceptual_access increases

[`tf_discriminate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_discriminate.md)
sets the two graphs side by side. It lists the claims of the theory on
which the two graphs give opposite verdicts, the independencies one
graph implies and the other does not, and the effects and associations
whose sign differs between them. Each of these is a result that could
tell the two accounts apart.

``` r

compared <- tf_discriminate(switching, "alt_grounding_by_interaction")
compared$markov_equivalent
```

    [1] FALSE

``` r

unlist(compared$counts)
```

    discriminating_claims        independencies      decisive_effects 
                        2                     4                     6 
    decisive_associations 
                        3 

``` r

do.call(rbind, lapply(compared$claims, as.data.frame))
```

          source    id   theory        rival discriminates
    1 prediction pred1 entailed     entailed         FALSE
    2 prediction pred3 entailed contradicted          TRUE
    3 prediction pred4 entailed     entailed         FALSE
    4 phenomenon   ph1 entailed contradicted          TRUE

``` r

writeLines(vapply(compared$independencies,
                  function(i) paste(i$implied_by, i$statement), character(1)))
```

    theory c_sensorimotor_experience _||_ c_conceptual_access | c_modality_activation, c_lexical_familiarity
    rival c_sensorimotor_experience _||_ c_conceptual_access | c_lexical_familiarity
    theory c_modality_activation _||_ c_lexical_familiarity | c_sensorimotor_experience
    rival c_modality_activation _||_ c_lexical_familiarity | c_sensorimotor_experience, c_conceptual_access

The rival can also be a theory of its own, whose constructs are matched
to the theory’s by id. The comparison reads only the propositions each
account states and does not say which account the data favour. The
checklist’s diagnosticity item reads the same verdicts: a prediction
that names a rival in `diagnostic_vs` counts only when the rival’s own
graph does not give its claim the same verdict.

### Preregistration

[`tf_preregister()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_preregister.md)
writes the theory and hypotheses sections of a preregistration as
Markdown. Its header gives the theory’s version and content hash and the
status of the checklist’s derivation chain, read with the document’s
`cycles`, and, when the causal graph has a feedback loop, a line that
says whether the document refuses the loop or reads it by
sigma-separation. A line in italics then says what the document holds
and what must be added before registration. The hypotheses section opens
with the assumptions that the verdicts on the claims rest on. Each
hypothesis is listed with its type, its derivation, its claim and what
the graph says of it, the adjustment an observational test would need,
the auxiliary assumptions that protect it, the rivals it is declared to
discriminate and its test record. The hypotheses section of the
modality-switching theory reads as follows.

``` r

prereg <- tf_preregister(switching)
start <- regexpr("## Hypotheses", prereg, fixed = TRUE)
end <- regexpr("## Sampling plan", prereg, fixed = TRUE)
cat(substr(prereg, start, end - 1))
```

    ## Hypotheses
    _The verdicts on the claims assume that the graph of the propositions is the causal structure, with no omitted common cause of two of its constructs, that each directed relation acts in its stated direction whatever the other inputs (as in a linear model or a uniformly monotone one), that effects do not cancel exactly where a verdict says 'unless effects cancel exactly' (faithfulness) and, for feedback loops read by sigma-separation, that each loop settles to a unique equilibrium, also once the intervened construct is held fixed._

    1. [directional] In property verification with word frequency, word length and property typicality matched across conditions, responses are slower when the property belongs to a different modality from the preceding trial than when it belongs to the same one. (pred1; derives from: p1, p2)
       - Claim: the effect of c_modality_activation on c_switch_cost is positive; entailed by the causal graph through p2
       - Adjustment for an observational test: none needed
       - Auxiliary assumptions: aux1 (core)
       - Test record: untested
    2. [interval] In that design the switch cost lies between 20 and 60 ms, averaged over items and participants. (pred2; derives from: p1, p2)
       - Region the claim allows: [20, 60]
       - Auxiliary assumptions: aux1 (core)
       - Test record: already tested: passed
    3. [point] Concurrent dynamic visual noise removes the advantage of visual properties over auditory properties in semantic categorisation, leaving a difference of zero under load in the same participants who show the advantage without it. (pred3; derives from: p3)
       - Claim: the effect of c_modality_activation on c_conceptual_access is positive; entailed by the causal graph through p3
       - Adjustment for an observational test: none needed
       - Auxiliary assumptions: aux1 (core)
       - Rivals it is declared to discriminate: alt_grounding_by_interaction (its propositions contradict the claim)
       - Test record: untested
    4. [interval] Across a corpus of concrete nouns matched for length, modality-specific perceptual strength and lexical familiarity correlate no more strongly than 0.10 in absolute value. (pred4; derives from: p1, p4)
       - Region the claim allows: [-0.1, 0.1]
       - Claim: c_sensorimotor_experience and c_lexical_familiarity are independent; entailed by the causal graph
       - Auxiliary assumptions: aux2 (core)
       - Rivals it is declared to discriminate: alt_symbol_interdependency (its propositions contradict the claim)
       - Test record: untested

A sampling plan section, the implied conditional independencies, with a
line that says they rest on the omissions of the graph, and a severity
line for each prediction follow. A registry also needs the study design,
the analysis plan and the inference criteria, which a theory file does
not hold, and a template such as PRP-QUANT sets them out ([Bosnjak et
al., 2022](https://doi.org/10.1037/amp0000879)). Passing a `path` also
writes the document to disk, with LF line endings.

### Post-data severity

A prediction with `bounds` states the region of a quantity its claim
allows, and a test outcome can record the estimate the test observed and
its standard error.
[`tf_post_data_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_post_data_severity.md)
computes, for each such outcome, how severely the claim passed. For a
claim with one bound, it is the post-data severity of [Mayo and Spanos
(2006)](https://doi.org/10.1093/bjps/axl003): the probability that the
test would have given a result less in accord with the claim, had the
quantity been at the bound. For a claim with two bounds, it takes the
smaller of the two one-sided values, the package’s own extension, which
equals 1 minus the p value of the z-based two one-sided tests of
equivalence ([Lakens, 2017](https://doi.org/10.1177/1948550617697177)).

The theory’s interval prediction for the switch cost records one
outcome, with illustrative values. A second outcome is added below, as a
replication whose estimate falls above the region.

``` r

replicated <- tf_add_test_outcome(
  switching, "pred2", TRUE, estimate = 63, se = 6,
  observed = "Illustrative values: switch cost 63 ms (SE 6 ms)."
)
tf_post_data_severity(replicated)
```

      prediction_id outcome lower upper estimate se severity
    1         pred2       0    20    60       41  6    0.999
    2         pred2       1    20    60       63  6    0.309

The dossier writes each value beside its outcome in its test record. It
writes a value that rounds to 1 as `> 0.999` and one that rounds to 0 as
`< 0.001`, since a test cannot give certainty, and it marks an outcome
recorded as passed whose estimate lies outside the region and one
recorded as failed whose estimate lies inside it.

``` r

dossier <- tf_dossier(replicated)
start <- regexpr("## Test record", dossier, fixed = TRUE)
end <- regexpr("## Evidence", dossier, fixed = TRUE)
cat(substr(dossier, start, end - 1))
```

    ## Test record

    - pred2: passed; observed: Illustrative values, not a reported result: switch cost 41 ms (SE 6 ms).; post-data severity 0.999 for [20, 60]
    - pred2: passed; observed: Illustrative values: switch cost 63 ms (SE 6 ms).; post-data severity 0.309 for [20, 60]; recorded as passed, with the estimate outside that region

The computation uses a normal approximation and treats the standard
error as known, so it overstates the severity of an estimate inside the
region when the standard error comes from a small sample. The standard
error must describe the sampling distribution of the estimate at the
bound. The value is nominal, so it does not account for selection, such
as a subgroup chosen after seeing the data, and it does not check the
statistical adequacy of the model behind the estimate. A high value does
not show that the claim is true, and the checklist does not read it.

### The dossier

[`tf_dossier()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_dossier.md)
assembles one Markdown document for a reviewer or an editor. Its header
gives the content hash, the checklist version, the checklist score with
its range and the gate, and, when the causal graph has a feedback loop,
how the dossier reads it. A paragraph in italics then says what the
score describes, what the gate checks and what the dossier is: the test
outcomes, evidence, registrations and declared severities are as the
author recorded them, and the dossier checks none of them beyond the
inconsistencies it flags, so it is not an independent audit. Sections on
the checklist, where the two items that decide the gate are marked
`(blocker)`, the severities, the test record, the evidence, the claims
and the causal graph, the equivalent models for observational data, the
rivals and the provenance follow, and the preregistration closes it. The
same theory file gives the same dossier for the same `cycles`, so it can
be committed or attached to a submission. Its header and sections read
as follows.

``` r

dossier <- tf_dossier(switching)
lines <- strsplit(dossier, "\n", fixed = TRUE)[[1]]
writeLines(lines[seq_len(grep("^## Checklist", lines) - 1)])
```

    # theoryforge dossier: Modality switching in grounded conceptual processing

    - Theory ID: modality-switching-2026
    - Content hash: sha256:c8109f9b8b7ca5df9c28ea0b42d799a4e9e608cad9cb0641e6030f9cd7bbb630
    - Maturity: developing
    - Checklist version: 3.1
    - Checklist score: 87.1 (83.5 to 89.2 with equal weights or one weight halved or doubled)
    - Checklist coverage: 0.92
    - Gate: pass
    - Blockers failed: 0

    _Generated by theoryforge from the file with the content hash above. The checklist score describes how completely the file states what checklist 3.1 asks for. Most items read whether a field is filled in or how a prediction is labelled, and stated claims are checked against the causal graph. Test outcomes are read only by the parsimony item, the weights are conventions, and no study has established what difference between two scores is meaningful. The score does not show that the theory is true or well reasoned. The gate reports whether either blocking item failed: at least one prediction is typed point, interval or directional, and every prediction cites declared propositions whose graph entails any claim it states, with no stated phenomenon contradicted. Under the default reading of feedback loops, a claim that names a construct on a loop or downstream of one is not read and blocks nothing. The labels are the author's and are not checked against the statements. Test outcomes, evidence, registrations and declared severities are as the author recorded them. The dossier flags a recorded pass whose estimate lies outside its claimed region, a recorded failure whose estimate lies inside it and a declared severity more than 0.2 above the rubric, and checks nothing else that the author entered. It is not an independent audit._

``` r

grep("^## ", lines, value = TRUE)
```

    [1] "## Checklist"                               
    [2] "## Severity (pre-data rubric of claim form)"
    [3] "## Test record"                             
    [4] "## Evidence"                                
    [5] "## Claims and the causal graph"             
    [6] "## Equivalent models (observational data)"  
    [7] "## Rivals"                                  
    [8] "## Provenance"                              
    [9] "## Preregistration"                         

### Compiling a measurement model

[`tf_compile_sem()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_compile_sem.md)
writes lavaan model syntax for
[`lavaan::sem()`](https://rdrr.io/pkg/lavaan/man/sem.html) and does not
need lavaan installed. Constructs with indicators become latent
variables with `=~`, directed propositions labelled paths with `~` and
associations covariances with `~~`. Comments say whether the paths are
identified, or what identifying them would need, and list the sign each
`increases` or `decreases` proposition states, and the effect each claim
is about is defined with `:=`, so that lavaan estimates the quantity the
claim concerns.

``` r

cat(tf_compile_sem(switching))
```

    # lavaan model generated by theoryforge for modality-switching-2026
    # Written for lavaan::sem(); indicator names are the sanitised measurement entries and must match columns of the data.
    # Measurement model
    c_sensorimotor_experience =~ modality_specific_perceptual_strength_ratings + sensory_experience_ratings + self_reported_frequency_of_first_hand_encounters
    c_modality_activation =~ bold_response_in_modality_specific_sensory_cortex + interference_from_a_concurrent_load_in_the_same_modality
    c_switch_cost =~ switch_minus_repeat_response_time_difference + switch_minus_repeat_error_rate_difference
    c_conceptual_access =~ semantic_categorisation_latency + lexical_decision_latency + accuracy_on_either_task
    c_lexical_familiarity =~ subjective_familiarity_ratings + corpus_frequency_of_the_word_form + age_of_acquisition
    # Structural model
    c_modality_activation ~ b_c_sensorimotor_experience_c_modality_activation*c_sensorimotor_experience
    c_switch_cost ~ b_c_modality_activation_c_switch_cost*c_modality_activation
    c_conceptual_access ~ b_c_modality_activation_c_conceptual_access*c_modality_activation
    c_conceptual_access ~ b_c_lexical_familiarity_c_conceptual_access*c_lexical_familiarity
    # Identification: the paths among the constructs form no loop, and no two constructs are joined by both a path and a covariance (a bow). The path coefficients are therefore generically identified if the measurement model identifies the constructs (Brito & Pearl, 2002). Whether it does has to be checked separately.
    # Signs the theory states, which the fit does not impose
    # b_c_sensorimotor_experience_c_modality_activation > 0 (p1, increases)
    # b_c_modality_activation_c_switch_cost > 0 (p2, increases)
    # b_c_modality_activation_c_conceptual_access > 0 (p3, increases)
    # b_c_lexical_familiarity_c_conceptual_access > 0 (p4, increases)
    # Effects the claims are about, each the sum over the directed paths from cause to outcome of the product of the labels along the path
    # pred1 claims that the effect of c_modality_activation on c_switch_cost is positive.
    effect_c_modality_activation_c_switch_cost := b_c_modality_activation_c_switch_cost
    # pred3 claims that the effect of c_modality_activation on c_conceptual_access is positive.
    effect_c_modality_activation_c_conceptual_access := b_c_modality_activation_c_conceptual_access
    # Covariances the theory fixes at zero (lavaan::sem() frees them by default; delete this block to restore its defaults)
    c_sensorimotor_experience ~~ 0*c_lexical_familiarity
    c_switch_cost ~~ 0*c_conceptual_access

The comment after the structural model says that its paths form no loop
and that no pair of constructs is joined by both a path and a
covariance, so the path coefficients are generically identified if the
measurement model identifies the constructs ([Brito & Pearl,
2002](https://doi.org/10.1207/s15328007sem0904_1)). The last block fixes
at zero the covariance of the two exogenous constructs and the residual
covariance of the two terminal ones, which two of the implied
independencies require.
[`lavaan::sem()`](https://rdrr.io/pkg/lavaan/man/sem.html) frees them by
default, so a fit with its defaults could not refute either statement,
and deleting the block restores the defaults. The indicator names are
the measurement entries made safe for lavaan and must match columns of
the data. A construct with a single indicator is treated as measured
without error. A feedback loop makes the model non-recursive, and such a
model may not be identified ([Bollen,
1989](https://doi.org/10.1002/9781118619179)), so the syntax flags each
loop in a comment and is a starting point for a fit.

## Rendering and depositing

[`tf_render_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_report.md)
writes the dossier as a Quarto source document, ready to render to HTML
or PDF. A theory file may come from someone else, so the header tells
Quarto to run no code, compile no OJS and load no MathJax, the theory’s
text is escaped so that Quarto reads it as text, and a theory whose text
Quarto would decode as a shortcode is refused. With Quarto 1.11, reports
of hostile theory files rendered this way to html, revealjs and
dashboard, and opened in a browser that loaded their scripts and clicked
their links, ran none of the code, shortcodes or scripts the files held.
The escaping holds for Quarto and Pandoc alone: writers of other markup
languages, such as `hugo-md`, `docusaurus-md`, `org` or `mediawiki`,
write the text back for programs that can run it, so render such a file
to `html`, `revealjs`, `dashboard`, `pdf`, `typst`, `docx`, `odt`,
`pptx` or `epub`. Quarto also runs the scripts and filters that
`_quarto.yml`, `_metadata.yml`, `_brand.yml` and `_extensions` name in
the report’s folder or any folder above it, so write the report into a
folder of your own. With `render = FALSE`, the default, it writes the
`.qmd` without calling Quarto, and it returns the path of the file it
wrote.

``` r

report_path <- tf_render_report(switching, tempfile(fileext = ".qmd"))
file.exists(report_path)
```

    [1] TRUE

[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
deposits the dossier on an Open Science Framework node, as
`<id>.dossier.md`. It defaults to `dry_run = TRUE`, which assembles the
request and returns it without sending anything, so the planned deposit
can be inspected offline and without a token.

``` r

str(tf_osf_push(switching, node = "ab12c"))
```

    List of 3
     $ dry_run: logi TRUE
     $ request:List of 4
      ..$ method       : chr "PUT"
      ..$ url          : chr "https://files.osf.io/v1/resources/ab12c/providers/osfstorage/?kind=file&name=modality-switching-2026.dossier.md"
      ..$ filename     : chr "modality-switching-2026.dossier.md"
      ..$ content_bytes: int 15068
     $ note   : chr "set dry_run=FALSE with a valid token and node to perform the upload"

A live deposit needs `dry_run = FALSE`, a personal access token, the
node id and the curl package. OSF refuses a second file with the same
name, which
[`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
reports as an error with HTTP 409. Pass a filename that names the
version, or `overwrite = TRUE` to send the dossier to the existing file
as a new OSF version.

``` r

tf_osf_push(switching, node = "ab12c", token = Sys.getenv("OSF_PAT"),
            dry_run = FALSE)
```

## Visualising the theory

[`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
returns ten views of a theory. Seven are graphs written in Graphviz DOT,
or for the `causal_dag` view in DAGitty’s syntax, and three are SVG
images. The Get started vignette shows the nomological network and the
causal graph. The views below draw the panic-network theory, which
records test outcomes and scope conditions, and each is drawn with
[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md).
The `workflow` view traces the theory from its constructs through its
propositions and predictions to the recorded test outcomes.

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(v1, "workflow", as = "svg"), '</div>', sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNDkwcHQiIGhlaWdodD0iMzA4cHQiIHZpZXdib3g9IjAuMDAgMC4wMCA0ODkuOTggMzA3LjgwIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMjkzLjQpIj48dGl0bGU+CndvcmtmbG93CjwvdGl0bGU+CjxnIGlkPSJjbHVzdDEiIGNsYXNzPSJjbHVzdGVyIj48dGl0bGU+CmNsdXN0ZXJfYnVpbGQKPC90aXRsZT4KPHBhdGggZmlsbD0idHJhbnNwYXJlbnQiIHN0cm9rZT0iI2M0ZDFkOSIgZD0iTTIwLC03MkMyMCwtNzIgMTE2LjA3NTYsLTcyIDExNi4wNzU2LC03MiAxMjIuMDc1NiwtNzIgMTI4LjA3NTYsLTc4IDEyOC4wNzU2LC04NCAxMjguMDc1NiwtODQgMTI4LjA3NTYsLTI1NyAxMjguMDc1NiwtMjU3IDEyOC4wNzU2LC0yNjMgMTIyLjA3NTYsLTI2OSAxMTYuMDc1NiwtMjY5IDExNi4wNzU2LC0yNjkgMjAsLTI2OSAyMCwtMjY5IDE0LC0yNjkgOCwtMjYzIDgsLTI1NyA4LC0yNTcgOCwtODQgOCwtODQgOCwtNzggMTQsLTcyIDIwLC03MiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2OC4wMzc4IiB5PSItMjU1LjEiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzViNzI4NSI+YnVpbGRpbmc8L3RleHQ+PC9nPjxnIGlkPSJjbHVzdDIiIGNsYXNzPSJjbHVzdGVyIj48dGl0bGU+CmNsdXN0ZXJfcmVsYXRlCjwvdGl0bGU+CjxwYXRoIGZpbGw9InRyYW5zcGFyZW50IiBzdHJva2U9IiNjNGQxZDkiIGQ9Ik0xNTYuMDc1NiwtNzBDMTU2LjA3NTYsLTcwIDIxOS4xMzgsLTcwIDIxOS4xMzgsLTcwIDIyNS4xMzgsLTcwIDIzMS4xMzgsLTc2IDIzMS4xMzgsLTgyIDIzMS4xMzgsLTgyIDIzMS4xMzgsLTI1OSAyMzEuMTM4LC0yNTkgMjMxLjEzOCwtMjY1IDIyNS4xMzgsLTI3MSAyMTkuMTM4LC0yNzEgMjE5LjEzOCwtMjcxIDE1Ni4wNzU2LC0yNzEgMTU2LjA3NTYsLTI3MSAxNTAuMDc1NiwtMjcxIDE0NC4wNzU2LC0yNjUgMTQ0LjA3NTYsLTI1OSAxNDQuMDc1NiwtMjU5IDE0NC4wNzU2LC04MiAxNDQuMDc1NiwtODIgMTQ0LjA3NTYsLTc2IDE1MC4wNzU2LC03MCAxNTYuMDc1NiwtNzAiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTg3LjYwNjgiIHk9Ii0yNTcuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjNWI3Mjg1Ij5wcm9wb3NpdGlvbnM8L3RleHQ+PC9nPjxnIGlkPSJjbHVzdDMiIGNsYXNzPSJjbHVzdGVyIj48dGl0bGU+CmNsdXN0ZXJfcHJlZGljdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJ0cmFuc3BhcmVudCIgc3Ryb2tlPSIjYzRkMWQ5IiBkPSJNMjU5LjEzOCwtOEMyNTkuMTM4LC04IDMzMC4xNiwtOCAzMzAuMTYsLTggMzM2LjE2LC04IDM0Mi4xNiwtMTQgMzQyLjE2LC0yMCAzNDIuMTYsLTIwIDM0Mi4xNiwtMjU5IDM0Mi4xNiwtMjU5IDM0Mi4xNiwtMjY1IDMzNi4xNiwtMjcxIDMzMC4xNiwtMjcxIDMzMC4xNiwtMjcxIDI1OS4xMzgsLTI3MSAyNTkuMTM4LC0yNzEgMjUzLjEzOCwtMjcxIDI0Ny4xMzgsLTI2NSAyNDcuMTM4LC0yNTkgMjQ3LjEzOCwtMjU5IDI0Ny4xMzgsLTIwIDI0Ny4xMzgsLTIwIDI0Ny4xMzgsLTE0IDI1My4xMzgsLTggMjU5LjEzOCwtOCIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyOTQuNjQ5IiB5PSItMjU3LjEiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzViNzI4NSI+cHJlZGljdGlvbnM8L3RleHQ+PC9nPjxnIGlkPSJjbHVzdDQiIGNsYXNzPSJjbHVzdGVyIj48dGl0bGU+CmNsdXN0ZXJfdGVzdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJ0cmFuc3BhcmVudCIgc3Ryb2tlPSIjYzRkMWQ5IiBkPSJNMzcwLjE2LC0xMzJDMzcwLjE2LC0xMzIgNDQxLjE4MiwtMTMyIDQ0MS4xODIsLTEzMiA0NDcuMTgyLC0xMzIgNDUzLjE4MiwtMTM4IDQ1My4xODIsLTE0NCA0NTMuMTgyLC0xNDQgNDUzLjE4MiwtMjU5IDQ1My4xODIsLTI1OSA0NTMuMTgyLC0yNjUgNDQ3LjE4MiwtMjcxIDQ0MS4xODIsLTI3MSA0NDEuMTgyLC0yNzEgMzcwLjE2LC0yNzEgMzcwLjE2LC0yNzEgMzY0LjE2LC0yNzEgMzU4LjE2LC0yNjUgMzU4LjE2LC0yNTkgMzU4LjE2LC0yNTkgMzU4LjE2LC0xNDQgMzU4LjE2LC0xNDQgMzU4LjE2LC0xMzggMzY0LjE2LC0xMzIgMzcwLjE2LC0xMzIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDA1LjY3MSIgeT0iLTI1Ny4xIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiM1YjcyODUiPnRlc3Rpbmc8L3RleHQ+PC9nPjwhLS0gY19hcm91c2FsIC0tPjxnIGlkPSJub2RlMSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19hcm91c2FsCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0xMDAuMjEyLC0yNDAuNDAyQzEwMC4yMTIsLTI0MC40MDIgMzUuODYzNiwtMjQwLjQwMiAzNS44NjM2LC0yNDAuNDAyIDI5Ljg2MzYsLTI0MC40MDIgMjMuODYzNiwtMjM0LjQwMiAyMy44NjM2LC0yMjguNDAyIDIzLjg2MzYsLTIyOC40MDIgMjMuODYzNiwtMjExLjU5OCAyMy44NjM2LC0yMTEuNTk4IDIzLjg2MzYsLTIwNS41OTggMjkuODYzNiwtMTk5LjU5OCAzNS44NjM2LC0xOTkuNTk4IDM1Ljg2MzYsLTE5OS41OTggMTAwLjIxMiwtMTk5LjU5OCAxMDAuMjEyLC0xOTkuNTk4IDEwNi4yMTIsLTE5OS41OTggMTEyLjIxMiwtMjA1LjU5OCAxMTIuMjEyLC0yMTEuNTk4IDExMi4yMTIsLTIxMS41OTggMTEyLjIxMiwtMjI4LjQwMiAxMTIuMjEyLC0yMjguNDAyIDExMi4yMTIsLTIzNC40MDIgMTA2LjIxMiwtMjQwLjQwMiAxMDAuMjEyLC0yNDAuNDAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjY4LjAzNzgiIHk9Ii0yMjMuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5QaHlzaW9sb2dpY2FsPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjY4LjAzNzgiIHk9Ii0yMTAuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hcm91c2FsPC90ZXh0PjwvZz48IS0tIHByb3BfcDEgLS0+PGcgaWQ9Im5vZGU0IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpwcm9wX3AxCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNmYmYxZGMiIHN0cm9rZT0iIzljNmIxNCIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0yMTEuMTY5MiwtMjQyLjQwMkMyMTEuMTY5MiwtMjQyLjQwMiAxNjQuMDQ0NCwtMjQyLjQwMiAxNjQuMDQ0NCwtMjQyLjQwMiAxNTguMDQ0NCwtMjQyLjQwMiAxNTIuMDQ0NCwtMjM2LjQwMiAxNTIuMDQ0NCwtMjMwLjQwMiAxNTIuMDQ0NCwtMjMwLjQwMiAxNTIuMDQ0NCwtMjEzLjU5OCAxNTIuMDQ0NCwtMjEzLjU5OCAxNTIuMDQ0NCwtMjA3LjU5OCAxNTguMDQ0NCwtMjAxLjU5OCAxNjQuMDQ0NCwtMjAxLjU5OCAxNjQuMDQ0NCwtMjAxLjU5OCAyMTEuMTY5MiwtMjAxLjU5OCAyMTEuMTY5MiwtMjAxLjU5OCAyMTcuMTY5MiwtMjAxLjU5OCAyMjMuMTY5MiwtMjA3LjU5OCAyMjMuMTY5MiwtMjEzLjU5OCAyMjMuMTY5MiwtMjEzLjU5OCAyMjMuMTY5MiwtMjMwLjQwMiAyMjMuMTY5MiwtMjMwLjQwMiAyMjMuMTY5MiwtMjM2LjQwMiAyMTcuMTY5MiwtMjQyLjQwMiAyMTEuMTY5MiwtMjQyLjQwMiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxODcuNjA2OCIgeT0iLTIyNS4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnAxPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjE4Ny42MDY4IiB5PSItMjEyLjEiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+aW5jcmVhc2VzPC90ZXh0PjwvZz48IS0tIGNfYXJvdXNhbCYjNDU7Jmd0O3Byb3BfcDEgLS0+PGcgaWQ9ImVkZ2UxIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpjX2Fyb3VzYWwtJmd0O3Byb3BfcDEKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMTEyLjIyMTIsLTIyMC43MzlDMTIyLjgxNTMsLTIyMC45MTYyIDEzNC4xMTIxLC0yMjEuMTA1MiAxNDQuNjQ5NiwtMjIxLjI4MTUiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjE0NC43NjU1LC0yMjMuNzMzNyAxNTEuODA1NiwtMjIxLjQwMTIgMTQ0Ljg0NzYsLTIxOC44MzQzIDE0NC43NjU1LC0yMjMuNzMzNyI+PC9wb2x5Z29uPjwvZz48IS0tIGNfcGVyY2VpdmVkX3RocmVhdCAtLT48ZyBpZD0ibm9kZTIiIGNsYXNzPSJub2RlIj48dGl0bGU+CmNfcGVyY2VpdmVkX3RocmVhdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMTA4LjExMzQsLTE3OEMxMDguMTEzNCwtMTc4IDI3Ljk2MjIsLTE3OCAyNy45NjIyLC0xNzggMjEuOTYyMiwtMTc4IDE1Ljk2MjIsLTE3MiAxNS45NjIyLC0xNjYgMTUuOTYyMiwtMTY2IDE1Ljk2MjIsLTE1NCAxNS45NjIyLC0xNTQgMTUuOTYyMiwtMTQ4IDIxLjk2MjIsLTE0MiAyNy45NjIyLC0xNDIgMjcuOTYyMiwtMTQyIDEwOC4xMTM0LC0xNDIgMTA4LjExMzQsLTE0MiAxMTQuMTEzNCwtMTQyIDEyMC4xMTM0LC0xNDggMTIwLjExMzQsLTE1NCAxMjAuMTEzNCwtMTU0IDEyMC4xMTM0LC0xNjYgMTIwLjExMzQsLTE2NiAxMjAuMTEzNCwtMTcyIDExNC4xMTM0LC0xNzggMTA4LjExMzQsLTE3OCIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2OC4wMzc4IiB5PSItMTU2LjciIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+UGVyY2VpdmVkCnRocmVhdDwvdGV4dD48L2c+PCEtLSBwcm9wX3AyIC0tPjxnIGlkPSJub2RlNSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJvcF9wMgo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZmJmMWRjIiBzdHJva2U9IiM5YzZiMTQiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMjExLjE2OTIsLTExOC40MDJDMjExLjE2OTIsLTExOC40MDIgMTY0LjA0NDQsLTExOC40MDIgMTY0LjA0NDQsLTExOC40MDIgMTU4LjA0NDQsLTExOC40MDIgMTUyLjA0NDQsLTExMi40MDIgMTUyLjA0NDQsLTEwNi40MDIgMTUyLjA0NDQsLTEwNi40MDIgMTUyLjA0NDQsLTg5LjU5OCAxNTIuMDQ0NCwtODkuNTk4IDE1Mi4wNDQ0LC04My41OTggMTU4LjA0NDQsLTc3LjU5OCAxNjQuMDQ0NCwtNzcuNTk4IDE2NC4wNDQ0LC03Ny41OTggMjExLjE2OTIsLTc3LjU5OCAyMTEuMTY5MiwtNzcuNTk4IDIxNy4xNjkyLC03Ny41OTggMjIzLjE2OTIsLTgzLjU5OCAyMjMuMTY5MiwtODkuNTk4IDIyMy4xNjkyLC04OS41OTggMjIzLjE2OTIsLTEwNi40MDIgMjIzLjE2OTIsLTEwNi40MDIgMjIzLjE2OTIsLTExMi40MDIgMjE3LjE2OTIsLTExOC40MDIgMjExLjE2OTIsLTExOC40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTg3LjYwNjgiIHk9Ii0xMDEuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wMjwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxODcuNjA2OCIgeT0iLTg4LjEiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+aW5jcmVhc2VzPC90ZXh0PjwvZz48IS0tIGNfcGVyY2VpdmVkX3RocmVhdCYjNDU7Jmd0O3Byb3BfcDIgLS0+PGcgaWQ9ImVkZ2UzIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpjX3BlcmNlaXZlZF90aHJlYXQtJmd0O3Byb3BfcDIKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMTA2LjMxMDQsLTE0MS45MTA1QzExMy41NzQ3LC0xMzguMzY1IDEyMS4wODY4LC0xMzQuNjIxMyAxMjguMDc1NiwtMTMxIDEzMy43Nzc0LC0xMjguMDQ1NSAxMzkuNzQxMSwtMTI0Ljg1ODQgMTQ1LjU5ODYsLTEyMS42NzA0IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIxNDYuOTMyNywtMTIzLjczMzEgMTUxLjg5NTQsLTExOC4yMjE4IDE0NC41NzksLTExOS40MzU0IDE0Ni45MzI3LC0xMjMuNzMzMSI+PC9wb2x5Z29uPjwvZz48IS0tIHByb3BfcDMgLS0+PGcgaWQ9Im5vZGU2IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpwcm9wX3AzCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNmYmYxZGMiIHN0cm9rZT0iIzljNmIxNCIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0yMDQuOTUxNywtMTgwLjQwMkMyMDQuOTUxNywtMTgwLjQwMiAxNzAuMjYxOSwtMTgwLjQwMiAxNzAuMjYxOSwtMTgwLjQwMiAxNjQuMjYxOSwtMTgwLjQwMiAxNTguMjYxOSwtMTc0LjQwMiAxNTguMjYxOSwtMTY4LjQwMiAxNTguMjYxOSwtMTY4LjQwMiAxNTguMjYxOSwtMTUxLjU5OCAxNTguMjYxOSwtMTUxLjU5OCAxNTguMjYxOSwtMTQ1LjU5OCAxNjQuMjYxOSwtMTM5LjU5OCAxNzAuMjYxOSwtMTM5LjU5OCAxNzAuMjYxOSwtMTM5LjU5OCAyMDQuOTUxNywtMTM5LjU5OCAyMDQuOTUxNywtMTM5LjU5OCAyMTAuOTUxNywtMTM5LjU5OCAyMTYuOTUxNywtMTQ1LjU5OCAyMTYuOTUxNywtMTUxLjU5OCAyMTYuOTUxNywtMTUxLjU5OCAyMTYuOTUxNywtMTY4LjQwMiAyMTYuOTUxNywtMTY4LjQwMiAyMTYuOTUxNywtMTc0LjQwMiAyMTAuOTUxNywtMTgwLjQwMiAyMDQuOTUxNywtMTgwLjQwMiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxODcuNjA2OCIgeT0iLTE2My4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnAzPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjE4Ny42MDY4IiB5PSItMTUwLjEiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+Y2F1c2VzPC90ZXh0PjwvZz48IS0tIGNfcGVyY2VpdmVkX3RocmVhdCYjNDU7Jmd0O3Byb3BfcDMgLS0+PGcgaWQ9ImVkZ2U1IiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpjX3BlcmNlaXZlZF90aHJlYXQtJmd0O3Byb3BfcDMKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMTIwLjEzNDcsLTE2MEMxMzAuNDY1NCwtMTYwIDE0MS4xMDc2LC0xNjAgMTUwLjc5OTUsLTE2MCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMTUxLjAwNDksLTE2Mi40NTAxIDE1OC4wMDQ4LC0xNjAgMTUxLjAwNDgsLTE1Ny41NTAxIDE1MS4wMDQ5LC0xNjIuNDUwMSI+PC9wb2x5Z29uPjwvZz48IS0tIGNfYXZvaWRhbmNlIC0tPjxnIGlkPSJub2RlMyIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19hdm9pZGFuY2UKPC90aXRsZT4KPHBhdGggZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTkzLjg4OTksLTEyMC40MDJDOTMuODg5OSwtMTIwLjQwMiA0Mi4xODU3LC0xMjAuNDAyIDQyLjE4NTcsLTEyMC40MDIgMzYuMTg1NywtMTIwLjQwMiAzMC4xODU3LC0xMTQuNDAyIDMwLjE4NTcsLTEwOC40MDIgMzAuMTg1NywtMTA4LjQwMiAzMC4xODU3LC05MS41OTggMzAuMTg1NywtOTEuNTk4IDMwLjE4NTcsLTg1LjU5OCAzNi4xODU3LC03OS41OTggNDIuMTg1NywtNzkuNTk4IDQyLjE4NTcsLTc5LjU5OCA5My44ODk5LC03OS41OTggOTMuODg5OSwtNzkuNTk4IDk5Ljg4OTksLTc5LjU5OCAxMDUuODg5OSwtODUuNTk4IDEwNS44ODk5LC05MS41OTggMTA1Ljg4OTksLTkxLjU5OCAxMDUuODg5OSwtMTA4LjQwMiAxMDUuODg5OSwtMTA4LjQwMiAxMDUuODg5OSwtMTE0LjQwMiA5OS44ODk5LC0xMjAuNDAyIDkzLjg4OTksLTEyMC40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNjguMDM3OCIgeT0iLTEwMy4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPkF2b2lkYW5jZTwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2OC4wMzc4IiB5PSItOTAuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5iZWhhdmlvdXI8L3RleHQ+PC9nPjwhLS0gcHJvcF9wMSYjNDU7Jmd0O2NfcGVyY2VpdmVkX3RocmVhdCAtLT48ZyBpZD0iZWRnZTIiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDEtJmd0O2NfcGVyY2VpdmVkX3RocmVhdAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIHN0cm9rZS1kYXNoYXJyYXk9IjUsMiIgZD0iTTE1MS44OTU0LC0yMDEuNzc4MkMxNDQuMDg5NSwtMTk3LjQ3NzcgMTM1LjgzOTgsLTE5My4wMjMxIDEyOC4wNzU2LC0xODkgMTIzLjE2MTYsLTE4Ni40NTM3IDExNy45ODg5LC0xODMuODQ3IDExMi44MjU1LC0xODEuMjkxMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMTEzLjY3MzQsLTE3OC45NzgxIDEwNi4zMTA0LC0xNzguMDg5NSAxMTEuNTEyMiwtMTgzLjM3NTggMTEzLjY3MzQsLTE3OC45NzgxIj48L3BvbHlnb24+PC9nPjwhLS0gcHJlZF9wcmVkMSAtLT48ZyBpZD0ibm9kZTciIGNsYXNzPSJub2RlIj48dGl0bGU+CnByZWRfcHJlZDEKPC90aXRsZT4KPHBhdGggZmlsbD0iI2U3ZWRmNSIgc3Ryb2tlPSIjMzM1NjdhIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTMwOS42NDksLTI0Mi40MDJDMzA5LjY0OSwtMjQyLjQwMiAyNzkuNjQ5LC0yNDIuNDAyIDI3OS42NDksLTI0Mi40MDIgMjczLjY0OSwtMjQyLjQwMiAyNjcuNjQ5LC0yMzYuNDAyIDI2Ny42NDksLTIzMC40MDIgMjY3LjY0OSwtMjMwLjQwMiAyNjcuNjQ5LC0yMTMuNTk4IDI2Ny42NDksLTIxMy41OTggMjY3LjY0OSwtMjA3LjU5OCAyNzMuNjQ5LC0yMDEuNTk4IDI3OS42NDksLTIwMS41OTggMjc5LjY0OSwtMjAxLjU5OCAzMDkuNjQ5LC0yMDEuNTk4IDMwOS42NDksLTIwMS41OTggMzE1LjY0OSwtMjAxLjU5OCAzMjEuNjQ5LC0yMDcuNTk4IDMyMS42NDksLTIxMy41OTggMzIxLjY0OSwtMjEzLjU5OCAzMjEuNjQ5LC0yMzAuNDAyIDMyMS42NDksLTIzMC40MDIgMzIxLjY0OSwtMjM2LjQwMiAzMTUuNjQ5LC0yNDIuNDAyIDMwOS42NDksLTI0Mi40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMjk0LjY0OSIgeT0iLTIyNS4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWQxPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii0yMTIuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wb2ludDwvdGV4dD48L2c+PCEtLSBwcm9wX3AxJiM0NTsmZ3Q7cHJlZF9wcmVkMSAtLT48ZyBpZD0iZWRnZTciIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDEtJmd0O3ByZWRfcHJlZDEKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMjIzLjI1MDMsLTIyMkMyMzUuMjM3MSwtMjIyIDI0OC41NzU1LC0yMjIgMjYwLjQ0ODcsLTIyMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjYwLjYyNywtMjI0LjQ1MDEgMjY3LjYyNjksLTIyMiAyNjAuNjI2OSwtMjE5LjU1MDEgMjYwLjYyNywtMjI0LjQ1MDEiPjwvcG9seWdvbj48L2c+PCEtLSBwcmVkX3ByZWRfaW5kZXAgLS0+PGcgaWQ9Im5vZGUxMCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJlZF9wcmVkX2luZGVwCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlN2VkZjUiIHN0cm9rZT0iIzMzNTY3YSIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0zMjIuMTcxLC0xODAuNDAyQzMyMi4xNzEsLTE4MC40MDIgMjY3LjEyNywtMTgwLjQwMiAyNjcuMTI3LC0xODAuNDAyIDI2MS4xMjcsLTE4MC40MDIgMjU1LjEyNywtMTc0LjQwMiAyNTUuMTI3LC0xNjguNDAyIDI1NS4xMjcsLTE2OC40MDIgMjU1LjEyNywtMTUxLjU5OCAyNTUuMTI3LC0xNTEuNTk4IDI1NS4xMjcsLTE0NS41OTggMjYxLjEyNywtMTM5LjU5OCAyNjcuMTI3LC0xMzkuNTk4IDI2Ny4xMjcsLTEzOS41OTggMzIyLjE3MSwtMTM5LjU5OCAzMjIuMTcxLC0xMzkuNTk4IDMyOC4xNzEsLTEzOS41OTggMzM0LjE3MSwtMTQ1LjU5OCAzMzQuMTcxLC0xNTEuNTk4IDMzNC4xNzEsLTE1MS41OTggMzM0LjE3MSwtMTY4LjQwMiAzMzQuMTcxLC0xNjguNDAyIDMzNC4xNzEsLTE3NC40MDIgMzI4LjE3MSwtMTgwLjQwMiAzMjIuMTcxLC0xODAuNDAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii0xNjMuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wcmVkX2luZGVwPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii0xNTAuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5pbnRlcnZhbDwvdGV4dD48L2c+PCEtLSBwcm9wX3AxJiM0NTsmZ3Q7cHJlZF9wcmVkX2luZGVwIC0tPjxnIGlkPSJlZGdlMTEiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDEtJmd0O3ByZWRfcHJlZF9pbmRlcAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0yMjIuNjU2NCwtMjAxLjY5ODlDMjMyLjQ1MjEsLTE5Ni4wMjUxIDI0My4xODg2LC0xODkuODA2NCAyNTMuMzExMiwtMTgzLjk0MzMiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjI1NC42OTEzLC0xODUuOTc1MyAyNTkuNTIwNiwtMTgwLjM0NjcgMjUyLjIzNTQsLTE4MS43MzUyIDI1NC42OTEzLC0xODUuOTc1MyI+PC9wb2x5Z29uPjwvZz48IS0tIHByb3BfcDImIzQ1OyZndDtjX2F2b2lkYW5jZSAtLT48ZyBpZD0iZWRnZTQiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDItJmd0O2NfYXZvaWRhbmNlCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgc3Ryb2tlLWRhc2hhcnJheT0iNSwyIiBkPSJNMTUyLjA1NTksLTk4LjU5NDdDMTM5Ljc3ODUsLTk4LjggMTI1Ljg1OTgsLTk5LjAzMjggMTEyLjkzMywtOTkuMjQ5IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIxMTIuODI4MiwtOTYuODAwNCAxMDUuODcwMiwtOTkuMzY3MiAxMTIuOTEwMiwtMTAxLjY5OTcgMTEyLjgyODIsLTk2LjgwMDQiPjwvcG9seWdvbj48L2c+PCEtLSBwcmVkX3ByZWQyIC0tPjxnIGlkPSJub2RlOCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJlZF9wcmVkMgo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMzEyLjU5NiwtNTYuNDAyQzMxMi41OTYsLTU2LjQwMiAyNzYuNzAyLC01Ni40MDIgMjc2LjcwMiwtNTYuNDAyIDI3MC43MDIsLTU2LjQwMiAyNjQuNzAyLC01MC40MDIgMjY0LjcwMiwtNDQuNDAyIDI2NC43MDIsLTQ0LjQwMiAyNjQuNzAyLC0yNy41OTggMjY0LjcwMiwtMjcuNTk4IDI2NC43MDIsLTIxLjU5OCAyNzAuNzAyLC0xNS41OTggMjc2LjcwMiwtMTUuNTk4IDI3Ni43MDIsLTE1LjU5OCAzMTIuNTk2LC0xNS41OTggMzEyLjU5NiwtMTUuNTk4IDMxOC41OTYsLTE1LjU5OCAzMjQuNTk2LC0yMS41OTggMzI0LjU5NiwtMjcuNTk4IDMyNC41OTYsLTI3LjU5OCAzMjQuNTk2LC00NC40MDIgMzI0LjU5NiwtNDQuNDAyIDMyNC41OTYsLTUwLjQwMiAzMTguNTk2LC01Ni40MDIgMzEyLjU5NiwtNTYuNDAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii0zOS4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWQyPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii0yNi4xIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmludGVydmFsPC90ZXh0PjwvZz48IS0tIHByb3BfcDImIzQ1OyZndDtwcmVkX3ByZWQyIC0tPjxnIGlkPSJlZGdlOSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KcHJvcF9wMi0mZ3Q7cHJlZF9wcmVkMgo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0yMjIuNjU2NCwtNzcuNjk4OUMyMzQuMTgwMywtNzEuMDI0MSAyNDcuMDA2MywtNjMuNTk1MiAyNTguNjAyOSwtNTYuODc4MyIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjYwLjA3MzUsLTU4Ljg1NzggMjY0LjkwMjksLTUzLjIyOTMgMjU3LjYxNzYsLTU0LjYxNzcgMjYwLjA3MzUsLTU4Ljg1NzgiPjwvcG9seWdvbj48L2c+PCEtLSBwcmVkX3ByZWQzIC0tPjxnIGlkPSJub2RlOSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJlZF9wcmVkMwo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMzE5Ljc2NTEsLTExOC40MDJDMzE5Ljc2NTEsLTExOC40MDIgMjY5LjUzMjksLTExOC40MDIgMjY5LjUzMjksLTExOC40MDIgMjYzLjUzMjksLTExOC40MDIgMjU3LjUzMjksLTExMi40MDIgMjU3LjUzMjksLTEwNi40MDIgMjU3LjUzMjksLTEwNi40MDIgMjU3LjUzMjksLTg5LjU5OCAyNTcuNTMyOSwtODkuNTk4IDI1Ny41MzI5LC04My41OTggMjYzLjUzMjksLTc3LjU5OCAyNjkuNTMyOSwtNzcuNTk4IDI2OS41MzI5LC03Ny41OTggMzE5Ljc2NTEsLTc3LjU5OCAzMTkuNzY1MSwtNzcuNTk4IDMyNS43NjUxLC03Ny41OTggMzMxLjc2NTEsLTgzLjU5OCAzMzEuNzY1MSwtODkuNTk4IDMzMS43NjUxLC04OS41OTggMzMxLjc2NTEsLTEwNi40MDIgMzMxLjc2NTEsLTEwNi40MDIgMzMxLjc2NTEsLTExMi40MDIgMzI1Ljc2NTEsLTExOC40MDIgMzE5Ljc2NTEsLTExOC40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMjk0LjY0OSIgeT0iLTEwMS4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWQzPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI5NC42NDkiIHk9Ii04OC4xIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmRpcmVjdGlvbmFsPC90ZXh0PjwvZz48IS0tIHByb3BfcDImIzQ1OyZndDtwcmVkX3ByZWQzIC0tPjxnIGlkPSJlZGdlMTAiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDItJmd0O3ByZWRfcHJlZDMKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMjIzLjI1MDMsLTk4QzIzMS44ODgzLC05OCAyNDEuMjI4MiwtOTggMjUwLjIxNTksLTk4IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIyNTAuMzI4MywtMTAwLjQ1MDEgMjU3LjMyODIsLTk4IDI1MC4zMjgyLC05NS41NTAxIDI1MC4zMjgzLC0xMDAuNDUwMSI+PC9wb2x5Z29uPjwvZz48IS0tIHByb3BfcDImIzQ1OyZndDtwcmVkX3ByZWRfaW5kZXAgLS0+PGcgaWQ9ImVkZ2UxMiIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KcHJvcF9wMi0mZ3Q7cHJlZF9wcmVkX2luZGVwCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTIyMi42NTY0LC0xMTguMzAxMUMyMzIuNDUyMSwtMTIzLjk3NDkgMjQzLjE4ODYsLTEzMC4xOTM2IDI1My4zMTEyLC0xMzYuMDU2NyIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjUyLjIzNTQsLTEzOC4yNjQ4IDI1OS41MjA2LC0xMzkuNjUzMyAyNTQuNjkxMywtMTM0LjAyNDcgMjUyLjIzNTQsLTEzOC4yNjQ4Ij48L3BvbHlnb24+PC9nPjwhLS0gcHJvcF9wMyYjNDU7Jmd0O2NfYXJvdXNhbCAtLT48ZyBpZD0iZWRnZTYiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnByb3BfcDMtJmd0O2NfYXJvdXNhbAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIHN0cm9rZS1kYXNoYXJyYXk9IjUsMiIgZD0iTTE1OC4xMjcxLC0xNzQuNzkzQzE0NS4xNTg2LC0xODEuMzAwNiAxMjkuNjAzNiwtMTg5LjEwNjEgMTE1LjA5NjksLTE5Ni4zODU3IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIxMTMuNjc2LC0xOTQuMzU3NCAxMDguNTE4NCwtMTk5LjY4NjcgMTE1Ljg3MzcsLTE5OC43MzY5IDExMy42NzYsLTE5NC4zNTc0Ij48L3BvbHlnb24+PC9nPjwhLS0gcHJvcF9wMyYjNDU7Jmd0O3ByZWRfcHJlZDEgLS0+PGcgaWQ9ImVkZ2U4IiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpwcm9wX3AzLSZndDtwcmVkX3ByZWQxCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTIxNy4xMzk5LC0xNzcuMTA1OUMyMzAuNzcwNSwtMTg1LjAwMDkgMjQ3LjAxODMsLTE5NC40MTE4IDI2MS4xMDg4LC0yMDIuNTczMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjYwLjEyODYsLTIwNC44MzY3IDI2Ny40MTM4LC0yMDYuMjI1MSAyNjIuNTg0NSwtMjAwLjU5NjYgMjYwLjEyODYsLTIwNC44MzY3Ij48L3BvbHlnb24+PC9nPjwhLS0gcHJvcF9wMyYjNDU7Jmd0O3ByZWRfcHJlZF9pbmRlcCAtLT48ZyBpZD0iZWRnZTEzIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpwcm9wX3AzLSZndDtwcmVkX3ByZWRfaW5kZXAKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMjE3LjEzOTksLTE2MEMyMjYuNTkyNSwtMTYwIDIzNy4zMDM3LC0xNjAgMjQ3LjY4MTIsLTE2MCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjQ3Ljc5MjgsLTE2Mi40NTAxIDI1NC43OTI4LC0xNjAgMjQ3Ljc5MjgsLTE1Ny41NTAxIDI0Ny43OTI4LC0xNjIuNDUwMSI+PC9wb2x5Z29uPjwvZz48IS0tIG91dGNvbWVfcHJlZDEgLS0+PGcgaWQ9Im5vZGUxMSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4Kb3V0Y29tZV9wcmVkMQo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTVmMmU3IiBzdHJva2U9IiMzZTdhNDYiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNDIzLjYzMjQsLTI0Mi40MDJDNDIzLjYzMjQsLTI0Mi40MDIgMzg3LjcwOTYsLTI0Mi40MDIgMzg3LjcwOTYsLTI0Mi40MDIgMzgxLjcwOTYsLTI0Mi40MDIgMzc1LjcwOTYsLTIzNi40MDIgMzc1LjcwOTYsLTIzMC40MDIgMzc1LjcwOTYsLTIzMC40MDIgMzc1LjcwOTYsLTIxMy41OTggMzc1LjcwOTYsLTIxMy41OTggMzc1LjcwOTYsLTIwNy41OTggMzgxLjcwOTYsLTIwMS41OTggMzg3LjcwOTYsLTIwMS41OTggMzg3LjcwOTYsLTIwMS41OTggNDIzLjYzMjQsLTIwMS41OTggNDIzLjYzMjQsLTIwMS41OTggNDI5LjYzMjQsLTIwMS41OTggNDM1LjYzMjQsLTIwNy41OTggNDM1LjYzMjQsLTIxMy41OTggNDM1LjYzMjQsLTIxMy41OTggNDM1LjYzMjQsLTIzMC40MDIgNDM1LjYzMjQsLTIzMC40MDIgNDM1LjYzMjQsLTIzNi40MDIgNDI5LjYzMjQsLTI0Mi40MDIgNDIzLjYzMjQsLTI0Mi40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDA1LjY3MSIgeT0iLTIyNS4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWQxPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjQwNS42NzEiIHk9Ii0yMTIuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wYXNzZWQ8L3RleHQ+PC9nPjwhLS0gcHJlZF9wcmVkMSYjNDU7Jmd0O291dGNvbWVfcHJlZDEgLS0+PGcgaWQ9ImVkZ2UxNCIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KcHJlZF9wcmVkMS0mZ3Q7b3V0Y29tZV9wcmVkMQo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0zMjEuODA4LC0yMjJDMzM1LjgyMDYsLTIyMiAzNTMuMTI4LC0yMjIgMzY4LjM3MzksLTIyMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMzY4LjY2OTIsLTIyNC40NTAxIDM3NS42NjkxLC0yMjIgMzY4LjY2OTEsLTIxOS41NTAxIDM2OC42NjkyLC0yMjQuNDUwMSI+PC9wb2x5Z29uPjwvZz48IS0tIG91dGNvbWVfcHJlZF9pbmRlcCAtLT48ZyBpZD0ibm9kZTEyIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpvdXRjb21lX3ByZWRfaW5kZXAKPC90aXRsZT4KPHBhdGggZmlsbD0iI2Y5ZTVlNCIgc3Ryb2tlPSIjYjI0NTNjIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTQzMy4xOTMsLTE4MC40MDJDNDMzLjE5MywtMTgwLjQwMiAzNzguMTQ5LC0xODAuNDAyIDM3OC4xNDksLTE4MC40MDIgMzcyLjE0OSwtMTgwLjQwMiAzNjYuMTQ5LC0xNzQuNDAyIDM2Ni4xNDksLTE2OC40MDIgMzY2LjE0OSwtMTY4LjQwMiAzNjYuMTQ5LC0xNTEuNTk4IDM2Ni4xNDksLTE1MS41OTggMzY2LjE0OSwtMTQ1LjU5OCAzNzIuMTQ5LC0xMzkuNTk4IDM3OC4xNDksLTEzOS41OTggMzc4LjE0OSwtMTM5LjU5OCA0MzMuMTkzLC0xMzkuNTk4IDQzMy4xOTMsLTEzOS41OTggNDM5LjE5MywtMTM5LjU5OCA0NDUuMTkzLC0xNDUuNTk4IDQ0NS4xOTMsLTE1MS41OTggNDQ1LjE5MywtMTUxLjU5OCA0NDUuMTkzLC0xNjguNDAyIDQ0NS4xOTMsLTE2OC40MDIgNDQ1LjE5MywtMTc0LjQwMiA0MzkuMTkzLC0xODAuNDAyIDQzMy4xOTMsLTE4MC40MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDA1LjY3MSIgeT0iLTE2My4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWRfaW5kZXA8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNDA1LjY3MSIgeT0iLTE1MC4xIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmZhaWxlZDwvdGV4dD48L2c+PCEtLSBwcmVkX3ByZWRfaW5kZXAmIzQ1OyZndDtvdXRjb21lX3ByZWRfaW5kZXAgLS0+PGcgaWQ9ImVkZ2UxNSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KcHJlZF9wcmVkX2luZGVwLSZndDtvdXRjb21lX3ByZWRfaW5kZXAKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMzM0LjQxNjksLTE2MEMzNDIuMjI5NCwtMTYwIDM1MC40OTU0LC0xNjAgMzU4LjUyMjYsLTE2MCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMzU4LjgwNzYsLTE2Mi40NTAxIDM2NS44MDc2LC0xNjAgMzU4LjgwNzYsLTE1Ny41NTAxIDM1OC44MDc2LC0xNjIuNDUwMSI+PC9wb2x5Z29uPjwvZz48L2c+PC9zdmc+)

The `context` view places the theory among its scope conditions and the
rivals it is meant to outpredict.

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(v1, "context", as = "svg"), '</div>', sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNTkzcHQiIGhlaWdodD0iMzEzcHQiIHZpZXdib3g9IjAuMDAgMC4wMCA1OTIuNzEgMzEzLjIwIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMjk4LjgpIj48dGl0bGU+CmNvbnRleHQKPC90aXRsZT4KPCEtLSB0aGVvcnkgLS0+PGcgaWQ9Im5vZGUxIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgp0aGVvcnkKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iIzEyMjgzYSIgc3Ryb2tlPSIjMTIyODNhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjI3Ny44MDg0IiBjeT0iLTE0NC4yIiByeD0iNzcuODE3NSIgcnk9IjI4LjYzNDQiPjwvZWxsaXBzZT48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyNzcuODA4NCIgeT0iLTE0Ny41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiNmZmZmZmYiPk5ldHdvcmsKdGhlb3J5IG9mPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI3Ny44MDg0IiB5PSItMTM0LjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iI2ZmZmZmZiI+cGFuaWMKZGlzb3JkZXI8L3RleHQ+PC9nPjwhLS0gY19hcm91c2FsIC0tPjxnIGlkPSJub2RlMiIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19hcm91c2FsCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik01MzguNTQ2NCwtMjg0LjYwMkM1MzguNTQ2NCwtMjg0LjYwMiA0NzQuMTk4LC0yODQuNjAyIDQ3NC4xOTgsLTI4NC42MDIgNDY4LjE5OCwtMjg0LjYwMiA0NjIuMTk4LC0yNzguNjAyIDQ2Mi4xOTgsLTI3Mi42MDIgNDYyLjE5OCwtMjcyLjYwMiA0NjIuMTk4LC0yNTUuNzk4IDQ2Mi4xOTgsLTI1NS43OTggNDYyLjE5OCwtMjQ5Ljc5OCA0NjguMTk4LC0yNDMuNzk4IDQ3NC4xOTgsLTI0My43OTggNDc0LjE5OCwtMjQzLjc5OCA1MzguNTQ2NCwtMjQzLjc5OCA1MzguNTQ2NCwtMjQzLjc5OCA1NDQuNTQ2NCwtMjQzLjc5OCA1NTAuNTQ2NCwtMjQ5Ljc5OCA1NTAuNTQ2NCwtMjU1Ljc5OCA1NTAuNTQ2NCwtMjU1Ljc5OCA1NTAuNTQ2NCwtMjcyLjYwMiA1NTAuNTQ2NCwtMjcyLjYwMiA1NTAuNTQ2NCwtMjc4LjYwMiA1NDQuNTQ2NCwtMjg0LjYwMiA1MzguNTQ2NCwtMjg0LjYwMiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1MDYuMzcyMiIgeT0iLTI2Ny41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPlBoeXNpb2xvZ2ljYWw8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTA2LjM3MjIiIHk9Ii0yNTQuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hcm91c2FsPC90ZXh0PjwvZz48IS0tIHRoZW9yeSYjNDU7Jmd0O2NfYXJvdXNhbCAtLT48ZyBpZD0iZWRnZTEiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnRoZW9yeS0mZ3Q7Y19hcm91c2FsCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTMyMi4xODcyLC0xNjcuOTQzOUMzMzcuODIzOCwtMTc2LjI3OTQgMzU1LjUzNDMsLTE4NS42ODU5IDM3MS43MTcsLTE5NC4yIDQwMS4yNzM3LC0yMDkuNzUwNSA0MzQuNTc0MSwtMjI3LjA2MzQgNDYwLjY2NDQsLTI0MC41ODA4IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSI0NTkuNzkzLC0yNDIuODg4NSA0NjcuMTM1NSwtMjQzLjkzMjMgNDYyLjA0NjUsLTIzOC41Mzc1IDQ1OS43OTMsLTI0Mi44ODg1Ij48L3BvbHlnb24+PC9nPjwhLS0gY19wZXJjZWl2ZWRfdGhyZWF0IC0tPjxnIGlkPSJub2RlMyIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY19wZXJjZWl2ZWRfdGhyZWF0CjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik01NDYuNDQ3OCwtMjIyLjJDNTQ2LjQ0NzgsLTIyMi4yIDQ2Ni4yOTY2LC0yMjIuMiA0NjYuMjk2NiwtMjIyLjIgNDYwLjI5NjYsLTIyMi4yIDQ1NC4yOTY2LC0yMTYuMiA0NTQuMjk2NiwtMjEwLjIgNDU0LjI5NjYsLTIxMC4yIDQ1NC4yOTY2LC0xOTguMiA0NTQuMjk2NiwtMTk4LjIgNDU0LjI5NjYsLTE5Mi4yIDQ2MC4yOTY2LC0xODYuMiA0NjYuMjk2NiwtMTg2LjIgNDY2LjI5NjYsLTE4Ni4yIDU0Ni40NDc4LC0xODYuMiA1NDYuNDQ3OCwtMTg2LjIgNTUyLjQ0NzgsLTE4Ni4yIDU1OC40NDc4LC0xOTIuMiA1NTguNDQ3OCwtMTk4LjIgNTU4LjQ0NzgsLTE5OC4yIDU1OC40NDc4LC0yMTAuMiA1NTguNDQ3OCwtMjEwLjIgNTU4LjQ0NzgsLTIxNi4yIDU1Mi40NDc4LC0yMjIuMiA1NDYuNDQ3OCwtMjIyLjIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTA2LjM3MjIiIHk9Ii0yMDAuOSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5QZXJjZWl2ZWQKdGhyZWF0PC90ZXh0PjwvZz48IS0tIHRoZW9yeSYjNDU7Jmd0O2NfcGVyY2VpdmVkX3RocmVhdCAtLT48ZyBpZD0iZWRnZTIiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnRoZW9yeS0mZ3Q7Y19wZXJjZWl2ZWRfdGhyZWF0CjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTM0MS4xNzI2LC0xNjAuODMzN0MzNzQuMzUxMiwtMTY5LjU0MzMgNDE0LjcyNzIsLTE4MC4xNDI0IDQ0Ny4yNTczLC0xODguNjgxOCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iNDQ2LjY4MTcsLTE5MS4wNjM3IDQ1NC4wNzQ0LC0xOTAuNDcxNCA0NDcuOTI1OSwtMTg2LjMyNDMgNDQ2LjY4MTcsLTE5MS4wNjM3Ij48L3BvbHlnb24+PC9nPjwhLS0gY19hdm9pZGFuY2UgLS0+PGcgaWQ9Im5vZGU0IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpjX2F2b2lkYW5jZQo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNTMyLjIyNDMsLTE2NC42MDJDNTMyLjIyNDMsLTE2NC42MDIgNDgwLjUyMDEsLTE2NC42MDIgNDgwLjUyMDEsLTE2NC42MDIgNDc0LjUyMDEsLTE2NC42MDIgNDY4LjUyMDEsLTE1OC42MDIgNDY4LjUyMDEsLTE1Mi42MDIgNDY4LjUyMDEsLTE1Mi42MDIgNDY4LjUyMDEsLTEzNS43OTggNDY4LjUyMDEsLTEzNS43OTggNDY4LjUyMDEsLTEyOS43OTggNDc0LjUyMDEsLTEyMy43OTggNDgwLjUyMDEsLTEyMy43OTggNDgwLjUyMDEsLTEyMy43OTggNTMyLjIyNDMsLTEyMy43OTggNTMyLjIyNDMsLTEyMy43OTggNTM4LjIyNDMsLTEyMy43OTggNTQ0LjIyNDMsLTEyOS43OTggNTQ0LjIyNDMsLTEzNS43OTggNTQ0LjIyNDMsLTEzNS43OTggNTQ0LjIyNDMsLTE1Mi42MDIgNTQ0LjIyNDMsLTE1Mi42MDIgNTQ0LjIyNDMsLTE1OC42MDIgNTM4LjIyNDMsLTE2NC42MDIgNTMyLjIyNDMsLTE2NC42MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTA2LjM3MjIiIHk9Ii0xNDcuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5Bdm9pZGFuY2U8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTA2LjM3MjIiIHk9Ii0xMzQuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5iZWhhdmlvdXI8L3RleHQ+PC9nPjwhLS0gdGhlb3J5JiM0NTsmZ3Q7Y19hdm9pZGFuY2UgLS0+PGcgaWQ9ImVkZ2UzIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgp0aGVvcnktJmd0O2NfYXZvaWRhbmNlCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTM1NS44Mjc4LC0xNDQuMkMzOTEuMDI2OCwtMTQ0LjIgNDMxLjM0NTksLTE0NC4yIDQ2MS4zOTQyLC0xNDQuMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iNDYxLjQxNTEsLTE0Ni42NTAxIDQ2OC40MTUxLC0xNDQuMiA0NjEuNDE1MSwtMTQxLjc1MDEgNDYxLjQxNTEsLTE0Ni42NTAxIj48L3BvbHlnb24+PC9nPjwhLS0gYWx0X2NvZ25pdGl2ZSAtLT48ZyBpZD0ibm9kZTEwIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgphbHRfY29nbml0aXZlCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNmMWYxZjEiIHN0cm9rZT0iIzhhOGE4YSIgc3Ryb2tlLXdpZHRoPSIxLjEiIHN0cm9rZS1kYXNoYXJyYXk9IjUsMiIgZD0iTTU1MS45NDQ1LC0xMDIuNjAyQzU1MS45NDQ1LC0xMDIuNjAyIDQ2MC43OTk5LC0xMDIuNjAyIDQ2MC43OTk5LC0xMDIuNjAyIDQ1NC43OTk5LC0xMDIuNjAyIDQ0OC43OTk5LC05Ni42MDIgNDQ4Ljc5OTksLTkwLjYwMiA0NDguNzk5OSwtOTAuNjAyIDQ0OC43OTk5LC03My43OTggNDQ4Ljc5OTksLTczLjc5OCA0NDguNzk5OSwtNjcuNzk4IDQ1NC43OTk5LC02MS43OTggNDYwLjc5OTksLTYxLjc5OCA0NjAuNzk5OSwtNjEuNzk4IDU1MS45NDQ1LC02MS43OTggNTUxLjk0NDUsLTYxLjc5OCA1NTcuOTQ0NSwtNjEuNzk4IDU2My45NDQ1LC02Ny43OTggNTYzLjk0NDUsLTczLjc5OCA1NjMuOTQ0NSwtNzMuNzk4IDU2My45NDQ1LC05MC42MDIgNTYzLjk0NDUsLTkwLjYwMiA1NjMuOTQ0NSwtOTYuNjAyIDU1Ny45NDQ1LC0xMDIuNjAyIDU1MS45NDQ1LC0xMDIuNjAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjUwNi4zNzIyIiB5PSItODUuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5Db2duaXRpdmUKbW9kZWwgb2Y8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTA2LjM3MjIiIHk9Ii03Mi4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnBhbmljPC90ZXh0PjwvZz48IS0tIHRoZW9yeSYjNDU7Jmd0O2FsdF9jb2duaXRpdmUgLS0+PGcgaWQ9ImVkZ2U5IiBjbGFzcz0iZWRnZSI+PHRpdGxlPgp0aGVvcnktJmd0O2FsdF9jb2duaXRpdmUKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBzdHJva2UtZGFzaGFycmF5PSI1LDIiIGQ9Ik0zNDAuNTY2OCwtMTI3LjE3NjJDMzcxLjg5NzEsLTExOC42Nzc2IDQwOS43NjE2LC0xMDguNDA2NSA0NDEuMzkyMiwtOTkuODI2NCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iNDQyLjM0MiwtMTAyLjEwNzQgNDQ4LjQ1NjQsLTk3LjkxMDIgNDQxLjA1OTEsLTk3LjM3ODMgNDQyLjM0MiwtMTAyLjEwNzQiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI0MDIuMjc2NSIgeT0iLTExOS4yIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPmNvbnRyYXN0cwp3aXRoPC90ZXh0PjwvZz48IS0tIGFsdF9iaW9sb2dpY2FsIC0tPjxnIGlkPSJub2RlMTEiIGNsYXNzPSJub2RlIj48dGl0bGU+CmFsdF9iaW9sb2dpY2FsCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNmMWYxZjEiIHN0cm9rZT0iIzhhOGE4YSIgc3Ryb2tlLXdpZHRoPSIxLjEiIHN0cm9rZS1kYXNoYXJyYXk9IjUsMiIgZD0iTTU0Ni40MzU3LC00MC42MDJDNTQ2LjQzNTcsLTQwLjYwMiA0NjYuMzA4NywtNDAuNjAyIDQ2Ni4zMDg3LC00MC42MDIgNDYwLjMwODcsLTQwLjYwMiA0NTQuMzA4NywtMzQuNjAyIDQ1NC4zMDg3LC0yOC42MDIgNDU0LjMwODcsLTI4LjYwMiA0NTQuMzA4NywtMTEuNzk4IDQ1NC4zMDg3LC0xMS43OTggNDU0LjMwODcsLTUuNzk4IDQ2MC4zMDg3LC4yMDIgNDY2LjMwODcsLjIwMiA0NjYuMzA4NywuMjAyIDU0Ni40MzU3LC4yMDIgNTQ2LjQzNTcsLjIwMiA1NTIuNDM1NywuMjAyIDU1OC40MzU3LC01Ljc5OCA1NTguNDM1NywtMTEuNzk4IDU1OC40MzU3LC0xMS43OTggNTU4LjQzNTcsLTI4LjYwMiA1NTguNDM1NywtMjguNjAyIDU1OC40MzU3LC0zNC42MDIgNTUyLjQzNTcsLTQwLjYwMiA1NDYuNDM1NywtNDAuNjAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjUwNi4zNzIyIiB5PSItMjMuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5CaW9sb2dpY2FsCm1vZGVsPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjUwNi4zNzIyIiB5PSItMTAuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5vZgpwYW5pYzwvdGV4dD48L2c+PCEtLSB0aGVvcnkmIzQ1OyZndDthbHRfYmlvbG9naWNhbCAtLT48ZyBpZD0iZWRnZTEwIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgp0aGVvcnktJmd0O2FsdF9iaW9sb2dpY2FsCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgc3Ryb2tlLWRhc2hhcnJheT0iNSwyIiBkPSJNMzE1LjYwOTYsLTExOS4xMDdDMzMyLjUxNDIsLTEwOC4yMzc1IDM1Mi44NDc2LC05NS42Mzk1IDM3MS43MTcsLTg1LjIgMzk4LjUxMDUsLTcwLjM3NjUgNDI5LjIwMTgsLTU1LjQxMzEgNDU0LjUxMDEsLTQzLjU4NjEiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjQ1NS44NDU4LC00NS42NjY5IDQ2MS4xNTkzLC00MC40OTI5IDQ1My43NzksLTQxLjIyNDEgNDU1Ljg0NTgsLTQ1LjY2NjkiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI0MDIuMjc2NSIgeT0iLTg4LjIiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+Y29udHJhc3RzCndpdGg8L3RleHQ+PC9nPjwhLS0gc2NvcGUxIC0tPjxnIGlkPSJub2RlNSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4Kc2NvcGUxCjwvdGl0bGU+Cjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjU3LjgzNTMiIHk9Ii0yNjIuOSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hZHVsdHM8L3RleHQ+PC9nPjwhLS0gc2NvcGUxJiM0NTsmZ3Q7dGhlb3J5IC0tPjxnIGlkPSJlZGdlNCIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4Kc2NvcGUxLSZndDt0aGVvcnkKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBzdHJva2UtZGFzaGFycmF5PSIxLDUiIGQ9Ik04NC45NjM0LC0yNTIuNzQyNEM5NC42NzI3LC0yNDcuODg3NiAxMDUuNjgyNiwtMjQyLjMzODUgMTE1LjY3MDcsLTIzNy4yIDE0Ni4xNTg5LC0yMjEuNTE1MSAxNTQuMDY5NCwtMjE4LjEwMjcgMTgzLjg5OTcsLTIwMS4yIDE5OS44NjY3LC0xOTIuMTUyNiAyMTcuMDk4NiwtMTgxLjg1MzMgMjMyLjM4ODMsLTE3Mi41MjE1IiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIyMzMuNjc2LC0xNzQuNjA1OSAyMzguMzY3LC0xNjguODYxNiAyMzEuMTE3NywtMTcwLjQyNjcgMjMzLjY3NiwtMTc0LjYwNTkiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxNTcuNzg1MiIgeT0iLTIzMS4yIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPmhvbGRzCndpdGhpbjwvdGV4dD48L2c+PCEtLSBzY29wZTIgLS0+PGcgaWQ9Im5vZGU2IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpzY29wZTIKPC90aXRsZT4KPHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTcuODM1MyIgeT0iLTIwOS41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPm5vbi1jbGluaWNhbDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1Ny44MzUzIiB5PSItMTk2LjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+YmFzZWxpbmU8L3RleHQ+PC9nPjwhLS0gc2NvcGUyJiM0NTsmZ3Q7dGhlb3J5IC0tPjxnIGlkPSJlZGdlNSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4Kc2NvcGUyLSZndDt0aGVvcnkKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBzdHJva2UtZGFzaGFycmF5PSIxLDUiIGQ9Ik05Ny40MTYyLC0xOTUuMDQ0QzEyOC4zOTEsLTE4Ni4zMTM3IDE3Mi4yMTgzLC0xNzMuOTYwOCAyMDguOTE2NiwtMTYzLjYxNzMiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjIwOS42MDg1LC0xNjUuOTY3OSAyMTUuNjgxMywtMTYxLjcxMDcgMjA4LjI3OTIsLTE2MS4yNTE2IDIwOS42MDg1LC0xNjUuOTY3OSI+PC9wb2x5Z29uPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjE1Ny43ODUyIiB5PSItMTg3LjIiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+aG9sZHMKd2l0aGluPC90ZXh0PjwvZz48IS0tIHNjb3BlMyAtLT48ZyBpZD0ibm9kZTciIGNsYXNzPSJub2RlIj48dGl0bGU+CnNjb3BlMwo8L3RpdGxlPgo8dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1Ny44MzUzIiB5PSItMTQ3LjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+bm8KYmV0YS1ibG9ja2VyPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjU3LjgzNTMiIHk9Ii0xMzQuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5tZWRpY2F0aW9uPC90ZXh0PjwvZz48IS0tIHNjb3BlMyYjNDU7Jmd0O3RoZW9yeSAtLT48ZyBpZD0iZWRnZTYiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnNjb3BlMy0mZ3Q7dGhlb3J5CjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgc3Ryb2tlLWRhc2hhcnJheT0iMSw1IiBkPSJNMTA3Ljc1MDYsLTE0NC4yQzEzMi43NTgxLC0xNDQuMiAxNjMuNzQyMSwtMTQ0LjIgMTkyLjM4NDIsLTE0NC4yIiAvPjxwb2x5Z29uIGZpbGw9IiM3YjkwOWYiIHN0cm9rZT0iIzdiOTA5ZiIgcG9pbnRzPSIxOTIuNjEwNiwtMTQ2LjY1MDEgMTk5LjYxMDUsLTE0NC4yIDE5Mi42MTA1LC0xNDEuNzUwMSAxOTIuNjEwNiwtMTQ2LjY1MDEiPjwvcG9seWdvbj48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxNTcuNzg1MiIgeT0iLTE0Ny4yIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPmhvbGRzCndpdGhpbjwvdGV4dD48L2c+PCEtLSBzY29wZTQgLS0+PGcgaWQ9Im5vZGU4IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpzY29wZTQKPC90aXRsZT4KPHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTcuODM1MyIgeT0iLTgwLjkiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+d2FraW5nCmhvdXJzPC90ZXh0PjwvZz48IS0tIHNjb3BlNCYjNDU7Jmd0O3RoZW9yeSAtLT48ZyBpZD0iZWRnZTciIGNsYXNzPSJlZGdlIj48dGl0bGU+CnNjb3BlNC0mZ3Q7dGhlb3J5CjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgc3Ryb2tlLWRhc2hhcnJheT0iMSw1IiBkPSJNMTAyLjM1MDIsLTk2LjM0MTlDMTMyLjcxNTMsLTEwNC42MjQzIDE3My41NDgzLC0xMTUuNzYxOSAyMDguMTgyMiwtMTI1LjIwODciIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjIwNy42MjMzLC0xMjcuNTk1NyAyMTUuMDIxMywtMTI3LjA3NDIgMjA4LjkxMjgsLTEyMi44Njg0IDIwNy42MjMzLC0xMjcuNTk1NyI+PC9wb2x5Z29uPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjE1Ny43ODUyIiB5PSItMTIwLjIiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+aG9sZHMKd2l0aGluPC90ZXh0PjwvZz48IS0tIHNjb3BlNSAtLT48ZyBpZD0ibm9kZTkiIGNsYXNzPSJub2RlIj48dGl0bGU+CnNjb3BlNQo8L3RpdGxlPgo8dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1Ny44MzUzIiB5PSItMjIuOSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5jb21tdW5pdHkKc2FtcGxlPC90ZXh0PjwvZz48IS0tIHNjb3BlNSYjNDU7Jmd0O3RoZW9yeSAtLT48ZyBpZD0iZWRnZTgiIGNsYXNzPSJlZGdlIj48dGl0bGU+CnNjb3BlNS0mZ3Q7dGhlb3J5CjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgc3Ryb2tlLWRhc2hhcnJheT0iMSw1IiBkPSJNOTYuNTg4NSwtNDQuMjYzNUMxMjEuNzM2LC01Ni4yMjg1IDE1NS4wNzAzLC03Mi41NDc4IDE4My44OTk3LC04OC4yIDE5OS42NjQ0LC05Ni43NTkgMjE2LjU4NjgsLTEwNi42Mjk5IDIzMS42NjM5LC0xMTUuNjc3OCIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMjMwLjc0MzgsLTExNy45ODM5IDIzOC4wMDM4LC0xMTkuNDk4OSAyMzMuMjczMiwtMTEzLjc4NzEgMjMwLjc0MzgsLTExNy45ODM5Ij48L3BvbHlnb24+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTU3Ljc4NTIiIHk9Ii05MS4yIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPmhvbGRzCndpdGhpbjwvdGV4dD48L2c+PC9nPjwvc3ZnPg==)

The `pipeline` view links each prediction to its test outcomes, one node
for each, so a failed replication appears beside the pass it followed.
The `provenance` view draws the provenance log.

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(v1, "pipeline", as = "svg"), '</div>', sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMTk5cHQiIGhlaWdodD0iMjU1cHQiIHZpZXdib3g9IjAuMDAgMC4wMCAxOTkuMjggMjU1LjIwIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMjQwLjgpIj48dGl0bGU+CnBpcGVsaW5lCjwvdGl0bGU+CjwhLS0gcHJlZDEgLS0+PGcgaWQ9Im5vZGUxIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpwcmVkMQo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNTQuNTExLC0yMjYuNjAyQzU0LjUxMSwtMjI2LjYwMiAyNC41MTEsLTIyNi42MDIgMjQuNTExLC0yMjYuNjAyIDE4LjUxMSwtMjI2LjYwMiAxMi41MTEsLTIyMC42MDIgMTIuNTExLC0yMTQuNjAyIDEyLjUxMSwtMjE0LjYwMiAxMi41MTEsLTE5Ny43OTggMTIuNTExLC0xOTcuNzk4IDEyLjUxMSwtMTkxLjc5OCAxOC41MTEsLTE4NS43OTggMjQuNTExLC0xODUuNzk4IDI0LjUxMSwtMTg1Ljc5OCA1NC41MTEsLTE4NS43OTggNTQuNTExLC0xODUuNzk4IDYwLjUxMSwtMTg1Ljc5OCA2Ni41MTEsLTE5MS43OTggNjYuNTExLC0xOTcuNzk4IDY2LjUxMSwtMTk3Ljc5OCA2Ni41MTEsLTIxNC42MDIgNjYuNTExLC0yMTQuNjAyIDY2LjUxMSwtMjIwLjYwMiA2MC41MTEsLTIyNi42MDIgNTQuNTExLC0yMjYuNjAyIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjM5LjUxMSIgeT0iLTIwOS41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWQxPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjM5LjUxMSIgeT0iLTE5Ni4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnBvaW50PC90ZXh0PjwvZz48IS0tIHByZWQyIC0tPjxnIGlkPSJub2RlMiIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJlZDIKPC90aXRsZT4KPHBhdGggZmlsbD0iI2U3ZWRmNSIgc3Ryb2tlPSIjMzM1NjdhIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTU3LjQ1OCwtMTY0LjYwMkM1Ny40NTgsLTE2NC42MDIgMjEuNTY0LC0xNjQuNjAyIDIxLjU2NCwtMTY0LjYwMiAxNS41NjQsLTE2NC42MDIgOS41NjQsLTE1OC42MDIgOS41NjQsLTE1Mi42MDIgOS41NjQsLTE1Mi42MDIgOS41NjQsLTEzNS43OTggOS41NjQsLTEzNS43OTggOS41NjQsLTEyOS43OTggMTUuNTY0LC0xMjMuNzk4IDIxLjU2NCwtMTIzLjc5OCAyMS41NjQsLTEyMy43OTggNTcuNDU4LC0xMjMuNzk4IDU3LjQ1OCwtMTIzLjc5OCA2My40NTgsLTEyMy43OTggNjkuNDU4LC0xMjkuNzk4IDY5LjQ1OCwtMTM1Ljc5OCA2OS40NTgsLTEzNS43OTggNjkuNDU4LC0xNTIuNjAyIDY5LjQ1OCwtMTUyLjYwMiA2OS40NTgsLTE1OC42MDIgNjMuNDU4LC0xNjQuNjAyIDU3LjQ1OCwtMTY0LjYwMiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzOS41MTEiIHk9Ii0xNDcuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wcmVkMjwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzOS41MTEiIHk9Ii0xMzQuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5pbnRlcnZhbDwvdGV4dD48L2c+PCEtLSBwcmVkMSYjNDU7Jmd0O3ByZWQyIC0tPjwhLS0gcmVzdWx0X3ByZWQxIC0tPjxnIGlkPSJub2RlNSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcmVzdWx0X3ByZWQxCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlNWYyZTciIHN0cm9rZT0iIzNlN2E0NiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0xNTguNzEzMiwtMjI0LjJDMTU4LjcxMzIsLTIyNC4yIDEyMi43OTA0LC0yMjQuMiAxMjIuNzkwNCwtMjI0LjIgMTE2Ljc5MDQsLTIyNC4yIDExMC43OTA0LC0yMTguMiAxMTAuNzkwNCwtMjEyLjIgMTEwLjc5MDQsLTIxMi4yIDExMC43OTA0LC0yMDAuMiAxMTAuNzkwNCwtMjAwLjIgMTEwLjc5MDQsLTE5NC4yIDExNi43OTA0LC0xODguMiAxMjIuNzkwNCwtMTg4LjIgMTIyLjc5MDQsLTE4OC4yIDE1OC43MTMyLC0xODguMiAxNTguNzEzMiwtMTg4LjIgMTY0LjcxMzIsLTE4OC4yIDE3MC43MTMyLC0xOTQuMiAxNzAuNzEzMiwtMjAwLjIgMTcwLjcxMzIsLTIwMC4yIDE3MC43MTMyLC0yMTIuMiAxNzAuNzEzMiwtMjEyLjIgMTcwLjcxMzIsLTIxOC4yIDE2NC43MTMyLC0yMjQuMiAxNTguNzEzMiwtMjI0LjIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTQwLjc1MTgiIHk9Ii0yMDIuOSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wYXNzZWQ8L3RleHQ+PC9nPjwhLS0gcHJlZDEmIzQ1OyZndDtyZXN1bHRfcHJlZDEgLS0+PGcgaWQ9ImVkZ2U0IiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpwcmVkMS0mZ3Q7cmVzdWx0X3ByZWQxCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTY2LjY0MTcsLTIwNi4yQzc4LjAwMDksLTIwNi4yIDkxLjM4NzksLTIwNi4yIDEwMy42MzY3LC0yMDYuMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMTAzLjY5MzEsLTIwOC42NTAxIDExMC42OTMxLC0yMDYuMiAxMDMuNjkzMSwtMjAzLjc1MDEgMTAzLjY5MzEsLTIwOC42NTAxIj48L3BvbHlnb24+PC9nPjwhLS0gcHJlZDMgLS0+PGcgaWQ9Im5vZGUzIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpwcmVkMwo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNjQuNjI3MSwtMTAyLjYwMkM2NC42MjcxLC0xMDIuNjAyIDE0LjM5NDksLTEwMi42MDIgMTQuMzk0OSwtMTAyLjYwMiA4LjM5NDksLTEwMi42MDIgMi4zOTQ5LC05Ni42MDIgMi4zOTQ5LC05MC42MDIgMi4zOTQ5LC05MC42MDIgMi4zOTQ5LC03My43OTggMi4zOTQ5LC03My43OTggMi4zOTQ5LC02Ny43OTggOC4zOTQ5LC02MS43OTggMTQuMzk0OSwtNjEuNzk4IDE0LjM5NDksLTYxLjc5OCA2NC42MjcxLC02MS43OTggNjQuNjI3MSwtNjEuNzk4IDcwLjYyNzEsLTYxLjc5OCA3Ni42MjcxLC02Ny43OTggNzYuNjI3MSwtNzMuNzk4IDc2LjYyNzEsLTczLjc5OCA3Ni42MjcxLC05MC42MDIgNzYuNjI3MSwtOTAuNjAyIDc2LjYyNzEsLTk2LjYwMiA3MC42MjcxLC0xMDIuNjAyIDY0LjYyNzEsLTEwMi42MDIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMzkuNTExIiB5PSItODUuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5wcmVkMzwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzOS41MTEiIHk9Ii03Mi4zIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmRpcmVjdGlvbmFsPC90ZXh0PjwvZz48IS0tIHByZWQyJiM0NTsmZ3Q7cHJlZDMgLS0+PCEtLSBwcmVkX2luZGVwIC0tPjxnIGlkPSJub2RlNCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KcHJlZF9pbmRlcAo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNNjcuMDMzLC00MC42MDJDNjcuMDMzLC00MC42MDIgMTEuOTg5LC00MC42MDIgMTEuOTg5LC00MC42MDIgNS45ODksLTQwLjYwMiAtLjAxMSwtMzQuNjAyIC0uMDExLC0yOC42MDIgLS4wMTEsLTI4LjYwMiAtLjAxMSwtMTEuNzk4IC0uMDExLC0xMS43OTggLS4wMTEsLTUuNzk4IDUuOTg5LC4yMDIgMTEuOTg5LC4yMDIgMTEuOTg5LC4yMDIgNjcuMDMzLC4yMDIgNjcuMDMzLC4yMDIgNzMuMDMzLC4yMDIgNzkuMDMzLC01Ljc5OCA3OS4wMzMsLTExLjc5OCA3OS4wMzMsLTExLjc5OCA3OS4wMzMsLTI4LjYwMiA3OS4wMzMsLTI4LjYwMiA3OS4wMzMsLTM0LjYwMiA3My4wMzMsLTQwLjYwMiA2Ny4wMzMsLTQwLjYwMiIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIzOS41MTEiIHk9Ii0yMy41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPnByZWRfaW5kZXA8L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMzkuNTExIiB5PSItMTAuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5pbnRlcnZhbDwvdGV4dD48L2c+PCEtLSBwcmVkMyYjNDU7Jmd0O3ByZWRfaW5kZXAgLS0+PCEtLSByZXN1bHRfcHJlZF9pbmRlcCAtLT48ZyBpZD0ibm9kZTYiIGNsYXNzPSJub2RlIj48dGl0bGU+CnJlc3VsdF9wcmVkX2luZGVwCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNmOWU1ZTQiIHN0cm9rZT0iI2IyNDUzYyIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0xNTUuNzUxOCwtMzguMkMxNTUuNzUxOCwtMzguMiAxMjUuNzUxOCwtMzguMiAxMjUuNzUxOCwtMzguMiAxMTkuNzUxOCwtMzguMiAxMTMuNzUxOCwtMzIuMiAxMTMuNzUxOCwtMjYuMiAxMTMuNzUxOCwtMjYuMiAxMTMuNzUxOCwtMTQuMiAxMTMuNzUxOCwtMTQuMiAxMTMuNzUxOCwtOC4yIDExOS43NTE4LC0yLjIgMTI1Ljc1MTgsLTIuMiAxMjUuNzUxOCwtMi4yIDE1NS43NTE4LC0yLjIgMTU1Ljc1MTgsLTIuMiAxNjEuNzUxOCwtMi4yIDE2Ny43NTE4LC04LjIgMTY3Ljc1MTgsLTE0LjIgMTY3Ljc1MTgsLTE0LjIgMTY3Ljc1MTgsLTI2LjIgMTY3Ljc1MTgsLTI2LjIgMTY3Ljc1MTgsLTMyLjIgMTYxLjc1MTgsLTM4LjIgMTU1Ljc1MTgsLTM4LjIiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTQwLjc1MTgiIHk9Ii0xNi45IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmZhaWxlZDwvdGV4dD48L2c+PCEtLSBwcmVkX2luZGVwJiM0NTsmZ3Q7cmVzdWx0X3ByZWRfaW5kZXAgLS0+PGcgaWQ9ImVkZ2U1IiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpwcmVkX2luZGVwLSZndDtyZXN1bHRfcHJlZF9pbmRlcAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik03OS4yMzM1LC0yMC4yQzg4LjIzNTUsLTIwLjIgOTcuNzIwMSwtMjAuMiAxMDYuNDc0NCwtMjAuMiIgLz48cG9seWdvbiBmaWxsPSIjN2I5MDlmIiBzdHJva2U9IiM3YjkwOWYiIHBvaW50cz0iMTA2LjYyOTUsLTIyLjY1MDEgMTEzLjYyOTQsLTIwLjIgMTA2LjYyOTQsLTE3Ljc1MDEgMTA2LjYyOTUsLTIyLjY1MDEiPjwvcG9seWdvbj48L2c+PC9nPjwvc3ZnPg==)

The `venn`, `rigour` and `severity` views are returned as SVG. The
`venn` view draws the boundary conditions of the first three constructs
as overlapping sets, the `rigour` view the checklist as a grid of
statuses and the `severity` view one bar per prediction.

``` r

cat('<div class="tf-figure">', tf_diagram(v1, "rigour"), '</div>', sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSI0NjAiIGhlaWdodD0iMzYwIiB2aWV3Ym94PSIwIDAgNDYwIDM2MCIgZm9udC1mYW1pbHk9InNhbnMtc2VyaWYiIGZvbnQtc2l6ZT0iMTMiPjx0ZXh0IHg9IjIwIiB5PSIyOCIgZm9udC1zaXplPSIxNSI+Q2hlY2tsaXN0IDMuMTwvdGV4dD48dGV4dCB4PSIyMCIgeT0iNDYiPmNoZWNrbGlzdCBzY29yZSA4OC4wLCBnYXRlIHBhc3M8L3RleHQ+PHJlY3QgeD0iMjAiIHk9IjYwIiB3aWR0aD0iMTYiIGhlaWdodD0iMTYiIHJ4PSIzIiBmaWxsPSIjNGNhZjUwIiAvPjx0ZXh0IHg9IjQ0IiB5PSI3MiI+ZmFsc2lmaWFiaWxpdHk8L3RleHQ+PHRleHQgeD0iMzIwIiB5PSI3MiI+cGFzczwvdGV4dD48cmVjdCB4PSIyMCIgeT0iODQiIHdpZHRoPSIxNiIgaGVpZ2h0PSIxNiIgcng9IjMiIGZpbGw9IiM0Y2FmNTAiIC8+PHRleHQgeD0iNDQiIHk9Ijk2Ij5wcmVjaXNpb248L3RleHQ+PHRleHQgeD0iMzIwIiB5PSI5NiI+cGFzczwvdGV4dD48cmVjdCB4PSIyMCIgeT0iMTA4IiB3aWR0aD0iMTYiIGhlaWdodD0iMTYiIHJ4PSIzIiBmaWxsPSIjNGNhZjUwIiAvPjx0ZXh0IHg9IjQ0IiB5PSIxMjAiPnJpc2tfc2V2ZXJpdHk8L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIxMjAiPnBhc3M8L3RleHQ+PHJlY3QgeD0iMjAiIHk9IjEzMiIgd2lkdGg9IjE2IiBoZWlnaHQ9IjE2IiByeD0iMyIgZmlsbD0iIzllOWU5ZSIgLz48dGV4dCB4PSI0NCIgeT0iMTQ0Ij5wYXJzaW1vbnk8L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIxNDQiPm4vYTwvdGV4dD48cmVjdCB4PSIyMCIgeT0iMTU2IiB3aWR0aD0iMTYiIGhlaWdodD0iMTYiIHJ4PSIzIiBmaWxsPSIjNGNhZjUwIiAvPjx0ZXh0IHg9IjQ0IiB5PSIxNjgiPm5vbl9yZWR1bmRhbmN5PC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMTY4Ij5wYXNzPC90ZXh0PjxyZWN0IHg9IjIwIiB5PSIxODAiIHdpZHRoPSIxNiIgaGVpZ2h0PSIxNiIgcng9IjMiIGZpbGw9IiM0Y2FmNTAiIC8+PHRleHQgeD0iNDQiIHk9IjE5MiI+Y29uc3RydWN0X2NsYXJpdHk8L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIxOTIiPnBhc3M8L3RleHQ+PHJlY3QgeD0iMjAiIHk9IjIwNCIgd2lkdGg9IjE2IiBoZWlnaHQ9IjE2IiByeD0iMyIgZmlsbD0iIzRjYWY1MCIgLz48dGV4dCB4PSI0NCIgeT0iMjE2Ij5zY29wZTwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjIxNiI+cGFzczwvdGV4dD48cmVjdCB4PSIyMCIgeT0iMjI4IiB3aWR0aD0iMTYiIGhlaWdodD0iMTYiIHJ4PSIzIiBmaWxsPSIjNGNhZjUwIiAvPjx0ZXh0IHg9IjQ0IiB5PSIyNDAiPmxvZ2ljYWxfd2h5PC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMjQwIj5wYXNzPC90ZXh0PjxyZWN0IHg9IjIwIiB5PSIyNTIiIHdpZHRoPSIxNiIgaGVpZ2h0PSIxNiIgcng9IjMiIGZpbGw9IiM0Y2FmNTAiIC8+PHRleHQgeD0iNDQiIHk9IjI2NCI+Y2F1c2FsX3Rlc3RhYmlsaXR5PC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMjY0Ij5wYXNzPC90ZXh0PjxyZWN0IHg9IjIwIiB5PSIyNzYiIHdpZHRoPSIxNiIgaGVpZ2h0PSIxNiIgcng9IjMiIGZpbGw9IiM0Y2FmNTAiIC8+PHRleHQgeD0iNDQiIHk9IjI4OCI+ZGlhZ25vc3RpY2l0eTwvdGV4dD48dGV4dCB4PSIzMjAiIHk9IjI4OCI+cGFzczwvdGV4dD48cmVjdCB4PSIyMCIgeT0iMzAwIiB3aWR0aD0iMTYiIGhlaWdodD0iMTYiIHJ4PSIzIiBmaWxsPSIjNGNhZjUwIiAvPjx0ZXh0IHg9IjQ0IiB5PSIzMTIiPmZvcm1hbGlzYXRpb248L3RleHQ+PHRleHQgeD0iMzIwIiB5PSIzMTIiPnBhc3M8L3RleHQ+PHJlY3QgeD0iMjAiIHk9IjMyNCIgd2lkdGg9IjE2IiBoZWlnaHQ9IjE2IiByeD0iMyIgZmlsbD0iI2ZmOTgwMCIgLz48dGV4dCB4PSI0NCIgeT0iMzM2Ij5kZXJpdmF0aW9uX2NoYWluPC90ZXh0Pjx0ZXh0IHg9IjMyMCIgeT0iMzM2Ij53YXJuPC90ZXh0Pjwvc3ZnPg==)

The `development_roadmap` view turns the checklist into a worklist. It
keeps the items that fail or warn and orders them as the work should be
done: the items that block the gate first, heaviest first, then the
advisory ones. The weak theory of the Get started vignette gives the
full list, one numbered node for each item.

``` r

weak <- tf_read(tf_example_path("weak-theory.theory.yaml"))
cat(tf_diagram(weak, "development_roadmap"))
```

    digraph development_roadmap {
      graph [rankdir=TB, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      "roadmap" [shape=ellipse, label="An underspecified\nmotivation theory\nchecklist 3.1\nchecklist score 2.2, gate blocked", fillcolor="#12283A", color="#12283A", fontcolor="#FFFFFF"];
      "falsifiability" [label="1. falsifiability\nAt least one\nprediction is typed\npoint, interval or\ndirectional; the label\nis the author's\nblocks the gate", fillcolor="#F9E5E4", color="#B2453C"];
      "derivation_chain" [label="2. derivation_chain\nEvery prediction cites\ndeclared propositions,\nthe causal graph\nentails any claim it\nstates and contradicts\nno phenomenon's claim\n(a claim left unread\nbecause of a feedback\nloop warns)\nblocks the gate", fillcolor="#F9E5E4", color="#B2453C"];
      "precision" [label="3. precision\nShare of predictions\ntyped point or\ninterval with a finite\nlower and upper bound,\nat or above threshold;\nthe width of the\nregion is not read\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "risk_severity" [label="4. risk_severity\nMean prediction\nriskiness (declared\nseverity, else the\nclaim-form rubric) at\nor above threshold\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "non_redundancy" [label="5. non_redundancy\nEvery construct is\ndefined, and no two\nhave near-duplicate or\ncontained definitions\nor one label, and no\nconstruct's measures\nare all listed for\nanother (lexical\nscreen)\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "construct_clarity" [label="6. construct_clarity\nEvery construct has\ndefinition +\nmeasurement + boundary\nconditions\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "logical_why" [label="7. logical_why\nEvery proposition's\nmechanism field is\nfilled in; its text is\nnot judged\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "scope" [label="8. scope\nBoundary conditions\nexplicitly stated\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "causal_testability" [label="9. causal_testability\nAt least one\nproposition states a\ncausal relation\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "diagnosticity" [label="10. diagnosticity\nAt least one\nprediction names a\nregistered alternative\nit discriminates from\n(declared, and not\nshown false where the\nclaim and the rival's\npropositions are\nstated)\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "formalisation" [label="11. formalisation\nA formal model of a\nrecognised type (ode,\nabm, network, sem) is\ndeclared\nadvisory", fillcolor="#FBF1DC", color="#9C6B14"];
      "roadmap" -> "falsifiability";
      "falsifiability" -> "derivation_chain";
      "derivation_chain" -> "precision";
      { rank=same; "precision" -> "risk_severity" -> "non_redundancy" [style=invis]; }
      "precision" -> "construct_clarity" [style=invis];
      { rank=same; "construct_clarity" -> "logical_why" -> "scope" [style=invis]; }
      "construct_clarity" -> "causal_testability" [style=invis];
      { rank=same; "causal_testability" -> "diagnosticity" -> "formalisation" [style=invis]; }
    }

[`?tf_diagram`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
documents each view.

## Simulation

[`tf_simulate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_simulate.md)
treats each construct as a state variable and propagates the signed
network of propositions as a linear dynamical system. `increases`
couples positively and `decreases` negatively. `causes` and `mediates`
state no sign, so they are coupled positively by an assumption the
record lists under `assumed_positive`, and `moderates` and `associates`
are not coupled. A theory states no parameter values, so the trajectory
is that of one linear model consistent with the signs the propositions
state, with one gain `k` for every coupling and a decay at the rate
`damping` for every state. Each row is the solution of the system at its
time, computed with the matrix exponential, whatever the step size.

The example closes a loop in which avoidance lowers arousal. The run
covers 20 time units in steps of 0.5 and prints the state every two time
units.

``` r

regulation <- tf_theory("regulation-demo", "Arousal regulated by avoidance") |>
  tf_add_construct("arousal", "Physiological arousal", "bodily activation") |>
  tf_add_construct("threat", "Perceived threat", "appraised danger") |>
  tf_add_construct("avoidance", "Avoidance behaviour", "protective withdrawal") |>
  tf_add_proposition("p1", "arousal", "threat", "increases") |>
  tf_add_proposition("p2", "threat", "avoidance", "increases") |>
  tf_add_proposition("p3", "avoidance", "arousal", "decreases")

sim <- tf_simulate(regulation, steps = 40, dt = 0.5)
every_two <- seq(1, 41, by = 4)
trajectory <- do.call(rbind, lapply(sim$trajectory[every_two], unlist))
colnames(trajectory) <- unlist(sim$states)
data.frame(time = (every_two - 1) * sim$dt, trajectory)
```

       time   arousal    threat avoidance
    1     0  1.000000  1.000000  1.000000
    2     2 -1.230162 -0.230671  1.049278
    3     4 -0.265490 -1.265417 -0.997448
    4     6  1.332317  0.620111 -0.712082
    5     8 -0.161493  1.065450  1.226949
    6    10 -1.280417 -0.962283  0.318135
    7    12  0.572654 -0.756450 -1.329104
    8    14  1.096531  1.205189  0.108658
    9    16 -0.924764  0.369449  1.294213
    10   18 -0.799577 -1.323824 -0.524246
    11   20  1.181519  0.055648 -1.125870

Arousal falls first, pushed down by avoidance. Threat and avoidance rise
briefly and then follow it down, each later than the one before, and
arousal later climbs back above its starting value. The three constructs
keep cycling, and at the default gain of 1 and damping of 0.5 the swings
neither grow nor fade.

Whether a feedback loop grows or settles is set by the gain against the
damping, neither of which the theory states. The loop of arousal and
perceived threat in the panic-network theory, closed by a `causes`
proposition coupled positively by assumption, grows at the defaults, a
gain of 1 and a damping of 0.5, holds its level at a damping of 1 and
settles above it. Time is in units of `1/k`, and the window that `steps`
and `dt` choose decides what is seen. The last construct of a chain of
five, which decays in the long run, shows only a rise in the default
window of one time unit.

``` r

ends <- lapply(c(0.5, 1, 1.5), function(damping) {
  sim <- tf_simulate(v1, steps = 30, damping = damping)
  stats::setNames(sim$trajectory[[31]], unlist(sim$states))
})
data.frame(damping = c(0.5, 1, 1.5), do.call(rbind, ends))
```

      damping c_arousal c_perceived_threat c_avoidance
    1     0.5  4.481689           4.481689    4.481689
    2     1.0  1.000000           1.000000    1.000000
    3     1.5  0.223130           0.223130    0.223130

``` r

chain <- tf_theory("chain", "A chain of five constructs")
for (i in 0:4) chain <- tf_add_construct(chain, paste0("c", i), paste0("C", i), "A state.")
for (i in 0:3) {
  chain <- tf_add_proposition(chain, paste0("p", i), paste0("c", i), paste0("c", i + 1),
                              "increases")
}
window <- function(steps) {
  last <- vapply(tf_simulate(chain, steps = steps)$trajectory, `[[`, numeric(1), 5L)
  c(time = steps * 0.1, end = last[[length(last)]], peak = max(last))
}
rbind(window(10), window(400))
```

         time      end     peak
    [1,]    1 1.642687 1.642687
    [2,]   40 0.000244 5.768572

A linear system has one equilibrium, or a continuum of them, and never
two separate ones, so it cannot show the alternative stable states that
some theories posit. `method = "euler"` takes fixed explicit steps,
which stay close to the solution only while `dt` is small against the
network’s rates. On the regulation loop above, they inflate the
oscillation, and
[`tf_simulate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_simulate.md)
warns when an Euler trajectory departs from the exact one by more than 5
per cent of the larger of the exact value and the largest absolute
starting value. `init` sets the starting values, one number for every
construct or a named list such as `list(arousal = 1)`, which starts the
constructs it leaves out at 0 and so traces the response to an impulse.
No data enter the trajectory, and it does not show what the propositions
imply beyond the signs it was built from.
