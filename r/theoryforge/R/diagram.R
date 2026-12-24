#' Diagram intermediate representations.
#'
#' Deterministic string renderers for every diagram type.
#' @name diagram
#' @noRd
#' @keywords internal
NULL

.tf_DIAGRAM_TYPES <- c("nomological_net", "provenance", "causal_dag",
                       "development_roadmap", "pipeline", "context", "workflow", "venn",
                       "rigour", "severity")

# Escape a DOT label: replace backslash then double-quote (order matters).
.tf_esc <- function(s) {
  if (is.null(s) || length(s) == 0L) {
    s <- ""
  } else {
    s <- s[[1L]]
    if (is.na(s)) s <- ""
  }
  s <- as.character(s)
  s <- gsub("\\", "\\\\", s, fixed = TRUE)
  s <- gsub('"', '\\"', s, fixed = TRUE)
  s
}

# Truncate an over-long label with an ellipsis so it does not overrun adjacent
# chart elements. Identical to the Python reference so SVG output stays
# byte-identical; a no-op for the short identifiers used throughout.
.tf_trunc <- function(s, n) {
  s <- as.character(s)
  if (nchar(s) > n) paste0(substr(s, 1L, n - 1L), "\u2026") else s
}

# The Meridian palette the DOT views share: fill/border pairs keyed by role.
# These are part of the IR (both implementations emit them byte-identically),
# so a renderer needs no styling of its own.
.tf_INK <- "#12283A"
.tf_FILLS <- list(
  construct   = c("#E4F1F1", "#1E7B7B"),
  proposition = c("#FBF1DC", "#9C6B14"),
  prediction  = c("#E7EDF5", "#33567A"),
  passed      = c("#E5F2E7", "#3E7A46"),
  failed      = c("#F9E5E4", "#B2453C"),
  unrecorded  = c("#F1F1F1", "#8A8A8A"),
  scope       = c("#FBF7EA", "#B49B55"),
  rival       = c("#F1F1F1", "#8A8A8A"),
  warn        = c("#FBF1DC", "#9C6B14"),
  fail        = c("#F9E5E4", "#B2453C"),
  covered     = c("#F1F1F1", "#8A8A8A")
)

# How many advisory steps the development roadmap places side by side.
.tf_ROADMAP_COLS <- 3L

# The label of each test-outcome role. An outcome whose `passed` is absent,
# null or not a logical records no result, as the preregistration says.
.tf_RESULT_LABEL <- c(passed = "passed", failed = "failed", unrecorded = "no result recorded")

# The relation and the prediction type as a label: the enum value, or "" when
# it is absent (API_SPEC.md section 3, "Reading a theory").
.tf_rel <- function(p) .tf_enum_str(p, "relation", .tf_RELATION)
.tf_ptype <- function(p) .tf_enum_str(p, "type", .tf_PRED_TYPE)

.tf_fill <- function(role) {
  fc <- .tf_FILLS[[role]]
  sprintf('fillcolor="%s", color="%s"', fc[[1L]], fc[[2L]])
}

# The shared style header every DOT view opens with.
.tf_prelude <- function(name, rankdir, directed = TRUE) {
  kw <- if (directed) "digraph" else "graph"
  c(
    paste0(kw, " ", name, " {"),
    paste0('  graph [rankdir=', rankdir, ', bgcolor="transparent", fontname="Helvetica", ',
           'fontsize=11, pad="0.2", nodesep="0.3", ranksep="0.45"];'),
    paste0('  node [fontname="Helvetica", fontsize=11, shape=box, style="rounded,filled", ',
           'color="#33567A", fillcolor="#F2F6F9", fontcolor="', .tf_INK, '", penwidth=1.1, ',
           'margin="0.16,0.1"];'),
    '  edge [fontname="Helvetica", fontsize=10, color="#7B909F", fontcolor="#0F6E6E", arrowsize=0.7];'
  )
}

# `text` broken at spaces onto lines of at most `width` characters. A longer
# single word stays whole. The text is split at every space, and the empty
# words that a run of spaces or a final space leaves are kept like any other
# word. An empty text gives no lines. Mirrors Python's diagram._wrap_lines.
.tf_wrap_lines <- function(text, width) {
  if (!nzchar(text)) {
    return(character(0))
  }
  words <- strsplit(text, " ", fixed = TRUE)[[1L]]
  # strsplit() drops the empty field after a final space, which Python's
  # str.split(" ") keeps, so it is put back.
  if (endsWith(text, " ")) {
    words <- c(words, "")
  }
  lines <- character(0)
  cur <- ""
  for (word in words) {
    if (!nzchar(cur)) {
      cur <- word
    } else if (nchar(cur) + 1L + nchar(word) <= width) {
      cur <- paste0(cur, " ", word)
    } else {
      lines <- c(lines, cur)
      cur <- word
    }
  }
  if (nzchar(cur)) {
    lines <- c(lines, cur)
  }
  lines
}

