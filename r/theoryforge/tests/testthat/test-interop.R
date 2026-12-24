# tf_read_dagitty() (API_SPEC.md section 35). The Python suite (test_interop.py)
# mirrors these tests, and the parity check compares the two readers on
# fixtures/edge/dagitty.cases.json.

interop_edges <- function(theory) {
  sort(vapply(theory$propositions, function(p) {
    paste(p$from, p$to, if (identical(p$relation, "associates")) "associates" else "directed")
  }, ""))
}

test_that("a diagram becomes constructs and propositions", {
  t <- tf_read_dagitty('dag { a [exposure] a -> "b c" -> d; e <- a; a <-> d; f -> {a d} }')
  expect_identical(vapply(t$constructs, function(c) c$id, ""), c("a", "b c", "d", "e", "f"))
  expect_identical(vapply(t$propositions, function(p) paste(p$id, p$from, p$to, p$relation), ""),
                   c("p1 a b c causes", "p2 b c d causes", "p3 a e causes",
                     "p4 a d associates", "p5 f a causes", "p6 f d causes"))
  expect_identical(t$maturity, "draft")
  expect_identical(t$provenance[[1]]$detail, "5 constructs, 6 propositions")
  # A diagram cannot supply definitions, so the theory does not validate yet.
  expect_error(tf_validate(t), "construct[0] missing/empty definition", fixed = TRUE)
})

test_that("the causal_dag export reads back as the same edges", {
  for (name in c("panic-network.theory.yaml", "modality-switching.theory.yaml")) {
    t <- tf_read(tf_example_path(name))
    back <- tf_read_dagitty(tf_diagram(t, "causal_dag"))
    expect_identical(interop_edges(back), interop_edges(t), info = name)
  }
})

test_that("arrows take the relation asked for and refuse what theoryforge cannot hold", {
  expect_identical(tf_read_dagitty("x -> y", relation = "decreases")$propositions[[1]]$relation,
                   "decreases")
  expect_error(tf_read_dagitty("x -> y", relation = "mediates"),
               "read_dagitty requires relation to be one of causes, increases, decreases",
               fixed = TRUE)
  expect_error(tf_read_dagitty("x -- y"), "undirected edge (--)", fixed = TRUE)
})

test_that("every mark dagitty reads as unobserved keeps the variable out of adjustment", {
  # dagitty reads latent, l, unobserved and u as one mark, and its own help page
  # writes 'z [unobserved]' and 'z[u]'. White space separates attributes as a
  # comma does. z is the only confounder of x and y, so no set of observed
  # variables identifies the effect.
  marks <- c("latent", "l", "unobserved", "u", '"latent"', "u=1", 'label="a, b",u',
             'label="a \\" b",u', 'latent pos="0,1"', "exposure latent", "exposure\tu",
             'pos="0,1" u', 'latent\npos="0,1"', 'pos = "0,1" l', 'pos="0,1"unobserved',
             '"lat" + "ent"')
  for (mark in marks) {
    codes <- c(
      sprintf("dag { x -> y ; x <- z -> y ; x [exposure] y [outcome] z [%s] }", mark),
      sprintf("dag { x -> y ; {z [%s]} -> {x y} }", mark)
    )
    for (code in codes) {
      t <- tf_read_dagitty(code)
      latent <- vapply(t$constructs, function(c) isTRUE(c$x_latent), NA)
      expect_identical(vapply(t$constructs[latent], function(c) c$id, ""), "z", info = code)
      t <- tf_add_prediction(t, "h1", "x affects y", "existence",
                             claim = list(kind = "effect", x = "x", y = "y", sign = "nonzero"))
      claim <- tf_entailments(t)$claims[[1]]
      expect_false(claim$identified, info = code)
      expect_identical(claim$adjustment, NA, info = code)
    }
  }
})

test_that("both marks of a selected variable are refused", {
  for (code in c("dag { x -> y; x -> w; w [selected] }", "dag { x -> y; x -> w; w [s] }",
                 "dag { x -> {y w [s]} }", 'dag { x -> y; x -> w; w [selected pos="0,1"] }',
                 "dag { x -> y; x -> w; w [exposure s] }")) {
    expect_error(tf_read_dagitty(code),
                 paste("read_dagitty cannot read a selected variable; theoryforge holds no",
                       "selection on a variable"),
                 fixed = TRUE, info = code)
  }
})

test_that("the value of an attribute marks nothing", {
  # dagitty joins quoted texts with a plus sign, so 'label="a" + "u"' is one label.
  for (value in c("label=latent", "label = u", 'label="u l, s"', 'label="a" + "u"', "beta=\nl",
                  "latent2 s2")) {
    t <- tf_read_dagitty(sprintf("dag { x -> y ; x [%s] y [%s, exposure] }", value, value))
    expect_identical(lapply(t$constructs, function(c) c$x_latent), list(NULL, NULL), info = value)
  }
})

test_that("a name with quotation marks reads back from the causal_dag export", {
  # DAGitty writes a quotation mark inside a quoted name as \", and so does the
  # view. A backslash before any other character stands for itself.
  for (name in c('said "yes"', '"', '5" screen', 'a\\"b', "a\\b", '"a" and "b"')) {
    t <- tf_theory("q", "Q") |>
      tf_add_construct(name, "A", "d") |>
      tf_add_construct("y", "Y", "d") |>
      tf_add_proposition("p1", name, "y", "increases")
    back <- tf_read_dagitty(tf_diagram(t, "causal_dag"))
    expect_identical(vapply(back$constructs, function(c) c$id, ""), c(name, "y"))
    expect_identical(lapply(back$propositions, function(p) c(p$from, p$to)), list(c(name, "y")))
  }
})

test_that("a variable associated only with itself reads as a construct outside the graph", {
  # DAGitty writes z <-> z without complaint. The association adds nothing, so
  # z is no vertex, as in the Python suite.
  t <- tf_read_dagitty("dag { x -> y; z <-> z }")
  expect_identical(vapply(t$propositions, function(p) p$relation, ""), c("causes", "associates"))
  expect_identical(unlist(tf_implications(t)$constructs), c("x", "y"))
})

test_that("tf_read_dagitty reads ten thousand edges and keeps each once", {
  # Two groups of 100 give 10000 edges, drawn again with the arrow reversed and
  # once more as an association. The Python suite reads the same text.
  a <- paste0("a", 0:99)
  b <- paste0("\"b ", 0:99, "\"")
  text <- sprintf("dag { {%s} -> {%s}; {%s} <- {%s}; a0 <-> \"b 0\"; a0 -> \"b 0\" }",
                  paste(a, collapse = " "), paste(b, collapse = " "),
                  paste(b, collapse = " "), paste(a, collapse = " "))
  t <- tf_read_dagitty(text)
  expect_length(t$constructs, 200L)
  expect_length(t$propositions, 10001L)
  ends <- function(p) c(p$from, p$to, p$relation)
  expect_identical(ends(t$propositions[[1]]), c("a0", "b 0", "causes"))
  expect_identical(ends(t$propositions[[2]]), c("a0", "b 1", "causes"))
  expect_identical(ends(t$propositions[[101]]), c("a1", "b 0", "causes"))
  expect_identical(ends(t$propositions[[10001]]), c("a0", "b 0", "associates"))
  expect_identical(t$propositions[[10001]]$id, "p10001")
})
