# DOIs not already cited by a theory (deterministic)

Compares each DOI in `candidate_dois` against the theory's
`evidence[].source_doi` and `alternatives[].source_doi` fields, by
normalised form, so a fresh literature search, for example via OpenAlex,
Scopus or any other source, can be checked against what the theory
already engages with. The normalised form is the DOI itself, trimmed,
lower-cased (ASCII letters only) and percent-decoded, wherever it sits
in the text, so `doi: 10...`, `DOI 10...`, `doi.org/10...`,
`https://www.doi.org/10...` and a URL with `%2F` all match the bare DOI,
and trailing full stops, commas and semicolons are dropped. A double
slash after the prefix, as in `10.1037//0033-2909.99.1.20`, is made
single, since doi.org redirects such a DOI to the one with a single
slash. A candidate that is not a string, or holds only whitespace, is
skipped, `NA` included. Returns the qualifying DOIs in their original
form, deduplicated and sorted by normalised form. The function is
deterministic and makes no network call. The search itself is left to
whichever literature tool the caller prefers.

## Usage

``` r
tf_new_evidence_dois(theory, candidate_dois)
```

## Arguments

- theory:

  A theory object (named list), such as one from
  [`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md).

- candidate_dois:

  Character vector of DOIs to check. A list of strings and a factor are
  read too.

## Value

A character vector of the candidate DOIs not already cited, deduplicated
and sorted.

## Examples

``` r
# The bundled panic theory cites one DOI as evidence and one for each of its
# two registered alternatives. All three count as already cited.
theory <- tf_read(tf_example_path("panic-network.theory.yaml"))
tf_new_evidence_dois(theory, c(
  "10.1176/ajp.155.5.610",                        # cited as evidence
  "https://doi.org/10.1016/0005-7967(86)90011-2", # an alternative, in URL form
  "https://doi.org/10.1037/0033-2909.99.1.20"     # not yet cited
))
#> [1] "https://doi.org/10.1037/0033-2909.99.1.20"
```
