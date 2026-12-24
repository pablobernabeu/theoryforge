# About

## Citing theoryforge

If you use the R package in your work, please cite it:

Bernabeu, P. (2026). *theoryforge: Systematic theory development* (R
package version 0.8.0). Comprehensive R Archive Network (CRAN).
<https://doi.org/10.32614/CRAN.package.theoryforge>

```
@Manual{theoryforge,
  title = {{theoryforge}: Systematic theory development},
  author = {Pablo Bernabeu},
  year = {2026},
  publisher = {Comprehensive R Archive Network (CRAN)},
  note = {R package version 0.8.0},
  doi = {10.32614/CRAN.package.theoryforge},
  url = {https://CRAN.R-project.org/package=theoryforge},
}
```

Copy BibTeX [Download
.bib](data:application/x-bibtex;charset=utf-8,%40Manual%7Btheoryforge%2C%0A%20%20title%20%3D%20%7B%7Btheoryforge%7D%3A%20Systematic%20theory%20development%7D%2C%0A%20%20author%20%3D%20%7BPablo%20Bernabeu%7D%2C%0A%20%20year%20%3D%20%7B2026%7D%2C%0A%20%20publisher%20%3D%20%7BComprehensive%20R%20Archive%20Network%20%28CRAN%29%7D%2C%0A%20%20note%20%3D%20%7BR%20package%20version%200.8.0%7D%2C%0A%20%20doi%20%3D%20%7B10.32614%2FCRAN.package.theoryforge%7D%2C%0A%20%20url%20%3D%20%7Bhttps%3A%2F%2FCRAN.R-project.org%2Fpackage%3Dtheoryforge%7D%2C%0A%7D)

In R, `citation("theoryforge")` gives the same entry with its key left
empty. The package installs from CRAN with
`install.packages("theoryforge")`, and the development version with
`remotes::install_github("pablobernabeu/theoryforge", subdir = "r/theoryforge")`.

## The developer

theoryforge is developed and maintained by [Pablo
Bernabeu](https://pablobernabeu.github.io), a researcher in the
Department of Education at the University of Oxford. His work spans
cognitive psychology and neuroscience, linguistics, education and
digital technologies, and research methods and open science. He has
hands-on experience in behavioural and EEG experiments, corpus analysis,
computational modelling and statistics. He develops open, reproducible
research software in R and Python, and is a Fellow of the Software
Sustainability Institute. His [ORCID
record](https://orcid.org/0000-0003-1083-2460) lists his other work.

This R package has a twin written in Python, documented on the
[theoryforge (Python)
site](https://pablobernabeu.github.io/theoryforge/python/). Both
implement one
[specification](https://github.com/pablobernabeu/theoryforge/blob/main/API_SPEC.md)
and are tested against the same expected outputs, apart from the
functions that call a network service, an embedding model or a renderer.

## Licence

theoryforge is released under the MIT licence, which allows use,
modification and redistribution provided that the copyright and licence
notices are kept. The full text is on this site’s [licence
page](https://pablobernabeu.github.io/theoryforge/r/LICENSE.md).

## Versions and archiving

CRAN assigned the package the DOI
<https://doi.org/10.32614/CRAN.package.theoryforge> on publication. It
names the R package across all its versions, so the version in the
citation identifies the release used. Releases of the repository, which
also holds the Python twin, are tagged on
[GitHub](https://github.com/pablobernabeu/theoryforge/releases) and
archived on Zenodo, which gives each release a DOI of its own. The
concept DOI, <https://doi.org/10.5281/zenodo.21229964>, resolves to the
latest archived release. The
[changelog](https://pablobernabeu.github.io/theoryforge/r/news/index.md)
records what changed in each release.

## Contributing and support

Bugs and feature requests can be reported on the [GitHub issues
page](https://github.com/pablobernabeu/theoryforge/issues), and the
[contributing
guide](https://pablobernabeu.github.io/theoryforge/r/CONTRIBUTING.md)
explains how to set up a development environment and propose a change.
The OSF deposit adapter takes a personal access token, so never paste
that token, or any other secret, into an issue. Replace it with a
placeholder.
