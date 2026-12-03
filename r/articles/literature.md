# Mapping the literature

A theory is rarely built in isolation. It sits within a field whose
publications share keywords and cite the same works. The literature
layer of `theoryforge` summarises a corpus of records by the keywords
that occur together, the themes those keywords form and the works cited
together, and lists the themes whose keywords share a word with a
theory’s constructs or with the alternatives it registers. This article
reads a small corpus, computes a bibliometric map, matches a theory
against the map and emits a diagram. The analysis functions are
deterministic and require no optional dependency.

``` r

library(theoryforge)
```

## Reading a corpus

A corpus is an object of the form `{schema_version, id, records}`, where
each record carries an `id` and may carry `title`, `year`, `keywords`
and `references`. The package includes a small fixture corpus around
panic and anxiety research.
[`tf_read_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_corpus.md)
handles YAML and JSON and chooses the format by file extension.

``` r

corpus <- tf_read_corpus(tf_example_path("panic-corpus.yaml"))

corpus$id
```

    [1] "panic-corpus-demo"

``` r

length(corpus$records)   # number of works in the corpus
```

    [1] 8

``` r

corpus$records[[1]]       # first record
```

    $id
    [1] "r1"

    $title
    [1] "Interoceptive accuracy and panic"

    $year
    [1] 2018

    $keywords
    $keywords[[1]]
    [1] "arousal"

    $keywords[[2]]
    [1] "interoception"


    $references
    $references[[1]]
    [1] "clark1986"

    $references[[2]]
    [1] "barlow2002"

Keywords and references are strings. An unquoted integer, such as a
PubMed or Scopus id, is read as its decimal string, so `12345678` and
`"12345678"` name the same work in R and in Python.
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
and
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
check the corpus before counting anything, and a message names the
record at fault. They stop on a missing or misspelt `records` key, a
record that is not a mapping and a fraction or nested list among the
values. They also stop on an integer of 2^53 or more in absolute value,
since R cannot hold every such integer exactly. YAML reads an unquoted
`NO` (nitric oxide), `yes`, `on` or `off` as a logical, so quote such a
keyword.

A reference that holds a DOI is keyed by the DOI, with its ASCII letters
lower-cased and its resolver prefix removed, because the DOI system does
not distinguish the case of a DOI name, and doi.org resolves an
upper-case and a lower-case form of one DOI to the same work.
`10.1016/J.BRAT.2015.10.002` in one record and
`https://doi.org/10.1016/j.brat.2015.10.002` in another therefore cite
one work, which the co-citation map labels `10.1016/j.brat.2015.10.002`.
Other references, such as Scopus or OpenAlex identifiers, are compared
exactly as written, and so are keywords. The package provides the corpus
format as a JSON Schema, `corpus.schema.json`, at
`system.file("schema", "corpus.schema.json", package = "theoryforge")`.

## Building a literature map

[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
computes three things from the records. It counts keyword co-occurrence
within records, groups co-occurring keywords into thematic components
and counts reference co-citation. An edge is kept only when its
co-occurrence count reaches `min_link` (default `2`), which suppresses
incidental pairings. Records are read in file order and every result is
sorted, so the map is deterministic.

``` r

lm <- tf_litmap(corpus, min_link = 2)

lm$n_records
```

    [1] 8

``` r

unlist(lm$keywords)                 # the vocabulary of the corpus
```

    [1] "appraisal"                      "arousal"                       
    [3] "avoidance"                      "catastrophic misinterpretation"
    [5] "exposure"                       "genetics"                      
    [7] "heritability"                   "interoception"                 

``` r

lm$keyword_cooccurrence[[1]]        # first kept co-occurrence edge
```

    $a
    [1] "appraisal"

    $b
    [1] "catastrophic misinterpretation"

    $count
    [1] 2

The thematic components are the connected groups of co-occurring
keywords. The fixture is constructed so that the threshold-two graph
breaks into four separate themes.

``` r

for (theme in lm$themes) {
  cat(sprintf("%s: %s\n", theme$id,
              paste(unlist(theme$keywords), collapse = ", ")))
}
```

    theme_1: appraisal, catastrophic misinterpretation
    theme_2: arousal, interoception
    theme_3: avoidance, exposure
    theme_4: genetics, heritability

Connected components suit a fixture built this way. On a real corpus,
one or a few keywords that most records carry, such as the name of the
field, link nearly every keyword to every other, so a single component
holds the map, as the OpenAlex corpus in the next section shows. When
the map links ten or more keywords and one theme holds more than half of
them,
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
warns that the themes, and any landscape built on them, are not
informative. A smaller map, such as a single pair, can be one theme
legitimately and gives no warning. The map itself is returned unchanged.
Below, one keyword that every record carries joins nine others into one
theme.

``` r

others <- c("arousal", "avoidance", "catastrophising", "exposure", "heart rate",
            "interoception", "safety behaviour", "sleep", "worry")
keywords <- rep(others, 2)
hub <- list(schema_version = "1.0", id = "hub", records = lapply(
  seq_along(keywords), function(i) {
    list(id = paste0("w", i), keywords = list("anxiety", keywords[[i]]))
  }
))
hub_map <- tf_litmap(hub)
```

    Warning: litmap: one theme holds 100.0 per cent of the 10 linked keywords;
    connected components cannot separate themes in a corpus this connected, so the
    themes and any landscape built on them are not informative (method
    'simple_centres' gives bounded themes)

``` r

vapply(hub_map$themes, function(theme) theme$size, integer(1))
```

    [1] 10

Co-citation is computed the same way over the `references` field. By
default, two cited sources are linked when at least `min_link` records
in the corpus cite them together.

``` r

lm$co_citation
```

    [[1]]
    [[1]]$a
    [1] "barlow2002"

    [[1]]$b
    [1] "clark1986"

    [[1]]$count
    [1] 3


    [[2]]
    [[2]]$a
    [1] "bouton2001"

    [[2]]$b
    [1] "craske2008"

    [[2]]$count
    [1] 2

Each record counts every pair of the works it cites, so a record that
cites 40 works adds 780 co-citation pairs, where one with five keywords
adds ten keyword pairs. A threshold that suits the keywords can
therefore leave many more co-citation edges than keyword edges.
`min_cocitation` sets the co-citation threshold on its own, leaving
`min_link` to the keywords. It defaults to `min_link`.

``` r

tf_litmap(corpus, min_link = 2, min_cocitation = 3)$co_citation
```

    [[1]]
    [[1]]$a
    [1] "barlow2002"

    [[1]]$b
    [1] "clark1986"

    [[1]]$count
    [1] 3

## Themes by simple centres

`method = "simple_centres"` groups keywords as co-word analysis does, by
the simple-centres algorithm of Coulter et al. (1998) as Cobo et
al. (2011) describe it. Both are listed in full among the [references of
the methodology
page](https://pablobernabeu.github.io/theoryforge/r/articles/methodology.html#references).
Each pair of linked keywords is weighted by its equivalence index: the
square of the number of records holding both, divided by the product of
the numbers holding each. Two keywords that always occur together
score 1. A keyword that most records carry scores little with the rarer
keywords it meets, because the index cannot exceed the ratio of the
smaller record count to the larger. With the cap on a theme’s size, this
keeps a few such keywords from merging the map into one theme.

The strongest link between two keywords not yet in a theme starts one.
The theme then takes the free keyword most strongly linked to any of its
members, one at a time, until it holds `max_theme_size` keywords, ten by
default, or has no free neighbour. A keyword whose links all reach
keywords already in themes joins none, and on the real corpus below many
linked keywords end up in no theme. Themes smaller than
`min_theme_size`, two by default, are dropped. `max_df` leaves out the
keywords held by more than that share of the records and lists them as
`field_terms`. At its default of 1, it leaves out none. `min_df` leaves
out the keywords held by fewer than that many records, without listing
them. Two keywords that occur once, in the same record, have the highest
index there is, so at `min_link = 1` they start a theme before any other
link. `min_df = 2` leaves such keywords out, and the default of 1 leaves
out none.

On the designed fixture, simple centres find the same four themes as
components. The package also includes a real corpus, frozen so that its
results stay fixed. It holds the 150 works that OpenAlex ranked first
for the search ‘panic disorder’ on 1 October 2026, with OpenAlex’s
keywords of that date and without their references. Components put every
linked keyword of it in one theme, while simple centres give bounded
ones.

``` r

openalex <- tf_read_corpus(tf_example_path("openalex-panic-2026.corpus.yaml"))
sizes <- function(lm) vapply(lm$themes, function(th) th$size, integer(1))
components <- suppressWarnings(tf_litmap(openalex))
edges <- components$keyword_cooccurrence
linked <- unique(unlist(lapply(edges, function(e) c(e$a, e$b))))
c(keyword_edges = length(edges), linked_keywords = length(linked))
```

      keyword_edges linked_keywords 
                425             171 

``` r

sizes(components)
```

    [1] 171

``` r

sc <- tf_litmap(openalex, method = "simple_centres")
sizes(sc)
```

     [1]  5 10 10 10 10  9 10 10  3 10  2  2  2  2  2  2  2

``` r

c(linked_keywords_in_no_theme = length(linked) - sum(sizes(sc)))
```

    linked_keywords_in_no_theme 
                             70 

``` r

for (theme in sc$themes[1:6]) {
  cat(sprintf("%s %s %s %s | %s\n", theme$id, theme$quadrant, theme$centrality,
              theme$density, paste(unlist(theme$keywords)[1:4], collapse = ", ")))
}
```

    theme_1 emerging_or_declining 2.672471 16.527778 | Anxiety Sensitivity Index, anxiety sensitivity, bodily sensations, body vigilance
    theme_2 basic 21.568953 25.107143 | Epidemiologic Catchment Area study, age of onset, alcohol abuse, disability
    theme_3 basic 22.628193 20.960784 | Panic Disorder Severity Scale, cognitive behavioral therapy, cognitive restructuring, imipramine
    theme_4 basic 8.99724 32.592593 | adverse events, antidepressant efficacy, dose-response relationship, drug safety
    theme_5 motor 62.11641 45.993651 | agoraphobia, anxiety disorders, autonomic dysfunction, comorbidities
    theme_6 basic 11.797484 10.37037 | alcoholism, behavior therapy, clinical course, depression

Each simple-centres theme also carries the two measures of [Callon et
al. (1991)](https://doi.org/10.1007/BF02019280), scaled as [Cobo et
al. (2011)](https://doi.org/10.1016/j.joi.2010.10.002) scale them.
Centrality is ten times the summed index of the theme’s links to the
keywords of other themes, and says how strongly the theme is tied to the
rest of the field. Density is 100 times the summed index of its internal
links, divided by its size, and says how strongly the theme holds
together. Splitting each measure at its median places the theme in one
quadrant of the strategic diagram. A theme counts as high on a measure
when its value lies above the median, or at it when the median is the
highest value, and a theme with centrality 0 is never central. Motor
themes are both central and dense, basic themes central but not dense,
niche themes dense but peripheral, and the rest
`"emerging_or_declining"`. When every theme has the same centrality, or
the same density, the median cannot split them, and the quadrant is
`NA`. The four themes of the designed fixture, none linked to another,
are such a case. Telling an emerging theme from a declining one needs
corpora from more than one period. The result also gains `method`, the
six `parameters` used and `field_terms`.

Components are the default.

## Positioning a theory against the field

[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
matches a theory’s focal constructs and its registered alternatives
against the themes from
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
word by word, and skips the co-citation count. A theme is matched by the
words its keywords share with the focal theory’s construct labels, or
with the label and key constructs of a registered alternative, and the
result names those words. Three kinds of word never match. Field tokens,
the words most of the corpus shares, are those in the keywords of more
than `max_token_share` of the records, half by default. Phenomenon
tokens are the words of the theory’s title, which names the phenomenon
that the focal theory and its rivals all explain. A construct word that
also appears in the title is a phenomenon token too. The third kind is a
fixed list of words that name a kind of account: theory, model, account,
hypothesis, framework and approach, with their plurals. One shared word
is enough for a match. A theme is tagged `"under_theorised"` when
neither the focal theory nor any alternative matches it, `"covered"`
when exactly one does and `"crowded"` when two or more do. An
alternative id that the theory repeats counts as one account.

We build a small theory of panic attacks whose constructs concern
arousal and appraisal, and register one alternative that also concerns
appraisal. The title names the phenomenon, so its words are set aside
and the construct labels decide the matches. This leaves the arousal
theme covered, the appraisal theme crowded and the remaining themes
under-theorised.

``` r

theory <- tf_theory("panic-appraisal", "A theory of panic attacks") |>
  tf_add_construct("c_arousal", "Physiological arousal",
                   "Bodily activation in response to a stressor.") |>
  tf_add_construct("c_appraisal", "Threat appraisal",
                   "Catastrophic appraisal of bodily sensations.") |>
  tf_add_alternative("alt_cog", "Cognitive appraisal account",
                     key_constructs = c("appraisal"))

landscape <- tf_landscape(theory, corpus, min_link = 2)
landscape$theory_id
```

    [1] "panic-appraisal"

``` r

unlist(landscape$phenomenon_tokens)
```

    [1] "attacks" "panic"   "theory" 

Each theme in the result records which alternatives match it, whether
the focal theory matches it, the resulting status and the words behind
each match, in `focal_terms` and in `alternative_terms`.

``` r

words <- function(x) if (length(x) > 0L) paste(unlist(x), collapse = ", ") else "none"
for (theme in landscape$themes) {
  alts <- vapply(theme$alternative_terms,
                 function(a) sprintf("%s (%s)", a$id, words(a$terms)), character(1))
  cat(sprintf("%s | status: %s | focal: %s | alternatives: %s\n",
              theme$id, theme$status, words(theme$focal_terms), words(alts)))
}
```

    theme_1 | status: crowded | focal: appraisal | alternatives: alt_cog (appraisal)
    theme_2 | status: covered | focal: arousal | alternatives: none
    theme_3 | status: under_theorised | focal: none | alternatives: none
    theme_4 | status: under_theorised | focal: none | alternatives: none

The match is lexical. It shows that an account and a theme have a word
in common, and does not show that the account explains what the theme’s
records report. The statuses count the matching accounts only, so an
account the theory does not register, or one that names the same idea in
other words, may still address an under-theorised theme. A crowded theme
may call for predictions that discriminate between its accounts, and
does not show that they compete or that any of them is redundant.
`under_theorised_fronts` lists the ids of the under-theorised themes,
and `redundancy_risk`, despite its name, the ids of the crowded ones.

``` r

unlist(landscape$under_theorised_fronts)
```

    [1] "theme_3" "theme_4"

``` r

unlist(landscape$redundancy_risk)
```

    [1] "theme_1"

The `method` argument of
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
chooses how
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
builds the themes. With `"simple_centres"`, the result gains `method`
after `theory_id`, and each theme keeps its `centrality`, `density` and
`quadrant`. A theme that no account matches can then be read with its
place in the strategic diagram.

``` r

real <- tf_landscape(theory, openalex, method = "simple_centres")
for (theme in real$themes[1:6]) {
  cat(sprintf("%s %s %s | %s\n", theme$id, theme$status, theme$quadrant,
              paste(unlist(theme$keywords)[1:3], collapse = ", ")))
}
```

    theme_1 under_theorised emerging_or_declining | Anxiety Sensitivity Index, anxiety sensitivity, bodily sensations
    theme_2 under_theorised basic | Epidemiologic Catchment Area study, age of onset, alcohol abuse
    theme_3 covered basic | Panic Disorder Severity Scale, cognitive behavioral therapy, cognitive restructuring
    theme_4 under_theorised basic | adverse events, antidepressant efficacy, dose-response relationship
    theme_5 under_theorised motor | agoraphobia, anxiety disorders, autonomic dysfunction
    theme_6 under_theorised basic | alcoholism, behavior therapy, clinical course

## Emitting a literature diagram

[`tf_lit_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_lit_diagram.md)
renders a deterministic Graphviz DOT string for the literature layer.
The keyword co-occurrence and co-citation maps render as undirected
graphs, and a landscape result renders as a directed theme map. The
output is a plain string, so it can be written to a `.dot` file or
passed to a Graphviz renderer.

``` r

cat(tf_lit_diagram(lm, type = "keyword_cooccurrence"))
```

    graph keyword_cooccurrence {
      graph [rankdir=LR, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      node [shape=ellipse, style="filled", fillcolor="#E4F1F1", color="#1E7B7B"];
      "appraisal";
      "arousal";
      "avoidance";
      "catastrophic misinterpretation";
      "exposure";
      "genetics";
      "heritability";
      "interoception";
      "appraisal" -- "catastrophic misinterpretation" [label="2"];
      "arousal" -- "interoception" [label="2"];
      "avoidance" -- "exposure" [label="2"];
      "genetics" -- "heritability" [label="2"];
    }

[`tf_render_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_render_diagram.md)
accepts a DOT string as well as a theory, so the literature diagrams
render the same way as the theory views.

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(
      tf_lit_diagram(lm, type = "keyword_cooccurrence"),
      as = "svg"
    ),
    '</div>',
    sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iNDA4cHQiIGhlaWdodD0iMjQ3cHQiIHZpZXdib3g9IjAuMDAgMC4wMCA0MDguMjYgMjQ3LjI3IiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMjMyLjg2NjYpIj48dGl0bGU+CmtleXdvcmRfY29vY2N1cnJlbmNlCjwvdGl0bGU+CjwhLS0gYXBwcmFpc2FsIC0tPjxnIGlkPSJub2RlMSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KYXBwcmFpc2FsCjwvdGl0bGU+CjxlbGxpcHNlIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGN4PSI1Mi40MTgiIGN5PSItMTkuMjMzMyIgcng9IjQ4LjU0MDgiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTIuNDE4IiB5PSItMTUuOTMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hcHByYWlzYWw8L3RleHQ+PC9nPjwhLS0gY2F0YXN0cm9waGljIG1pc2ludGVycHJldGF0aW9uIC0tPjxnIGlkPSJub2RlNCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY2F0YXN0cm9waGljIG1pc2ludGVycHJldGF0aW9uCjwvdGl0bGU+CjxlbGxpcHNlIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGN4PSIyNjAuOTI4NCIgY3k9Ii0xOS4yMzMzIiByeD0iMTE4LjU2NjYiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMjYwLjkyODQiIHk9Ii0xNS45MzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmNhdGFzdHJvcGhpYwptaXNpbnRlcnByZXRhdGlvbjwvdGV4dD48L2c+PCEtLSBhcHByYWlzYWwmIzQ1OyYjNDU7Y2F0YXN0cm9waGljIG1pc2ludGVycHJldGF0aW9uIC0tPjxnIGlkPSJlZGdlMSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KYXBwcmFpc2FsLS1jYXRhc3Ryb3BoaWMgbWlzaW50ZXJwcmV0YXRpb24KPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMTAxLjA0MTMsLTE5LjIzMzNDMTEzLjU1NjUsLTE5LjIzMzMgMTI3LjU4NDMsLTE5LjIzMzMgMTQxLjk5MzgsLTE5LjIzMzMiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTIzLjYxNTYiIHk9Ii0yMi4yMzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPjI8L3RleHQ+PC9nPjwhLS0gYXJvdXNhbCAtLT48ZyBpZD0ibm9kZTIiIGNsYXNzPSJub2RlIj48dGl0bGU+CmFyb3VzYWwKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjUyLjQxOCIgY3k9Ii03OS4yMzMzIiByeD0iNDIuNDQxMSIgcnk9IjE5LjQ2OTUiPjwvZWxsaXBzZT48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1Mi40MTgiIHk9Ii03NS45MzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmFyb3VzYWw8L3RleHQ+PC9nPjwhLS0gaW50ZXJvY2VwdGlvbiAtLT48ZyBpZD0ibm9kZTgiIGNsYXNzPSJub2RlIj48dGl0bGU+CmludGVyb2NlcHRpb24KPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2U0ZjFmMSIgc3Ryb2tlPSIjMWU3YjdiIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjI2MC45Mjg0IiBjeT0iLTc5LjIzMzMiIHJ4PSI2MS40ODI2IiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI2MC45Mjg0IiB5PSItNzUuOTMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5pbnRlcm9jZXB0aW9uPC90ZXh0PjwvZz48IS0tIGFyb3VzYWwmIzQ1OyYjNDU7aW50ZXJvY2VwdGlvbiAtLT48ZyBpZD0iZWRnZTIiIGNsYXNzPSJlZGdlIj48dGl0bGU+CmFyb3VzYWwtLWludGVyb2NlcHRpb24KPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNOTUuMTE2NCwtNzkuMjMzM0MxMjUuMTQxLC03OS4yMzMzIDE2NS43Nzc5LC03OS4yMzMzIDE5OS4zMDcxLC03OS4yMzMzIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjEyMy42MTU2IiB5PSItODIuMjMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjEwLjAwIiBmaWxsPSIjMGY2ZTZlIj4yPC90ZXh0PjwvZz48IS0tIGF2b2lkYW5jZSAtLT48ZyBpZD0ibm9kZTMiIGNsYXNzPSJub2RlIj48dGl0bGU+CmF2b2lkYW5jZQo8L3RpdGxlPgo8ZWxsaXBzZSBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBjeD0iNTIuNDE4IiBjeT0iLTEzOS4yMzMzIiByeD0iNTIuMzM2MiIgcnk9IjE5LjQ2OTUiPjwvZWxsaXBzZT48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI1Mi40MTgiIHk9Ii0xMzUuOTMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hdm9pZGFuY2U8L3RleHQ+PC9nPjwhLS0gZXhwb3N1cmUgLS0+PGcgaWQ9Im5vZGU1IiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpleHBvc3VyZQo8L3RpdGxlPgo8ZWxsaXBzZSBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBjeD0iMjYwLjkyODQiIGN5PSItMTM5LjIzMzMiIHJ4PSI0OC45MTUxIiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI2MC45Mjg0IiB5PSItMTM1LjkzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+ZXhwb3N1cmU8L3RleHQ+PC9nPjwhLS0gYXZvaWRhbmNlJiM0NTsmIzQ1O2V4cG9zdXJlIC0tPjxnIGlkPSJlZGdlMyIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KYXZvaWRhbmNlLS1leHBvc3VyZQo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0xMDUuMDM0LC0xMzkuMjMzM0MxMzcuODQ5LC0xMzkuMjMzMyAxNzkuNzk1NiwtMTM5LjIzMzMgMjExLjkxMDIsLTEzOS4yMzMzIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjEyMy42MTU2IiB5PSItMTQyLjIzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+MjwvdGV4dD48L2c+PCEtLSBnZW5ldGljcyAtLT48ZyBpZD0ibm9kZTYiIGNsYXNzPSJub2RlIj48dGl0bGU+CmdlbmV0aWNzCjwvdGl0bGU+CjxlbGxpcHNlIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGN4PSI1Mi40MTgiIGN5PSItMTk5LjIzMzMiIHJ4PSI0NS44NjM3IiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjUyLjQxOCIgeT0iLTE5NS45MzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmdlbmV0aWNzPC90ZXh0PjwvZz48IS0tIGhlcml0YWJpbGl0eSAtLT48ZyBpZD0ibm9kZTciIGNsYXNzPSJub2RlIj48dGl0bGU+Cmhlcml0YWJpbGl0eQo8L3RpdGxlPgo8ZWxsaXBzZSBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBjeD0iMjYwLjkyODQiIGN5PSItMTk5LjIzMzMiIHJ4PSI1MS45NDMyIiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjI2MC45Mjg0IiB5PSItMTk1LjkzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+aGVyaXRhYmlsaXR5PC90ZXh0PjwvZz48IS0tIGdlbmV0aWNzJiM0NTsmIzQ1O2hlcml0YWJpbGl0eSAtLT48ZyBpZD0iZWRnZTQiIGNsYXNzPSJlZGdlIj48dGl0bGU+CmdlbmV0aWNzLS1oZXJpdGFiaWxpdHkKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNOTguNDM0NiwtMTk5LjIzMzNDMTMxLjA1NTYsLTE5OS4yMzMzIDE3NC44NzY4LC0xOTkuMjMzMyAyMDguNzkxNSwtMTk5LjIzMzMiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTIzLjYxNTYiIHk9Ii0yMDIuMjMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjEwLjAwIiBmaWxsPSIjMGY2ZTZlIj4yPC90ZXh0PjwvZz48L2c+PC9zdmc+)

The co-citation map links the references that the corpus cites together.
Tightly co-cited work appears in it as the intellectual base the field
shares.

``` r

cat(tf_lit_diagram(lm, type = "co_citation"))
```

    graph co_citation {
      graph [rankdir=LR, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      node [shape=ellipse, style="filled", fillcolor="#E7EDF5", color="#33567A"];
      "barlow2002";
      "bouton2001";
      "clark1986";
      "craske2008";
      "barlow2002" -- "clark1986" [label="3"];
      "bouton2001" -- "craske2008" [label="2"];
    }

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(
      tf_lit_diagram(lm, type = "co_citation"),
      as = "svg"
    ),
    '</div>',
    sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMjk3cHQiIGhlaWdodD0iMTI3cHQiIHZpZXdib3g9IjAuMDAgMC4wMCAyOTYuNzkgMTI3LjI3IiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMTEyLjg2NjYpIj48dGl0bGU+CmNvX2NpdGF0aW9uCjwvdGl0bGU+CjwhLS0gYmFybG93MjAwMiAtLT48ZyBpZD0ibm9kZTEiIGNsYXNzPSJub2RlIj48dGl0bGU+CmJhcmxvdzIwMDIKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2U3ZWRmNSIgc3Ryb2tlPSIjMzM1NjdhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjU4LjA0NzEiIGN5PSItMTkuMjMzMyIgcng9IjU3LjMzNjgiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTguMDQ3MSIgeT0iLTE1LjkzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+YmFybG93MjAwMjwvdGV4dD48L2c+PCEtLSBjbGFyazE5ODYgLS0+PGcgaWQ9Im5vZGUzIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgpjbGFyazE5ODYKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2U3ZWRmNSIgc3Ryb2tlPSIjMzM1NjdhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjIxMC44MjM3IiBjeT0iLTE5LjIzMzMiIHJ4PSI1MC44Njc3IiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjIxMC44MjM3IiB5PSItMTUuOTMzMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5jbGFyazE5ODY8L3RleHQ+PC9nPjwhLS0gYmFybG93MjAwMiYjNDU7JiM0NTtjbGFyazE5ODYgLS0+PGcgaWQ9ImVkZ2UxIiBjbGFzcz0iZWRnZSI+PHRpdGxlPgpiYXJsb3cyMDAyLS1jbGFyazE5ODYKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNMTE1LjM3MDEsLTE5LjIzMzNDMTI5LjkzMzQsLTE5LjIzMzMgMTQ1LjQ4NDIsLTE5LjIzMzMgMTU5LjcxNTcsLTE5LjIzMzMiIC8+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMTM0Ljg3MzciIHk9Ii0yMi4yMzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTAuMDAiIGZpbGw9IiMwZjZlNmUiPjM8L3RleHQ+PC9nPjwhLS0gYm91dG9uMjAwMSAtLT48ZyBpZD0ibm9kZTIiIGNsYXNzPSJub2RlIj48dGl0bGU+CmJvdXRvbjIwMDEKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2U3ZWRmNSIgc3Ryb2tlPSIjMzM1NjdhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjU4LjA0NzEiIGN5PSItNzkuMjMzMyIgcng9IjU4LjA5NDIiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNTguMDQ3MSIgeT0iLTc1LjkzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+Ym91dG9uMjAwMTwvdGV4dD48L2c+PCEtLSBjcmFza2UyMDA4IC0tPjxnIGlkPSJub2RlNCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KY3Jhc2tlMjAwOAo8L3RpdGxlPgo8ZWxsaXBzZSBmaWxsPSIjZTdlZGY1IiBzdHJva2U9IiMzMzU2N2EiIHN0cm9rZS13aWR0aD0iMS4xIiBjeD0iMjEwLjgyMzciIGN5PSItNzkuMjMzMyIgcng9IjU3LjM0MTUiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMjEwLjgyMzciIHk9Ii03NS45MzMzIiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmNyYXNrZTIwMDg8L3RleHQ+PC9nPjwhLS0gYm91dG9uMjAwMSYjNDU7JiM0NTtjcmFza2UyMDA4IC0tPjxnIGlkPSJlZGdlMiIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KYm91dG9uMjAwMS0tY3Jhc2tlMjAwOAo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0xMTYuMjQxMiwtNzkuMjMzM0MxMjguNDY4NCwtNzkuMjMzMyAxNDEuMzU1OSwtNzkuMjMzMyAxNTMuNTQ5MSwtNzkuMjMzMyIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIxMzQuODczNyIgeT0iLTgyLjIzMzMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMC4wMCIgZmlsbD0iIzBmNmU2ZSI+MjwvdGV4dD48L2c+PC9nPjwvc3ZnPg==)

A co-citation map of a real corpus can hold more edges than Graphviz can
lay out legibly. `max_edges` keeps the strongest edges, the highest
counts first with ties going to the pair that sorts first, and draws
only their endpoints. It applies to both network views.

``` r

cat(tf_lit_diagram(lm, type = "co_citation", max_edges = 1))
```

    graph co_citation {
      graph [rankdir=LR, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      node [shape=ellipse, style="filled", fillcolor="#E7EDF5", color="#33567A"];
      "barlow2002";
      "clark1986";
      "barlow2002" -- "clark1986" [label="3"];
    }

The theme landscape diagram is produced from the
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
result rather than from the map, since that result carries the focal
theory and the alternatives.

``` r

cat(tf_lit_diagram(landscape, type = "theme_landscape"))
```

    digraph theme_landscape {
      graph [rankdir=LR, bgcolor="transparent", fontname="Helvetica", fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];
      node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", color="#33567A", fillcolor="#F2F6F9", fontcolor="#12283A", penwidth=1.1, margin="0.16,0.1"];
      edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];
      "theme_1" [label="theme_1\nappraisal, catastrophic\nmisinterpretation\n(crowded)", fillcolor="#FBF1DC", color="#9C6B14"];
      "theme_2" [label="theme_2\narousal, interoception\n(covered)", fillcolor="#F1F1F1", color="#8A8A8A"];
      "theme_3" [label="theme_3\navoidance, exposure\n(under_theorised)", fillcolor="#E4F1F1", color="#1E7B7B"];
      "theme_4" [label="theme_4\ngenetics, heritability\n(under_theorised)", fillcolor="#E4F1F1", color="#1E7B7B"];
      "alt_cog" [label="alt_cog", shape=ellipse, fillcolor="#F1F1F1", color="#8A8A8A"];
      "focal" [label="focal", shape=ellipse, fillcolor="#12283A", color="#12283A", fontcolor="#FFFFFF"];
      "alt_cog" -> "theme_1";
      "focal" -> "theme_1";
      "focal" -> "theme_2";
    }

``` r

cat('<div class="tf-figure tf-diagram">',
    tf_render_diagram(
      tf_lit_diagram(landscape, type = "theme_landscape"),
      as = "svg"
    ),
    '</div>',
    sep = "")
```

![](data:image/svg+xml;base64,PHN2ZyB3aWR0aD0iMzIwcHQiIGhlaWdodD0iMzA4cHQiIHZpZXdib3g9IjAuMDAgMC4wMCAzMjAuMzAgMzA4LjQwIiB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHhtbG5zOnhsaW5rPSJodHRwOi8vd3d3LnczLm9yZy8xOTk5L3hsaW5rIj48ZyBpZD0iZ3JhcGgwIiBjbGFzcz0iZ3JhcGgiIHRyYW5zZm9ybT0ic2NhbGUoMSAxKSByb3RhdGUoMCkgdHJhbnNsYXRlKDE0LjQgMjk0KSI+PHRpdGxlPgp0aGVtZV9sYW5kc2NhcGUKPC90aXRsZT4KPCEtLSB0aGVtZV8xIC0tPjxnIGlkPSJub2RlMSIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KdGhlbWVfMQo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZmJmMWRjIiBzdHJva2U9IiM5YzZiMTQiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMjc5LjUxNTIsLTE0Mi4xMDAzQzI3OS41MTUyLC0xNDIuMTAwMyAxNjkuNDY4OSwtMTQyLjEwMDMgMTY5LjQ2ODksLTE0Mi4xMDAzIDE2My40Njg5LC0xNDIuMTAwMyAxNTcuNDY4OSwtMTM2LjEwMDMgMTU3LjQ2ODksLTEzMC4xMDAzIDE1Ny40Njg5LC0xMzAuMTAwMyAxNTcuNDY4OSwtODcuNDk5NyAxNTcuNDY4OSwtODcuNDk5NyAxNTcuNDY4OSwtODEuNDk5NyAxNjMuNDY4OSwtNzUuNDk5NyAxNjkuNDY4OSwtNzUuNDk5NyAxNjkuNDY4OSwtNzUuNDk5NyAyNzkuNTE1MiwtNzUuNDk5NyAyNzkuNTE1MiwtNzUuNDk5NyAyODUuNTE1MiwtNzUuNDk5NyAyOTEuNTE1MiwtODEuNDk5NyAyOTEuNTE1MiwtODcuNDk5NyAyOTEuNTE1MiwtODcuNDk5NyAyOTEuNTE1MiwtMTMwLjEwMDMgMjkxLjUxNTIsLTEzMC4xMDAzIDI5MS41MTUyLC0xMzYuMTAwMyAyODUuNTE1MiwtMTQyLjEwMDMgMjc5LjUxNTIsLTE0Mi4xMDAzIiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjIyNC40OTIiIHk9Ii0xMjUuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj50aGVtZV8xPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjIyNC40OTIiIHk9Ii0xMTIuMSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hcHByYWlzYWwsCmNhdGFzdHJvcGhpYzwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyMjQuNDkyIiB5PSItOTguOSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5taXNpbnRlcnByZXRhdGlvbjwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyMjQuNDkyIiB5PSItODUuNyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj4oY3Jvd2RlZCk8L3RleHQ+PC9nPjwhLS0gdGhlbWVfMiAtLT48ZyBpZD0ibm9kZTIiIGNsYXNzPSJub2RlIj48dGl0bGU+CnRoZW1lXzIKPC90aXRsZT4KPHBhdGggZmlsbD0iI2YxZjFmMSIgc3Ryb2tlPSIjOGE4YThhIiBzdHJva2Utd2lkdGg9IjEuMSIgZD0iTTI3Ny4xMzAxLC01My40MDE1QzI3Ny4xMzAxLC01My40MDE1IDE3MS44NTQsLTUzLjQwMTUgMTcxLjg1NCwtNTMuNDAxNSAxNjUuODU0LC01My40MDE1IDE1OS44NTQsLTQ3LjQwMTUgMTU5Ljg1NCwtNDEuNDAxNSAxNTkuODU0LC00MS40MDE1IDE1OS44NTQsLTEyLjE5ODUgMTU5Ljg1NCwtMTIuMTk4NSAxNTkuODU0LC02LjE5ODUgMTY1Ljg1NCwtLjE5ODUgMTcxLjg1NCwtLjE5ODUgMTcxLjg1NCwtLjE5ODUgMjc3LjEzMDEsLS4xOTg1IDI3Ny4xMzAxLC0uMTk4NSAyODMuMTMwMSwtLjE5ODUgMjg5LjEzMDEsLTYuMTk4NSAyODkuMTMwMSwtMTIuMTk4NSAyODkuMTMwMSwtMTIuMTk4NSAyODkuMTMwMSwtNDEuNDAxNSAyODkuMTMwMSwtNDEuNDAxNSAyODkuMTMwMSwtNDcuNDAxNSAyODMuMTMwMSwtNTMuNDAxNSAyNzcuMTMwMSwtNTMuNDAxNSIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSIyMjQuNDkyIiB5PSItMzYuNyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj50aGVtZV8yPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjIyNC40OTIiIHk9Ii0yMy41IiBmb250LWZhbWlseT0iSGVsdmV0aWNhLHNhbnMtU2VyaWYiIGZvbnQtc2l6ZT0iMTEuMDAiIGZpbGw9IiMxMjI4M2EiPmFyb3VzYWwsCmludGVyb2NlcHRpb248L3RleHQ+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iMjI0LjQ5MiIgeT0iLTEwLjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+KGNvdmVyZWQpPC90ZXh0PjwvZz48IS0tIHRoZW1lXzMgLS0+PGcgaWQ9Im5vZGUzIiBjbGFzcz0ibm9kZSI+PHRpdGxlPgp0aGVtZV8zCjwvdGl0bGU+CjxwYXRoIGZpbGw9IiNlNGYxZjEiIHN0cm9rZT0iIzFlN2I3YiIgc3Ryb2tlLXdpZHRoPSIxLjEiIGQ9Ik0xMTMuNzIxNywtMjAzLjQwMTVDMTEzLjcyMTcsLTIwMy40MDE1IDExLjc1ODgsLTIwMy40MDE1IDExLjc1ODgsLTIwMy40MDE1IDUuNzU4OCwtMjAzLjQwMTUgLS4yNDEyLC0xOTcuNDAxNSAtLjI0MTIsLTE5MS40MDE1IC0uMjQxMiwtMTkxLjQwMTUgLS4yNDEyLC0xNjIuMTk4NSAtLjI0MTIsLTE2Mi4xOTg1IC0uMjQxMiwtMTU2LjE5ODUgNS43NTg4LC0xNTAuMTk4NSAxMS43NTg4LC0xNTAuMTk4NSAxMS43NTg4LC0xNTAuMTk4NSAxMTMuNzIxNywtMTUwLjE5ODUgMTEzLjcyMTcsLTE1MC4xOTg1IDExOS43MjE3LC0xNTAuMTk4NSAxMjUuNzIxNywtMTU2LjE5ODUgMTI1LjcyMTcsLTE2Mi4xOTg1IDEyNS43MjE3LC0xNjIuMTk4NSAxMjUuNzIxNywtMTkxLjQwMTUgMTI1LjcyMTcsLTE5MS40MDE1IDEyNS43MjE3LC0xOTcuNDAxNSAxMTkuNzIxNywtMjAzLjQwMTUgMTEzLjcyMTcsLTIwMy40MDE1IiAvPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjYyLjc0MDMiIHk9Ii0xODYuNyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj50aGVtZV8zPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjYyLjc0MDMiIHk9Ii0xNzMuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hdm9pZGFuY2UsCmV4cG9zdXJlPC90ZXh0Pjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjYyLjc0MDMiIHk9Ii0xNjAuMyIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj4odW5kZXJfdGhlb3Jpc2VkKTwvdGV4dD48L2c+PCEtLSB0aGVtZV80IC0tPjxnIGlkPSJub2RlNCIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KdGhlbWVfNAo8L3RpdGxlPgo8cGF0aCBmaWxsPSIjZTRmMWYxIiBzdHJva2U9IiMxZTdiN2IiIHN0cm9rZS13aWR0aD0iMS4xIiBkPSJNMTEwLjgxMTEsLTI3OS40MDE1QzExMC44MTExLC0yNzkuNDAxNSAxNC42Njk0LC0yNzkuNDAxNSAxNC42Njk0LC0yNzkuNDAxNSA4LjY2OTQsLTI3OS40MDE1IDIuNjY5NCwtMjczLjQwMTUgMi42Njk0LC0yNjcuNDAxNSAyLjY2OTQsLTI2Ny40MDE1IDIuNjY5NCwtMjM4LjE5ODUgMi42Njk0LC0yMzguMTk4NSAyLjY2OTQsLTIzMi4xOTg1IDguNjY5NCwtMjI2LjE5ODUgMTQuNjY5NCwtMjI2LjE5ODUgMTQuNjY5NCwtMjI2LjE5ODUgMTEwLjgxMTEsLTIyNi4xOTg1IDExMC44MTExLC0yMjYuMTk4NSAxMTYuODExMSwtMjI2LjE5ODUgMTIyLjgxMTEsLTIzMi4xOTg1IDEyMi44MTExLC0yMzguMTk4NSAxMjIuODExMSwtMjM4LjE5ODUgMTIyLjgxMTEsLTI2Ny40MDE1IDEyMi44MTExLC0yNjcuNDAxNSAxMjIuODExMSwtMjczLjQwMTUgMTE2LjgxMTEsLTI3OS40MDE1IDExMC44MTExLC0yNzkuNDAxNSIgLz48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2Mi43NDAzIiB5PSItMjYyLjciIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+dGhlbWVfNDwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2Mi43NDAzIiB5PSItMjQ5LjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+Z2VuZXRpY3MsCmhlcml0YWJpbGl0eTwvdGV4dD48dGV4dCB0ZXh0LWFuY2hvcj0ibWlkZGxlIiB4PSI2Mi43NDAzIiB5PSItMjM2LjMiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iIzEyMjgzYSI+KHVuZGVyX3RoZW9yaXNlZCk8L3RleHQ+PC9nPjwhLS0gYWx0X2NvZyAtLT48ZyBpZD0ibm9kZTUiIGNsYXNzPSJub2RlIj48dGl0bGU+CmFsdF9jb2cKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iI2YxZjFmMSIgc3Ryb2tlPSIjOGE4YThhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjYyLjc0MDMiIGN5PSItMTA4LjgiIHJ4PSI0Mi4wODU1IiByeT0iMTkuNDY5NSI+PC9lbGxpcHNlPjx0ZXh0IHRleHQtYW5jaG9yPSJtaWRkbGUiIHg9IjYyLjc0MDMiIHk9Ii0xMDUuNSIgZm9udC1mYW1pbHk9IkhlbHZldGljYSxzYW5zLVNlcmlmIiBmb250LXNpemU9IjExLjAwIiBmaWxsPSIjMTIyODNhIj5hbHRfY29nPC90ZXh0PjwvZz48IS0tIGFsdF9jb2cmIzQ1OyZndDt0aGVtZV8xIC0tPjxnIGlkPSJlZGdlMSIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KYWx0X2NvZy0mZ3Q7dGhlbWVfMQo8L3RpdGxlPgo8cGF0aCBmaWxsPSJub25lIiBzdHJva2U9IiM3YjkwOWYiIGQ9Ik0xMDQuODE2NCwtMTA4LjhDMTE4LjY5NzEsLTEwOC44IDEzNC41NzYzLC0xMDguOCAxNTAuMTMxOCwtMTA4LjgiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjE1MC4yNDc5LC0xMTEuMjUwMSAxNTcuMjQ3OSwtMTA4LjggMTUwLjI0NzgsLTEwNi4zNTAxIDE1MC4yNDc5LC0xMTEuMjUwMSI+PC9wb2x5Z29uPjwvZz48IS0tIGZvY2FsIC0tPjxnIGlkPSJub2RlNiIgY2xhc3M9Im5vZGUiPjx0aXRsZT4KZm9jYWwKPC90aXRsZT4KPGVsbGlwc2UgZmlsbD0iIzEyMjgzYSIgc3Ryb2tlPSIjMTIyODNhIiBzdHJva2Utd2lkdGg9IjEuMSIgY3g9IjYyLjc0MDMiIGN5PSItMzcuOCIgcng9IjMzLjI5MDIiIHJ5PSIxOS40Njk1Ij48L2VsbGlwc2U+PHRleHQgdGV4dC1hbmNob3I9Im1pZGRsZSIgeD0iNjIuNzQwMyIgeT0iLTM0LjUiIGZvbnQtZmFtaWx5PSJIZWx2ZXRpY2Esc2Fucy1TZXJpZiIgZm9udC1zaXplPSIxMS4wMCIgZmlsbD0iI2ZmZmZmZiI+Zm9jYWw8L3RleHQ+PC9nPjwhLS0gZm9jYWwmIzQ1OyZndDt0aGVtZV8xIC0tPjxnIGlkPSJlZGdlMiIgY2xhc3M9ImVkZ2UiPjx0aXRsZT4KZm9jYWwtJmd0O3RoZW1lXzEKPC90aXRsZT4KPHBhdGggZmlsbD0ibm9uZSIgc3Ryb2tlPSIjN2I5MDlmIiBkPSJNODkuNDUwMywtNDkuNTI0MkMxMDYuMjc0LC01Ni45MDg5IDEyOC44ODUyLC02Ni44MzQgMTUwLjc4OTEsLTc2LjQ0ODUiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjE0OS44NTQzLC03OC43MTM4IDE1Ny4yNDg4LC03OS4yODQgMTUxLjgyMzgsLTc0LjIyNyAxNDkuODU0MywtNzguNzEzOCI+PC9wb2x5Z29uPjwvZz48IS0tIGZvY2FsJiM0NTsmZ3Q7dGhlbWVfMiAtLT48ZyBpZD0iZWRnZTMiIGNsYXNzPSJlZGdlIj48dGl0bGU+CmZvY2FsLSZndDt0aGVtZV8yCjwvdGl0bGU+CjxwYXRoIGZpbGw9Im5vbmUiIHN0cm9rZT0iIzdiOTA5ZiIgZD0iTTk2LjI1NTMsLTM1LjUyMDhDMTEyLjU3MzQsLTM0LjQxMTEgMTMyLjg2MzEsLTMzLjAzMTMgMTUyLjQ1MjgsLTMxLjY5OTEiIC8+PHBvbHlnb24gZmlsbD0iIzdiOTA5ZiIgc3Ryb2tlPSIjN2I5MDlmIiBwb2ludHM9IjE1Mi44MTIyLC0zNC4xMzA0IDE1OS42Mjk4LC0zMS4yMTEgMTUyLjQ3OTYsLTI5LjI0MTcgMTUyLjgxMjIsLTM0LjEzMDQiPjwvcG9seWdvbj48L2c+PC9nPjwvc3ZnPg==)

## Fetching a corpus from OpenAlex

The corpus above was read from a file. A corpus can also be assembled
from the OpenAlex works API with
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md),
an assistive adapter. It makes a live network call and its result
depends on an external service that changes over time, so it sits
outside the deterministic core of the package. The recommended pattern
is to fetch once, write the result to disk and then work from the saved
file so that later analyses remain reproducible. The call is shown here
but not run.

``` r

# Four pages of 100 lie within the first 10,000 results, so no key is needed.
fetched <- tf_fetch_corpus("panic disorder interoception",
                           per_page = 100,
                           max_records = 400)
fetched$source    # the query, when it ran, how many works matched and were kept
jsonlite::write_json(fetched, "panic-corpus.json", auto_unbox = TRUE,
                     null = "null")
fetched <- tf_read_corpus("panic-corpus.json")
fetched_map <- tf_litmap(fetched)
```

OpenAlex answers requests without a key within a budget of USD 0.10 a
day. A search page costs USD 0.001, so the budget covers about 100
searches of one page each. A free API key raises the budget to USD 1 a
day. Store the key in the `OPENALEX_API_KEY` environment variable, for
example in `.Renviron`, and
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
sends it in a request header, never in the URL or the corpus. The
`mailto` argument is accepted, and OpenAlex ignores it.

Each request returns one page of works, ranked by relevance, from a
result set that is usually far larger. OpenAlex supports pages of up to
100 works and has deprecated larger ones, although it still accepts 200.
`max_records` pages on until that many works are collected. OpenAlex
serves the first 10,000 results of a search by page number, without a
key, and
[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
asks for pages by number while the pages it needs lie within them.
Beyond 10,000 results, OpenAlex serves pages only through a cursor, and
only with a key past the first page. Without one, it rejects the second
page with HTTP 401. The other usual rejection is HTTP 429, sent once the
budget is spent. On any rejection, the function stops with the status
and, when the curl package is installed, OpenAlex’s message. A rejected
request therefore cannot pass for a literature with no themes. When a
page after the first fails, the works fetched before it are not
returned, and the message ends with the number of them, as in
`(after 200 records were fetched)`. A work whose title is null is kept
without a `title`, since the corpus schema types a title as a string.

`fetched$source` records the query, the UTC time of retrieval, the
number of works that matched and the number kept. The frozen corpus read
above keeps the record of the search it came from.

``` r

str(openalex$source)
```

    List of 8
     $ service    : chr "OpenAlex"
     $ endpoint   : chr "https://api.openalex.org/works"
     $ query      : chr "panic disorder"
     $ retrieved  : chr "2026-10-01T23:29:27Z"
     $ total_count: int 186875
     $ n_records  : int 150
     $ per_page   : int 200
     $ sort       : chr "relevance_score:desc"

That record matters because the keywords change. Since late September
2026, OpenAlex has written each work’s keywords with a language model
that reads its title, abstract and venue. It merges and splits that
vocabulary over time, so the same works fetched a week apart can carry
different keywords. Works left without keywords fall back to their
concepts, a deprecated vocabulary of its own.
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
compares keywords as exact strings, so a concept matches a keyword only
where the two vocabularies write a term alike, which the concept ‘Panic
disorder’ and the keyword ‘panic disorder’ do not. Each corpus record
also keeps the work’s DOI as OpenAlex gives it. The example writes the
corpus with `null = "null"`, because `jsonlite` would otherwise write a
missing DOI or count as an empty object, which the corpus schema does
not allow.

Once fetched, the corpus object has the same shape as a file-read corpus
and can be passed to
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md),
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
and
[`tf_lit_diagram()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_lit_diagram.md)
without further change. The file-read `corpus` used throughout this
article shows that shape.

``` r

str(corpus, max.level = 2, list.len = 4)
```

    List of 3
     $ schema_version: chr "1.0"
     $ id            : chr "panic-corpus-demo"
     $ records       :List of 8
      ..$ :List of 5
      ..$ :List of 5
      ..$ :List of 5
      ..$ :List of 5
      .. [list output truncated]

## Tracking new evidence with an external search

Locating a corpus is only one use of a literature search. A narrower,
recurring use is to check whether a search has turned up any source the
theory does not already cite.
[`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
makes that check deterministically, from a theory object and a plain
vector of candidate DOIs.

The bundled panic theory records one DOI as evidence and one for each of
its two registered alternatives, and a DOI cited as an alternative
counts as cited just as an evidence DOI does. Those are the sources the
candidate list below is checked against.

``` r

panic <- tf_read(tf_example_path("panic-network.theory.yaml"))

candidates <- c(
  "10.1176/ajp.155.5.610",                        # already cited as evidence
  # already cited as an alternative, in URL form
  "https://doi.org/10.1016/0005-7967(86)90011-2",
  "https://doi.org/10.1037/0033-2909.99.1.20"     # not yet cited
)

tf_new_evidence_dois(panic, candidates)
```

    [1] "https://doi.org/10.1037/0033-2909.99.1.20"

The comparison is on a normalised form of each DOI, the DOI itself found
wherever it sits in the text, lower-cased and percent-decoded. A plain
DOI, a resolvable URL and the forms `doi: 10...` and `DOI 10...` for the
same work are therefore recognised as the same source, and a trailing
full stop is ignored. Some APA DOIs are also registered with a double
slash after the prefix, as in `10.1037//0033-2909.99.1.20`, and doi.org
redirects each to the DOI with one, so the two forms are the same source
too. A candidate that is `NA` or not a string is skipped. The function
itself has no network dependency, and the search is left to whichever
tool supplies the candidate list.

### Combining it with scopusflow

[`scopusflow`](https://pablobernabeu.github.io/scopusflow/) is a
companion R package, by the same author, for querying the Elsevier
Scopus Search API, and it can supply the candidate DOIs.
`scopus_fetch()` retrieves records for a query, and
`scopus_extract_dois()` reduces them to a plain DOI vector, the input
that
[`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
expects.

`scopusflow` is not a dependency of `theoryforge`, so the snippet below
is illustrative and is not run by this vignette. Install `scopusflow`
and supply a Scopus API key (see its `scopus_has_key()`) to run it.

``` r

library(scopusflow)

query <- scopus_query("panic disorder", "interoception", .op = "AND")
records <- scopus_fetch(query, years = 2015:2026)
candidates <- scopus_extract_dois(records)

tf_new_evidence_dois(panic, candidates)
```

`scopus_diff_dois()` extends this to tracking a search over time. It
compares an earlier and a later retrieval, either `scopus_records`
objects or DOI vectors, and reports which DOIs were added, removed or
unchanged. Re-running a saved query and passing the `"added"` DOIs into
[`tf_new_evidence_dois()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_new_evidence_dois.md)
gives a routine for revisiting a theory’s evidence base as the
literature grows.

``` r

records_2025 <- scopus_fetch(query, years = 2015:2025)
records_2026 <- scopus_fetch(query, years = 2015:2026)
diff <- scopus_diff_dois(records_2025, records_2026)
added <- diff$doi[diff$status == "added"]

tf_new_evidence_dois(panic, added)
```

The last step needs nothing from `scopusflow`. `scopus_diff_dois()`
returns one row per DOI with its status, and we reproduce such a table
here so that the step runs. Only the newly added DOI comes back as new
evidence.

``` r

diff <- data.frame(
  doi = c("10.1176/ajp.155.5.610", "10.1037/0033-2909.99.1.20"),
  status = c("unchanged", "added")
)
added <- diff$doi[diff$status == "added"]

tf_new_evidence_dois(panic, added)
```

    [1] "10.1037/0033-2909.99.1.20"

`scopusflow` also offers `scopus_compare_topics()`, which tracks the
relative publication share of several comparison terms against a
reference term across a range of years. This suits comparing a theory
against its registered alternatives on their standing in the literature,
using the alternatives’ labels as the comparison terms.

``` r

scopus_compare_topics(
  reference_query = "panic disorder",
  comparison_terms = c("cognitive appraisal account", "biological account"),
  years = 2015:2026
)
```

The comparison and its plot, with per-year stability bands, are shown in
scopusflow’s [Comparing
topics](https://pablobernabeu.github.io/scopusflow/articles/comparing-topics.html)
article.

### Using scopusflow for a Scopus-based corpus

[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
and
[`tf_landscape()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_landscape.md)
read the `keywords` and `references` fields of each corpus record, and
`scopusflow` supplies both. `scopus_corpus()` takes the records from
`scopus_fetch()` and enriches them, through Abstract Retrieval, into a
tibble of `id`, `title`, `year`, `keywords` (one character vector of
author keywords per record) and `references` (one data frame of cited
works per record, with `id`, `doi`, `title` and other fields).

[`tf_fetch_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_fetch_corpus.md)
(OpenAlex) stays the built-in default because OpenAlex is free and
answers modest use without a key, so the literature layer works with no
setup. Scopus needs an institutional subscription and an API key, so
`scopusflow` is an opt-in source. The two packages exchange plain data,
a DOI vector or a corpus written to a file, and neither depends on the
other. This keeps the dependencies of `theoryforge` few and lets a
reader use whichever index they have access to.

The corpus format expects a top-level `{schema_version, id, records}`
mapping and, within each record, `references` as a flat list of id
strings, whereas `scopus_corpus()` returns a tibble whose `references`
entries are data frames. Fetch the records and enrich them first:

``` r

# illustrative: needs scopusflow and a configured Scopus API key
recs <- scopusflow::scopus_fetch(query, years = 2015:2026)
# id, title, year, keywords, references
sc   <- scopusflow::scopus_corpus(recs)
```

[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
folds the case of a DOI and drops its resolver prefix, but it compares
every other reference and every keyword as an exact string. When the
tibble is converted to the corpus format, each cited work therefore
needs one key across the whole corpus. Scopus gives a cited work’s DOI
in one record and not at all in another. A key built from the DOI where
there is one, and from the Scopus identifier otherwise, splits one work
into two nodes, and the co-citation map loses its edges. Author keywords
keep their authors’ capitals, which splits the keyword themes in the
same way.

The adapter below therefore keys each cited work by its Scopus
identifier, as `scopus:<id>`. A reference that carries only a DOI
borrows the identifier of another reference with the same DOI anywhere
in the corpus. When the corpus holds no such reference, the DOI-only
reference is keyed as `doi:<doi>`, with the DOI lower-cased and any
resolver prefix removed, and
[`tf_litmap()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_litmap.md)
labels the work with the bare DOI. References with neither are dropped.
Keywords are trimmed and lower-cased, and a missing year is written as
`null`.

``` r

scopus_corpus_to_tf <- function(sc, id) {
  # The package folds the case of the ASCII letters of a DOI and leaves every
  # other character alone, and so does this fold.
  fold_doi <- function(doi) {
    doi <- gsub("([A-Z]+)", "\\L\\1", trimws(doi), perl = TRUE)
    sub("^(https?://(dx\\.)?doi\\.org/|doi:)", "", doi)
  }
  present <- function(x) {
    x <- trimws(as.character(x))
    x[!is.na(x) & !nzchar(x)] <- NA_character_
    x
  }
  # One (Scopus id, DOI) pair per cited work. A record whose lookup failed or
  # found no references has an empty entry.
  cited <- lapply(sc$references, function(refs) {
    if (!is.data.frame(refs) || nrow(refs) == 0L) {
      return(data.frame(sid = character(), doi = character()))
    }
    data.frame(sid = present(refs$id), doi = fold_doi(present(refs$doi)))
  })
  # Every reference that carries both says which Scopus id a DOI belongs to.
  pairs <- do.call(rbind, c(list(data.frame(sid = character(),
                                            doi = character())), cited))
  pairs <- pairs[!is.na(pairs$sid) & !is.na(pairs$doi), , drop = FALSE]
  pairs <- pairs[!duplicated(pairs$doi), , drop = FALSE]
  sid_of_doi <- stats::setNames(pairs$sid, pairs$doi)

  records <- lapply(seq_len(nrow(sc)), function(i) {
    refs <- cited[[i]]
    sid <- refs$sid
    borrow <- is.na(sid) & refs$doi %in% names(sid_of_doi)
    sid[borrow] <- sid_of_doi[refs$doi[borrow]]
    keys <- ifelse(!is.na(sid), paste0("scopus:", sid),
                   ifelse(!is.na(refs$doi), paste0("doi:", refs$doi), NA))
    keywords <- tolower(present(sc$keywords[[i]]))
    record <- list(id = as.character(sc$id[[i]]),
                   title = present(sc$title[[i]]),
                   year = as.integer(sc$year[[i]]),
                   keywords = I(unique(keywords[!is.na(keywords)])),
                   references = I(unique(keys[!is.na(keys)])))
    # The schema accepts a null year, but a title is a string.
    if (is.na(record$title)) record$title <- NULL
    record
  })
  list(schema_version = "1.0", id = id, records = records)
}
```

By default, `jsonlite` writes a missing year as the string `"NA"`. Write
the result with `null = "null"` and `na = "null"` so that a missing year
reaches the file as `null`, then read it back with
[`tf_read_corpus()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read_corpus.md).
[`I()`](https://rdrr.io/r/base/AsIs.html) in the adapter keeps a
one-element keyword or reference list an array under
`auto_unbox = TRUE`.

``` r

# illustrative: continues from the fetch above
lit <- scopus_corpus_to_tf(sc, "scopus:panic disorder")
jsonlite::write_json(lit, "corpus.json", auto_unbox = TRUE,
                     null = "null", na = "null")

corpus <- tf_read_corpus("corpus.json")
tf_litmap(corpus)
```

The next release of `scopusflow` is planned to write this file itself,
with the same keys, so that the adapter is then needed only for earlier
versions.
