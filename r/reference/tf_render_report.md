# Write a Quarto report for a theory

Writes a standalone Quarto report to `path` (forced to a `.qmd` suffix):
a YAML header followed by the deterministic `tf_dossier(theory)` body.
Returns the written path. When `render = TRUE`, invokes `quarto render`,
which requires a Quarto installation, and stops if that render fails.
Quarto is given the absolute path of the report, so that a path
beginning with `-` is not read as an option. It stops before writing
anything when `to` is not a format name or a writer, when
[`tf_check()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_check.md)
refuses the theory or when the dossier holds an encoded shortcode.

## Usage

``` r
tf_render_report(theory, path, title = NULL, render = FALSE, to = "html")
```

## Arguments

- theory:

  A theory object (named list), such as one from
  [`tf_read()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_read.md).

- path:

  Destination path. A file name that does not end in `.qmd` (in any
  letter case) loses everything from its last dot, unless the name
  begins with that dot, and gains `.qmd`. So `report.md` is written as
  `report.qmd`, `report` and `.hidden` gain the suffix and `a.tar.gz`
  becomes `a.tar.qmd`.

- title:

  Optional report title. It defaults to
  `"theoryforge dossier: <title-or-id>"`, also when `NULL`, `NA` or
  empty, with the theory's title or id written on one line and escaped
  as the body is, and with Quarto's shortcode delimiters in their
  escaped forms `{{{<` and `>}}}`. It is written as a YAML double-quoted
  scalar with backslashes, double quotes and control characters escaped,
  so a YAML parser reads back exactly the string passed. A title passed
  by the caller is the caller's Markdown and is not escaped otherwise,
  so raw TeX such as `\emph{}` is dropped from HTML output. Mathematics
  such as `$\alpha$` is written by the plain method of Pandoc in the
  HTML formats, as the Greek letter in italics, since the report loads
  no MathJax. `hugo-md` and `docusaurus-md` copy the title into the
  front matter of the page as written, so the default title shows its
  escaping backslashes there. Pass `title` for those formats.

- render:

  When `TRUE`, run `quarto render` on the written file and stop if it
  exits non-zero.

- to:

  Quarto output format (default `"html"`). It must be a format name or
  the path of a custom writer: a letter or digit followed by letters,
  digits, `_`, `.`, `+`, `/` and `-`, as in `"pdf"`,
  `"gfm+tex_math_dollars"` or `"writers/plain.lua"`. Render a theory
  from someone else to `html`, `revealjs`, `dashboard`, `pdf`, `typst`,
  `docx`, `odt`, `pptx` or `epub`: the writers of other markup languages
  write its text back with few escapes or none (see Details).

## Value

The path of the written `.qmd` file.

## Details

The report is written so that the theory's text, which may come from
someone else, reaches Quarto as text. The measures are these, and they
were checked against Quarto 1.11 in the html, revealjs and dashboard
formats, with the reports opened in a browser that loaded their scripts
and clicked their links. The header gives `title` and `format`, then
`engine: markdown`, so that Quarto runs no code chunk,
`ojs-engine: false`, so that it compiles no OJS,
`html-math-method: plain`, so that it loads no MathJax, which revealjs
otherwise runs over the text of every slide, where `\href` makes a link
of any address and `\style` sets any CSS,
`from: markdown-raw_html-raw_attribute-raw_tex`, so that it passes on no
raw HTML, raw attribute or raw TeX, and `menu` with an empty
`title-selector`, so that the slide menu of revealjs takes each title
from the text of the slide, which it escapes, rather than writing a
heading's text back as HTML. In the body, every ASCII punctuation
character of the dossier's text but the quotation marks gains a
backslash and a backtick becomes `&#96;`, so that no code chunk, inline
code, shortcode, link, span or tag opens from the theory's text. Typed
`--` and `...` therefore show as typed in the HTML formats, while the
`typst` writer of Pandoc still sets `...` as an ellipsis and `-?` as a
soft hyphen. The marker of each heading and list item, the underscores
of a line in italics and the checklist table are kept. The level-1
heading, the dossier's title, gains the fixed identifier
`{#theoryforge-dossier}`, so that Quarto's scripts never read one made
from the theory's title, and the anchor of every other heading follows
its typed text. An implied conditional independence keeps its code span
when it holds only letters, digits, `_`, `|`, `,`, `.` and spaces, does
not begin with `r` and a space and does not hold `ojs_define`, and is
written without it otherwise. Quarto encodes a shortcode as a UUID
followed by `;<hex>;` and, once the document is parsed and its escapes
removed, decodes such a run in the body, so a dossier that holds one, a
UUID followed by a semicolon, hexadecimal digits and a semicolon, is
refused. The theory's title and id are both in the dossier.

These measures make Quarto and Pandoc read the theory's text as text,
and they stop there. The writers of other markup languages
(`docusaurus-md`, `hugo-md`, `org`, `rst`, `textile`, `mediawiki`,
`dokuwiki`, `zimwiki`, `xwiki`, `jira` and `markua`) write the text back
with few escapes or none, so the program that reads such a report can
run what the theory holds. Render a theory from someone else to `html`,
`revealjs`, `dashboard`, `pdf`, `typst`, `docx`, `odt`, `pptx` or
`epub`. Quarto also reads `_quarto.yml`, `_metadata.yml`, `_brand.yml`
and `_extensions` in the report's folder and in every folder above it,
and runs the scripts and filters they name, which the header cannot turn
off. Write the report of someone else's theory into a folder of your
own.

## Examples

``` r
theory <- tf_theory("demo-1", "A demonstration theory") |>
  tf_add_construct("c_arousal", "Arousal", "Bodily activation.")
path <- tempfile(fileext = ".qmd")
tf_render_report(theory, path)
#> [1] "/tmp/RtmpkQmS3D/file1ed12dbd2af6.qmd"
```
