# Package index

## Core IO

Read, validate and write theory objects, give the content hash that
identifies a version, and read a causal diagram written for DAGitty.

- [`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md)
  : Read a theory object from a YAML or JSON file
- [`tf_validate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_validate.md)
  : Validate a theory object
- [`tf_write()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_write.md)
  : Write a theory object to YAML or JSON
- [`tf_content_hash()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_content_hash.md)
  : Compute the content hash of a theory
- [`tf_read_dagitty()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_dagitty.md)
  : Read a causal diagram written for DAGitty

## Packaged examples

Example theories and literature corpora included in the package, so that
nothing has to be downloaded to follow the documentation. The Python
twin provides the same files through example_names() and example_path().

- [`tf_example_names()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_names.md)
  : Names of the packaged example files
- [`tf_example_path()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_example_path.md)
  : Path to a packaged example file

## Building

Build a theory step by step, each step recorded in its provenance.

- [`tf_theory()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_theory.md)
  : Start a new, empty theory object
- [`tf_add_construct()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_construct.md)
  : Add a construct to a theory
- [`tf_add_proposition()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_proposition.md)
  : Add a proposition to a theory
- [`tf_add_prediction()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_prediction.md)
  : Add a prediction to a theory
- [`tf_add_phenomenon()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_phenomenon.md)
  : Add a phenomenon the theory sets out to explain
- [`tf_add_alternative()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_alternative.md)
  : Add an alternative theory
- [`tf_add_assumption()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_assumption.md)
  : Add an auxiliary assumption
- [`tf_add_evidence()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_evidence.md)
  : Record published evidence on a prediction
- [`tf_add_test_outcome()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_add_test_outcome.md)
  : Record the outcome of a test of a prediction
- [`tf_set_formal_model()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_set_formal_model.md)
  : Set the formal model

## Checklist and severity

Run the versioned checklist on a theory file. Grade the form of each
prediction’s claim before any data, and report how severely each bounded
prediction passed its test.

- [`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
  : Check a theory file against the checklist
- [`tf_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_report.md)
  : Render the checklist report as a string
- [`tf_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_severity.md)
  : Per-prediction claim-form riskiness
- [`tf_post_data_severity()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_post_data_severity.md)
  : Post-data severity of each bounded prediction

## Redundancy

The deterministic lexical redundancy screen and an opt-in embedding
screen.

- [`tf_tokens()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_tokens.md)
  : Tokenise a string into a set of content tokens
- [`tf_jaccard()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_jaccard.md)
  : Jaccard similarity of two token sets
- [`tf_redundancy_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_redundancy_check.md)
  : Pairwise lexical similarity of construct definitions
- [`tf_embedding_redundancy()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_embedding_redundancy.md)
  : Embedding-based pairwise construct-redundancy screen

## Diagram

Byte-identical diagram intermediate representations, and native
rendering.

- [`tf_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_diagram.md)
  : Render a diagram intermediate representation
- [`tf_lit_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_lit_diagram.md)
  : Render a literature-layer diagram intermediate representation
- [`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
  : Render a diagram in the viewer or as SVG

## Developing

Appraise an amendment against the version it replaces.

- [`tf_appraise_amendment()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_appraise_amendment.md)
  : Appraise an amendment as progressive, degenerating or neutral

## The causal reading

What the causal graph a theory states implies and entails, the
directions no test of conditional independence can settle, and what
would tell the theory from a rival.

- [`tf_implications()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_implications.md)
  : Derive a theory's implied conditional independencies
- [`tf_entailments()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_entailments.md)
  : Read each claim of a theory against its causal graph
- [`tf_equivalent_models()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_equivalent_models.md)
  : Report which causal directions no test of conditional independence
  can settle
- [`tf_discriminate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_discriminate.md)
  : Compare a theory with a rival account of the same constructs

## Testing and review

Preregistration, SEM compilation and the dossier.

- [`tf_preregister()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_preregister.md)
  : Render the theory and hypotheses sections of a preregistration
- [`tf_compile_sem()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_compile_sem.md)
  : Compile a theory to lavaan model syntax
- [`tf_dossier()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_dossier.md)
  : Render the dossier of a theory file (Markdown)

## Simulation

Integrate the construct network as a dynamical system.

- [`tf_simulate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_simulate.md)
  : Simulate a theory's construct network as a linear dynamical system

## Reporting and deposit

Render a report and deposit it.

- [`tf_render_report()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_report.md)
  : Write a Quarto report for a theory
- [`tf_osf_push()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_osf_push.md)
  : Deposit a theory's dossier to OSF storage

## Literature layer

Bibliometric mapping of a literature corpus.

- [`tf_read_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_corpus.md)
  : Read a literature corpus from a YAML or JSON file
- [`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
  : Bibliometric map of a literature corpus (deterministic)
- [`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
  : Match a theory and its alternatives against a literature's themes
  (deterministic)
- [`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
  : Build a corpus from the OpenAlex API (network call)
- [`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
  : DOIs not already cited by a theory (deterministic)