# Escape a label and wrap it onto lines of at most `width` characters, breaking
# at spaces (a longer single word stays whole). Wrapping happens after
# escaping, and lines join with a literal backslash-n, DOT's in-label newline,
# so nodes stay narrow enough for a documentation column.
.tf_wrap <- function(s, width = 18L) {
  paste(.tf_wrap_lines(.tf_esc(s), width), collapse = "\\n")
}

.tf_nomological_net <- function(T) {
  lines <- .tf_prelude("nomological_net", "LR")
  for (c in .tf_list(T, "constructs")) {
    lines <- c(lines, sprintf('  "%s" [label="%s", %s];',
                              .tf_esc(.tf_str(c, "id")), .tf_wrap(.tf_str(c, "label")),
                              .tf_fill("construct")))
  }
  for (p in .tf_list(T, "propositions")) {
    # The label gives the proposition's id with its relation, so that the ids
    # a prediction derives from can be found on the figure.
    parts <- c(.tf_str(p, "id"), .tf_rel(p))
    label <- .tf_esc(paste(parts[nzchar(parts)], collapse = ": "))
    # An association states covariance with no direction (API_SPEC.md section
    # 28), so its edge is drawn without arrowheads.
    undirected <- if (.tf_rel(p) %in% .tf_BIDIRECTED) ", dir=none" else ""
    lines <- c(lines, sprintf('  "%s" -> "%s" [label="%s"%s];',
                              .tf_esc(.tf_str(p, "from")), .tf_esc(.tf_str(p, "to")),
                              label, undirected))
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

.tf_provenance <- function(T) {
  lines <- .tf_prelude("provenance", "TB")
  steps <- .tf_list(T, "provenance")
  for (i in seq_along(steps)) {
    s <- steps[[i]]
    action <- .tf_str(s, "action")
    detail <- .tf_str(s, "detail")
    label <- paste0(.tf_esc(action),
                    if (nzchar(.tf_trim(detail))) paste0("\\n", .tf_wrap(detail, 26L)) else "")
    lines <- c(lines, sprintf('  "n%d" [label="%s"];', i, label))
  }
  if (length(steps) >= 2L) {
    for (i in seq_len(length(steps) - 1L)) {
      lines <- c(lines, sprintf('  "n%d" -> "n%d";', i, i + 1L))
    }
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

# An id the causal_dag view writes bare: one that DOT reads as an identifier
# without quotes and that is not one of DOT's keywords, which Graphviz matches
# in any case (API_SPEC.md section 5). dagitty reads every such id as written.
# PCRE's "$" also matches before a final newline, so the pattern ends at "\z",
# the end of the string, as Python's fullmatch() does.
.tf_DAG_BARE <- "^[A-Za-z_][A-Za-z0-9_]*\\z"
.tf_DOT_KEYWORDS <- c("node", "edge", "graph", "digraph", "subgraph", "strict")
# dagitty refuses a node with either name even when it is quoted. It compares
# the name exactly, so `Node` is exported, quoted.
.tf_DAGITTY_RESERVED <- c("node", "graph")

# An id as the causal_dag view writes it: bare when DOT reads it bare, and
# otherwise double-quoted with each double quote escaped by a backslash. Other
# backslashes are kept as they are, because dagitty does not unescape them, so
# the id reads back as written. The two ids dagitty reserves cannot be written
# at all, and nor can an id that ends with a backslash, which would escape its
# own closing quote: dagitty cannot read the line, and Graphviz would read the
# rest of it as DOT.
.tf_dag_id <- function(s) {
  if (s %in% .tf_DAGITTY_RESERVED) {
    stop(sprintf("causal_dag cannot export construct id '%s': dagitty reserves it", s),
         call. = FALSE)
  }
  if (endsWith(s, "\\")) {
    stop(sprintf(paste0("causal_dag cannot export construct id '%s': ",
                        "dagitty cannot read an id that ends with a backslash"), s),
         call. = FALSE)
  }
  if (grepl(.tf_DAG_BARE, s, perl = TRUE) && !(.tf_ascii_lower(s) %in% .tf_DOT_KEYWORDS)) {
    return(s)
  }
  paste0('"', gsub('"', '\\"', s, fixed = TRUE), '"')
}

.tf_causal_dag <- function(T) {
  # The graph tf_implications() reads (API_SPEC.md sections 5 and 27): a line
  # per directed relation, and a bidirected line per association between two
  # different constructs, in proposition file order. It is
  # emitted as written, with no acyclicity check, so a theory with a feedback
  # loop (the panic-network example has one) yields a cyclic graph inside a
  # `dag` block. dagitty accepts it but reads it by d-separation, which a cyclic
  # model is guaranteed to satisfy only in special cases, a linear model among
  # them (Bongers et al., 2021, Theorem 6.3). tf_implications() refuses the
  # graph by default and reads it by sigma-separation with cycles = "sigma".
  props <- .tf_list(T, "propositions")
  lines <- c("dag {")
  # A construct that tf_read_dagitty() read as unobserved keeps the mark.
  for (c in .tf_list(T, "constructs")) {
    if (isTRUE(.tf_get(c, "x_latent"))) {
      lines <- c(lines, sprintf("  %s [latent]", .tf_dag_id(.tf_str(c, "id"))))
    }
  }
  # Each id goes through .tf_dag_id(), `from` before `to`, so a refused id is
  # the first one the view would write.
  for (p in props) {
    frm <- .tf_str(p, "from")
    to <- .tf_str(p, "to")
    if (.tf_rel(p) %in% .tf_DIRECTED) {
      a <- .tf_dag_id(frm)
      lines <- c(lines, sprintf("  %s -> %s", a, .tf_dag_id(to)))
    } else if (.tf_rel(p) %in% .tf_BIDIRECTED && frm != to) {
      a <- .tf_dag_id(frm)
      lines <- c(lines, sprintf("  %s <-> %s", a, .tf_dag_id(to)))
    }
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

.tf_development_roadmap <- function(T) {
  rep <- tf_check(T)
  spec <- tf_checklist()
  criterion <- vapply(spec$items, function(s) .tf_str(s, "criterion"), character(1L))
  names(criterion) <- vapply(spec$items, function(s) .tf_str(s, "id"), character(1L))
  # An item with nothing to assess asks for no work, so only failed and warned
  # items are steps.
  todo <- Filter(function(it) it$status %in% c("fail", "warn"), rep$items)
  # Only a failed blocker blocks the gate. The derivation chain warns, and
  # leaves the gate open, when a feedback loop leaves claims unread.
  gates <- function(it) identical(it$severity_if_fail, "blocker") && identical(it$status, "fail")
  # Failed blockers before the rest, and heavier checks before lighter ones.
  # The order is the recommendation: a reader who works down the column
  # addresses what gates the theory first, rather than whatever the checklist
  # happens to list first.
  if (length(todo) > 0L) {
    blocks <- vapply(todo, gates, logical(1L))
    weight <- vapply(todo, function(it) as.numeric(it$weight), numeric(1L))
    todo <- todo[order(ifelse(blocks, 0L, 1L), -weight, seq_along(todo))]
  }
  lines <- .tf_prelude("development_roadmap", "TB")
  # The hub names the theory and its standing, so the column beneath it reads
  # as this theory's outstanding work rather than an anonymous list. The
  # checklist's version says which criteria the score describes.
  lines <- c(lines, sprintf(
    '  "roadmap" [shape=ellipse, label="%s\\nchecklist %s\\nchecklist score %s, gate %s", fillcolor="%s", color="%s", fontcolor="#FFFFFF"];',
    .tf_wrap(.tf_str(T, "title"), 20L), .tf_esc(rep$checklist_version),
    .tf_fmt(rep$aggregate_score), .tf_esc(rep$gate),
    .tf_INK, .tf_INK))
  if (length(todo) == 0L) {
    lines <- c(lines, sprintf('  "all_checks_pass" [label="all checks pass", %s];',
                              .tf_fill("passed")),
               '  "roadmap" -> "all_checks_pass";')
  } else {
    for (i in seq_along(todo)) {
      it <- todo[[i]]
      consequence <- if (gates(it)) "blocks the gate" else "advisory"
      lines <- c(lines, sprintf('  "%s" [label="%d. %s\\n%s\\n%s", %s];',
                                .tf_esc(it$id), i, .tf_esc(it$id),
                                .tf_wrap(criterion[[as.character(it$id)]], 22L),
                                consequence, .tf_fill(it$status)))
    }
    # What gates the theory runs down the spine one step at a time; the
    # advisories that follow are laid out several abreast, which keeps a
    # long list from growing into a strip too tall to take in at once.
    blockers <- Filter(gates, todo)
    advisories <- Filter(Negate(gates), todo)
    prev <- "roadmap"
    for (it in blockers) {
      lines <- c(lines, sprintf('  "%s" -> "%s";', prev, .tf_esc(it$id)))
      prev <- .tf_esc(it$id)
    }
    starts <- seq_len(ceiling(length(advisories) / .tf_ROADMAP_COLS))
    heads <- character(0L)
    for (r in starts) {
      from <- (r - 1L) * .tf_ROADMAP_COLS + 1L
      row <- advisories[from:min(from + .tf_ROADMAP_COLS - 1L, length(advisories))]
      head <- .tf_esc(row[[1L]]$id)
      lines <- c(lines, if (r == 1L) {
        sprintf('  "%s" -> "%s";', prev, head)
      } else {
        sprintf('  "%s" -> "%s" [style=invis];', heads[[r - 1L]], head)
      })
      heads <- c(heads, head)
      lines <- c(lines, if (length(row) > 1L) {
        chain <- paste(vapply(row, function(x) sprintf('"%s"', .tf_esc(x$id)), character(1L)),
                       collapse = " -> ")
        sprintf("  { rank=same; %s [style=invis]; }", chain)
      } else {
        sprintf('  { rank=same; "%s"; }', head)
      })
    }
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

# "passed" or "failed" when an outcome's `passed` is TRUE or FALSE, and
# "unrecorded" otherwise. Mirrors Python's diagram._result_role.
.tf_result_role <- function(t) {
  passed <- .tf_get(t, "passed")
  if (isTRUE(passed)) "passed" else if (isFALSE(passed)) "failed" else "unrecorded"
}

# Each test outcome as list(pid, node, role, date), in file order. The k-th
# outcome of one prediction, from the second on, takes the node suffix "#<k>".
# A replication thus gets a node and an edge of its own, which Graphviz would
# otherwise merge into the first, showing only the last result. "#" lies
# outside the ids the shipped theories use, so the suffix cannot meet a sibling
# prediction such as h1_2, as "_2" would. When a prediction has several
# outcomes, each carries its date, when it has one, so that they can be told
# apart (API_SPEC.md section 12).
.tf_outcome_nodes <- function(T) {
  tos <- .tf_list(T, "test_outcomes")
  pids <- vapply(tos, function(t) .tf_str(t, "prediction_id"), character(1))
  out <- vector("list", length(tos))
  for (i in seq_along(tos)) {
    t <- tos[[i]]
    pid <- pids[[i]]
    k <- sum(pids[seq_len(i)] == pid)
    date <- .tf_str(t, "date")
    out[[i]] <- list(
      pid = pid,
      node = if (k == 1L) pid else paste0(pid, "#", k),
      role = .tf_result_role(t),
      date = if (sum(pids == pid) > 1L && .tf_ne_str(date)) date else ""
    )
  }
  out
}

.tf_pipeline <- function(T) {
  lines <- .tf_prelude("pipeline", "LR")
  preds <- .tf_list(T, "predictions")
  for (p in preds) {
    lines <- c(lines, sprintf('  "%s" [label="%s\\n%s", %s];',
                              .tf_esc(.tf_str(p, "id")), .tf_esc(.tf_str(p, "id")),
                              .tf_esc(.tf_ptype(p)), .tf_fill("prediction")))
  }
  # Under rankdir=LR, Graphviz stacks the nodes of a rank from the bottom up in
  # the order they are declared. An invisible chain through the predictions in
  # file order puts the first at the top. A repeated id joins the chain once.
  chain <- unique(vapply(preds, function(p) .tf_esc(.tf_str(p, "id")), character(1)))
  if (length(chain) > 1L) {
    lines <- c(lines, sprintf("  { rank=same; %s [style=invis]; }",
                              paste0('"', chain, '"', collapse = " -> ")))
  }
  for (o in .tf_outcome_nodes(T)) {
    rid <- paste0("result_", o$node)
    label <- paste0(.tf_RESULT_LABEL[[o$role]], if (nzchar(o$date)) paste0("\\n", .tf_esc(o$date)))
    lines <- c(lines, sprintf('  "%s" [label="%s", %s];', .tf_esc(rid), label, .tf_fill(o$role)))
    lines <- c(lines, sprintf('  "%s" -> "%s";', .tf_esc(o$pid), .tf_esc(rid)))
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

.tf_context <- function(T) {
  lines <- .tf_prelude("context", "LR")
  lines <- c(lines, sprintf('  "theory" [shape=ellipse, label="%s", fillcolor="%s", color="%s", fontcolor="#FFFFFF"];',
                            .tf_wrap(.tf_str(T, "title"), 20L), .tf_INK, .tf_INK))
  for (c in .tf_list(T, "constructs")) {
    cid <- .tf_esc(.tf_str(c, "id"))
    lines <- c(lines, sprintf('  "%s" [label="%s", %s];', cid,
                              .tf_wrap(.tf_str(c, "label")), .tf_fill("construct")))
    lines <- c(lines, sprintf('  "theory" -> "%s";', cid))
  }
  bcs <- .tf_str_list(.tf_get(T, "boundary_conditions"))
  for (i in seq_along(bcs)) {
    lines <- c(lines, sprintf('  "scope%d" [shape=note, style="filled", label="%s", %s];',
                              i, .tf_wrap(bcs[[i]]), .tf_fill("scope")))
    lines <- c(lines, sprintf('  "scope%d" -> "theory" [style=dotted, label="holds within"];', i))
  }
  for (a in .tf_list(T, "alternatives")) {
    aid <- .tf_esc(.tf_str(a, "id"))
    lines <- c(lines, sprintf('  "%s" [style="rounded,filled,dashed", label="%s", %s];',
                              aid, .tf_wrap(.tf_str(a, "label")), .tf_fill("rival")))
    lines <- c(lines, sprintf('  "theory" -> "%s" [style=dashed, label="contrasts with"];', aid))
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

.tf_cluster_open <- function(key, title) {
  c(sprintf("  subgraph cluster_%s {", key),
    sprintf('    label="%s";', title),
    '    style="rounded";',
    '    color="#C4D1D9";',
    '    fontcolor="#5B7285";')
}

.tf_workflow <- function(T) {
  lines <- .tf_prelude("workflow", "LR")
  lines <- c(lines, .tf_cluster_open("build", "building"))
  for (c in .tf_list(T, "constructs")) {
    lines <- c(lines, sprintf('    "%s" [label="%s", %s];', .tf_esc(.tf_str(c, "id")),
                              .tf_wrap(.tf_str(c, "label"), 16L), .tf_fill("construct")))
  }
  lines <- c(lines, "  }", .tf_cluster_open("relate", "propositions"))
  for (p in .tf_list(T, "propositions")) {
    lines <- c(lines, sprintf('    "prop_%s" [label="%s\\n%s", %s];',
                              .tf_esc(.tf_str(p, "id")), .tf_esc(.tf_str(p, "id")),
                              .tf_esc(.tf_rel(p)), .tf_fill("proposition")))
  }
  lines <- c(lines, "  }", .tf_cluster_open("predict", "predictions"))
  for (p in .tf_list(T, "predictions")) {
    lines <- c(lines, sprintf('    "pred_%s" [label="%s\\n%s", %s];',
                              .tf_esc(.tf_str(p, "id")), .tf_esc(.tf_str(p, "id")),
                              .tf_esc(.tf_ptype(p)), .tf_fill("prediction")))
  }
  lines <- c(lines, "  }", .tf_cluster_open("test", "testing"))
  outcomes <- .tf_outcome_nodes(T)
  for (o in outcomes) {
    label <- paste0(.tf_esc(o$pid), "\\n", .tf_RESULT_LABEL[[o$role]],
                    if (nzchar(o$date)) paste0("\\n", .tf_esc(o$date)))
    lines <- c(lines, sprintf('    "outcome_%s" [label="%s", %s];',
                              .tf_esc(o$node), label, .tf_fill(o$role)))
  }
  lines <- c(lines, "  }")
  for (p in .tf_list(T, "propositions")) {
    pid <- .tf_esc(.tf_str(p, "id"))
    # A dashed edge leads from the proposition to the construct it acts on, so a
    # feedback loop shows. It does not constrain the ranks, which keeps every
    # construct in the first column. An association has no direction
    # (API_SPEC.md section 28), so its edge has no arrowhead.
    undirected <- if (.tf_rel(p) %in% .tf_BIDIRECTED) ", dir=none" else ""
    lines <- c(lines,
               sprintf('  "%s" -> "prop_%s";', .tf_esc(.tf_str(p, "from")), pid),
               sprintf('  "prop_%s" -> "%s" [style=dashed, constraint=false%s];',
                       pid, .tf_esc(.tf_str(p, "to")), undirected))
  }
  for (pred in .tf_list(T, "predictions")) {
    for (src in .tf_str_list(.tf_get(pred, "derives_from"))) {
      lines <- c(lines, sprintf('  "prop_%s" -> "pred_%s";', .tf_esc(src), .tf_esc(.tf_str(pred, "id"))))
    }
  }
  for (o in outcomes) {
    lines <- c(lines, sprintf('  "pred_%s" -> "outcome_%s";', .tf_esc(o$pid), .tf_esc(o$node)))
  }
  lines <- c(lines, "}")
  paste0(paste(lines, collapse = "\n"), "\n")
}

# Open an SVG element carrying explicit dimensions as well as a viewBox. A
# viewBox on its own leaves the image with no intrinsic size, so a browser
# resolves `width: auto` to the full width of the container and scales the
# declared 13px type by whatever factor that implies. The three chart views
# declare different viewBox widths, so the same label would render at a
# different size in each figure. Stating width and height gives each view its
# natural size wherever it is embedded, which is what the rendered Graphviz
# views already do, and leaves the stylesheet free to shrink a wide chart on a
# narrow viewport without inflating the type on a wide one.
.tf_svg_open <- function(width, height) {
  sprintf(paste0('<svg xmlns="http://www.w3.org/2000/svg" width="%d" height="%d" ',
                 'viewBox="0 0 %d %d" font-family="sans-serif" font-size="13">'),
          width, height, width, height)
}

# The outline carries the set structure, so it is drawn in the teal already used
# for construct borders elsewhere in the palette. That colour clears the 3:1
# contrast floor for graphical objects (WCAG 1.4.11) against both the light
# paper and the dark page. The translucent fill is decorative reinforcement
# only: no opacity composites to a readable ratio on a dark page, which is why
# the boundary has to do the work.
.tf_vcircle <- function(cx, cy, r) {
  sprintf('  <circle cx="%d" cy="%d" r="%d" fill="#4e79a7" fill-opacity="0.35" stroke="#1e7b7b"/>', cx, cy, r)
}
.tf_vlabel <- function(x, y, s) {
  sprintf('  <text x="%d" y="%d" text-anchor="middle">%s</text>', x, y, .tf_xml(s))
}
.tf_vcount <- function(x, y, k) {
  sprintf('  <text x="%d" y="%d" text-anchor="middle" font-weight="bold">%d</text>', x, y, k)
}

# The Venn view wraps a construct name at this many characters and sets its
# lines this many pixels apart.
.tf_VENN_WRAP <- 18L
.tf_VENN_LINE <- 16L

# A wrapped construct name, one <tspan> per line, the first at `y`.
.tf_vname <- function(x, y, lines) {
  ys <- y + (seq_along(lines) - 1L) * .tf_VENN_LINE
  spans <- paste0(sprintf('<tspan x="%d" y="%d">', x, ys),
                  vapply(lines, .tf_xml, character(1), USE.NAMES = FALSE),
                  "</tspan>", collapse = "")
  sprintf('  <text x="%d" y="%d" text-anchor="middle">%s</text>', x, y, spans)
}

# Each name is wrapped as DOT labels are, and the circles move down by the
# lines that the names above them add. When the theory has more than three
# constructs, a second title line says that only the first three are drawn, and
# the circles move down by that line too.
.tf_venn <- function(T) {
  every <- .tf_list(T, "constructs")
  constructs <- if (length(every) > 3L) every[1:3] else every
  n <- length(constructs)
  nms <- list()
  setlist <- list()
  for (c in constructs) {
    nm <- .tf_str(c, "label")
    if (!nzchar(nm)) nm <- .tf_str(c, "id")
    nm <- .tf_wrap_lines(nm, .tf_VENN_WRAP)
    nms[[length(nms) + 1L]] <- if (length(nm)) nm else ""
    setlist[[length(setlist) + 1L]] <- unique(.tf_str_list(.tf_get(c, "boundary_conditions")))
  }
  title <- '  <text x="190" y="24" text-anchor="middle" font-size="15">Construct scope overlap'
  top <- 0L
  if (length(every) > 3L) {
    title <- paste0(title, sprintf(
      '<tspan x="190" y="42" font-size="13">first three of %d constructs</tspan>', length(every)))
    top <- 18L
  }
  # The first two names sit above the circles and the third below them.
  dy <- top + (max(1L, lengths(nms[seq_len(min(n, 2L))])) - 1L) * .tf_VENN_LINE
  below <- if (n == 3L) (length(nms[[3L]]) - 1L) * .tf_VENN_LINE else 0L
  out <- c(.tf_svg_open(380L, 300L + dy + below), paste0(title, "</text>"))
  if (n == 0L) {
    out <- c(out, .tf_vlabel(190L, 150L, "(no constructs)"))
  } else if (n == 1L) {
    a <- setlist[[1L]]
    out <- c(out, .tf_vcircle(190L, 150L + dy, 82L), .tf_vname(190L, 55L + top, nms[[1L]]),
             .tf_vcount(190L, 155L + dy, length(a)))
  } else if (n == 2L) {
    a <- setlist[[1L]]; b <- setlist[[2L]]
    out <- c(out, .tf_vcircle(150L, 150L + dy, 82L), .tf_vcircle(230L, 150L + dy, 82L),
             .tf_vname(110L, 50L + top, nms[[1L]]), .tf_vname(270L, 50L + top, nms[[2L]]),
             .tf_vcount(110L, 155L + dy, length(setdiff(a, b))),
             .tf_vcount(190L, 155L + dy, length(intersect(a, b))),
             .tf_vcount(270L, 155L + dy, length(setdiff(b, a))))
  } else {
    a <- setlist[[1L]]; b <- setlist[[2L]]; cc <- setlist[[3L]]
    out <- c(out, .tf_vcircle(150L, 135L + dy, 78L), .tf_vcircle(230L, 135L + dy, 78L),
             .tf_vcircle(190L, 195L + dy, 78L),
             .tf_vname(110L, 45L + top, nms[[1L]]), .tf_vname(270L, 45L + top, nms[[2L]]),
             .tf_vname(190L, 290L + dy, nms[[3L]]),
             .tf_vcount(120L, 115L + dy, length(setdiff(setdiff(a, b), cc))),
             .tf_vcount(260L, 115L + dy, length(setdiff(setdiff(b, a), cc))),
             .tf_vcount(190L, 230L + dy, length(setdiff(setdiff(cc, a), b))),
             .tf_vcount(190L, 105L + dy, length(setdiff(intersect(a, b), cc))),
             .tf_vcount(145L, 180L + dy, length(setdiff(intersect(a, cc), b))),
             .tf_vcount(235L, 180L + dy, length(setdiff(intersect(b, cc), a))),
             .tf_vcount(190L, 160L + dy, length(intersect(intersect(a, b), cc))))
  }
  out <- c(out, "</svg>")
  paste0(paste(out, collapse = "\n"), "\n")
}

# An item with nothing to assess (n/a), like any other status, is grey.
.tf_STATUS_COLOUR <- c(pass = "#4caf50", warn = "#ff9800", fail = "#f44336", "n/a" = "#9e9e9e")

.tf_rigor <- function(T) {
  rep <- tf_check(T)
  items <- rep$items
  h <- 60L + length(items) * 24L + 12L
  out <- c(.tf_svg_open(460L, h),
           sprintf('  <text x="20" y="28" font-size="15">Checklist %s</text>',
                   .tf_xml(rep$checklist_version)),
           sprintf('  <text x="20" y="46">checklist score %.1f, gate %s</text>',
                   rep$aggregate_score, .tf_xml(rep$gate)))
  for (i in seq_along(items)) {
    it <- items[[i]]
    y <- 60L + (i - 1L) * 24L
    colour <- if (it$status %in% names(.tf_STATUS_COLOUR)) .tf_STATUS_COLOUR[[it$status]] else "#9e9e9e"
    out <- c(out,
      sprintf('  <rect x="20" y="%d" width="16" height="16" rx="3" fill="%s"/>', y, colour),
      sprintf('  <text x="44" y="%d">%s</text>', y + 12L, .tf_xml(it$id)),
      sprintf('  <text x="320" y="%d">%s</text>', y + 12L, .tf_xml(it$status)))
  }
  out <- c(out, "</svg>")
  paste0(paste(out, collapse = "\n"), "\n")
}

.tf_severity_chart <- function(T) {
  rows <- tf_severity(T)
  n <- nrow(rows)
  h <- 40L + max(n, 1L) * 28L + 8L
  labels <- if (n) vapply(as.character(rows$prediction_id),
                          .tf_trunc, character(1), n = 15L, USE.NAMES = FALSE)
            else character(0)
  # Bars start just past the longest row label (estimated at 8 px per character
  # at this font size), so short labels leave no dead gap before the bars, and
  # each value label trails its own bar.
  bar_x <- 20L + (if (n) max(nchar(labels)) else 0L) * 8L + 10L
  width <- bar_x + 250L  # 200 for a full bar, then the gap and the value label
  # The bars rank the form of each claim before any data (API_SPEC section 9),
  # which the title says. At 18 characters it fits the narrowest chart, W = 280.
  out <- c(.tf_svg_open(width, h),
           '  <text x="20" y="26" font-size="15">Pre-data riskiness</text>')
  if (n == 0L) {
    out <- c(out, '  <text x="20" y="54">(no predictions)</text>')
  } else {
    for (i in seq_len(n)) {
      y <- 40L + (i - 1L) * 28L
      sev <- rows$computed_severity[i]
      w <- as.integer(sev * 200 + 0.5 + 1e-6)
      # The rubric's values are tenths, written with one decimal as the dossier
      # writes them.
      out <- c(out,
        sprintf('  <text x="20" y="%d">%s</text>', y + 12L, .tf_xml(labels[i])),
        sprintf('  <rect x="%d" y="%d" width="%d" height="16" rx="2" fill="#4e79a7"/>', bar_x, y, w),
        sprintf('  <text x="%d" y="%d">%.1f</text>', bar_x + w + 5L, y + 12L, sev))
    }
  }
  out <- c(out, "</svg>")
  paste0(paste(out, collapse = "\n"), "\n")
}

#' Render a diagram intermediate representation
#'
#' Produces a deterministic diagram IR string for the requested type: Graphviz
#' DOT for the six digraph views, dagitty syntax for the causal DAG and SVG for
#' the \code{venn}, \code{rigour} and \code{severity} views.
#'
#' The nomological net labels each edge with the proposition's id and relation,
#' as in \code{p1: increases}, so that the propositions a hypothesis derives
#' from can be found on the figure.
#'
#' The causal DAG is read by \pkg{dagitty} and drawn by the apps with Graphviz.
#' It writes a construct id bare only when the id is made of ASCII letters,
#' digits and underscores, does not begin with a digit and is not a DOT keyword.
#' The keywords are \code{node}, \code{edge}, \code{graph}, \code{digraph},
#' \code{subgraph} and \code{strict}, in any case. Any other id is
#' double-quoted, with a double quote inside it escaped by a backslash, so
#' \code{self-efficacy} stays one node, which dagitty would otherwise read as
#' two. The view stops when it would write the id \code{node} or \code{graph},
#' which dagitty refuses even quoted.
#'
#' The pipeline and workflow views give every test outcome a node of its own.
#' The first outcome of a prediction is `result_<id>` (`outcome_<id>` in the
#' workflow) and each later one `result_<id>#<k>` (`outcome_<id>#<k>`), where
#' `<k>` counts the prediction's outcomes in file order, so a failed
#' replication is not merged into an earlier pass. When a prediction has
#' several outcomes, each label also carries the outcome's date. An outcome
#' reads \code{passed} (green) when its \code{passed} is \code{TRUE},
#' \code{failed} (red) when it is \code{FALSE} and \code{no result recorded}
#' (grey) otherwise. The pipeline lists the predictions from the top down in
#' file order. The workflow joins each proposition to the construct it acts on
#' by a dashed edge, so a feedback loop shows.
#'
#' The Venn view wraps each construct name onto lines of at most 18
#' characters, and when the theory has more than three constructs, its title
#' says that only the first three are drawn.
#'
#' The \code{development_roadmap} and \code{rigour} views score the checklist,
#' so they stop, as [tf_check()] does, when a test outcome's \code{passed} is
#' present and not \code{TRUE} or \code{FALSE}, or when a prediction's
#' \code{severity} is not a finite number from 0 to 1.
#'
#' @param theory A theory object (named list).
#' @param type One of \code{"nomological_net"} (default), \code{"provenance"},
#'   \code{"causal_dag"}, \code{"development_roadmap"}, \code{"pipeline"},
#'   \code{"context"} (the theory, its scope and its rivals),
#'   \code{"workflow"} (the building-to-testing pipeline), \code{"venn"}
#'   (the scope overlap of the first three constructs in file order, each
#'   taken as the set of its boundary conditions, as an SVG), \code{"rigour"}
#'   (the checklist as a status grid, as an SVG) or \code{"severity"} (the
#'   claim-form riskiness of each prediction, the \code{computed_severity} of
#'   [tf_severity()], as bars in an SVG).
#' @param engine Deprecated. It has no effect, because the IR does not depend
#'   on a rendering engine. Passing it gives a warning, and it will be removed
#'   in the next minor release.
#' @return A single string ending in a newline: Graphviz DOT for the digraphs,
#'   dagitty syntax for the causal DAG and SVG for the \code{venn},
#'   \code{rigour} and \code{severity} views.
#' @examples
#' theory <- tf_theory("demo-1", "A demonstration theory") |>
#'   tf_add_construct("c_arousal", "Arousal", "Bodily activation.") |>
#'   tf_add_construct("c_threat", "Perceived threat", "Appraised danger.") |>
#'   tf_add_proposition("p1", "c_arousal", "c_threat", "causes")
#' cat(tf_diagram(theory, "nomological_net"))
#' cat(tf_diagram(theory, "causal_dag"))
#' @export
tf_diagram <- function(theory, type = "nomological_net", engine = NULL) {
  if (!is.null(engine)) {
    warning("the 'engine' argument of tf_diagram() has no effect and will be removed ",
            "in the next minor release", call. = FALSE)
  }
  T <- theory
  type <- .tf_plain(type)
  if (identical(type, "nomological_net")) {
    return(.tf_nomological_net(T))
  }
  if (identical(type, "provenance")) {
    return(.tf_provenance(T))
  }
  if (identical(type, "causal_dag")) {
    return(.tf_causal_dag(T))
  }
  if (identical(type, "development_roadmap")) {
    return(.tf_development_roadmap(T))
  }
  if (identical(type, "pipeline")) {
    return(.tf_pipeline(T))
  }
  if (identical(type, "context")) {
    return(.tf_context(T))
  }
  if (identical(type, "workflow")) {
    return(.tf_workflow(T))
  }
  if (identical(type, "venn")) {
    return(.tf_venn(T))
  }
  if (identical(type, "rigour")) {
    return(.tf_rigor(T))
  }
  if (identical(type, "severity")) {
    return(.tf_severity_chart(T))
  }
  stop(sprintf("unknown diagram type %s; expected one of %s",
               .tf_quote_arg(type), paste(.tf_DIAGRAM_TYPES, collapse = ", ")), call. = FALSE)
}
