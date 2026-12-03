# Report which causal directions no test of conditional independence can settle

Two causal graphs that imply the same conditional independencies are
Markov equivalent, and no test of conditional independence can tell them
apart (Verma & Pearl, 1990/2022). For an acyclic graph of directed
relations, they are the graphs with the same skeleton and the same
unshielded colliders. An edge is `compelled` when it points the same way
in every graph equivalent to the theory's, and `reversible` when some
equivalent graph reverses it. Telling the direction of a reversible edge
needs an intervention, a temporal order or distributional assumptions,
such as non-Gaussian errors. The function does not know which constructs
a study manipulates, so an edge out of a manipulated construct can be
listed as reversible although the experiment settles its direction. The
same problem in structural equation modelling is that of equivalent
models (MacCallum et al., 1993).

## Usage

``` r
tf_equivalent_models(theory)
```

## Arguments

- theory:

  A theory object.

## Value

A list with `theory_id`, `computed`, `reason`, `constructs`,
`v_structures`, `edges`, `n_compelled` and `n_reversible`. `computed` is
`FALSE`, with `reason` `"feedback_loop"` or `"associations"`, when the
graph has a feedback loop or states an association, since the rule holds
for acyclic graphs of directed relations alone. Each edge, in the order
the theory first states it, is a list of `from`, `to`, `propositions`
and `status`.

## References

Andersson, S. A., Madigan, D., & Perlman, M. D. (1997). A
characterization of Markov equivalence classes for acyclic digraphs.
*The Annals of Statistics*, *25*(2), 505–541.
[doi:10.1214/aos/1031833662](https://doi.org/10.1214/aos/1031833662)

MacCallum, R. C., Wegener, D. T., Uchino, B. N., & Fabrigar, L. R.
(1993). The problem of equivalent models in applications of covariance
structure analysis. *Psychological Bulletin*, *114*(1), 185–199.
[doi:10.1037/0033-2909.114.1.185](https://doi.org/10.1037/0033-2909.114.1.185)

Meek, C. (1995). Causal inference and causal explanation with background
knowledge. In P. Besnard & S. Hanks (Eds.), *Proceedings of the Eleventh
Conference on Uncertainty in Artificial Intelligence* (pp. 403–410).
Morgan Kaufmann.

Verma, T. S., & Pearl, J. (2022). Equivalence and synthesis of causal
models. In H. Geffner, R. Dechter, & J. Y. Halpern (Eds.),
*Probabilistic and causal inference: The works of Judea Pearl* (pp.
221–236). Association for Computing Machinery.
[doi:10.1145/3501714.3501732](https://doi.org/10.1145/3501714.3501732)
(Original work published 1990)

## See also

Other causal reading:
[`tf_discriminate()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_discriminate.md),
[`tf_entailments()`](https://pablobernabeu.github.io/theoryforge/r/reference/tf_entailments.md)

## Examples

``` r
t <- tf_read(tf_example_path("modality-switching.theory.yaml"))
eq <- tf_equivalent_models(t)
vapply(eq$edges, function(e) paste(e$from, "->", e$to, e$status), "")
#> [1] "c_sensorimotor_experience -> c_modality_activation reversible"
#> [2] "c_modality_activation -> c_switch_cost reversible"            
#> [3] "c_modality_activation -> c_conceptual_access compelled"       
#> [4] "c_lexical_familiarity -> c_conceptual_access compelled"       
```
