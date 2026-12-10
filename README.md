# AI Exposure & the Labor Market

**Question:** Do occupations with greater potential exposure to large language models pay more, and does the relationship persist when comparing occupations with similar preparation requirements and in the same occupational family?

**[Open the live Shiny dashboard](https://jasonvalade.github.io/ai-labor-market/)** · No sign-in or R installation needed.

Across 744 U.S. occupations, a 10-point higher AI exposure score was associated with **8.9% higher median wages** before adjustment. After accounting for job preparation and occupation family, the estimate fell to **−0.07%** (95% CI: −2.08% to +1.98%). These are associations, not estimates of AI’s effect on wages.

The dashboard lets you compare models, look up occupations by title or SOC code, filter by occupation family and exposure, and download the filtered data.

## Baseline results

National U.S. occupational median wages, May 2025. Each observation is one detailed occupation, not a worker or a job posting. All three models use the same 744 occupations.

| Model | Wage difference associated with +10 points on the exposure score | 95% HC3 confidence interval |
| --- | ---: | ---: |
| Unadjusted | +8.90% | +7.49% to +10.33% |
| Adjusted for O*NET Job Zone | −1.86% | −3.31% to −0.39% |
| Adjusted for Job Zone and occupation family | −0.07% | −2.08% to +1.98% |

The positive raw relationship is not evident in the fully adjusted model. This is descriptive, not a causal estimate. Exposure is about how much tasks might be affected, not how widely employers use AI, whether tasks are automated, or whether AI changes wages. Job Zone combines education, training, and experience and is not a direct measure of workers' education. Occupations are given equal weight; these estimates do not describe the average worker. Confidence intervals address model uncertainty with heteroskedasticity-robust errors, not measurement error in the source series.

![Exposure estimates and confidence intervals](results/model_comparison.png)

## Sensitivity checks: skills and employment weighting

These four models use the same 722 occupations with complete skill ratings and employment data, so changes in estimates do not reflect a change in the sample.

| Model | Weighting | Wage difference per +10 exposure points | 95% HC3 confidence interval |
| --- | --- | ---: | ---: |
| Preparation + occupation family | Equal occupation | +0.51% | −1.53% to +2.60% |
| Preparation + occupation family + skills | Equal occupation | −1.03% | −3.01% to +1.00% |
| Preparation + occupation family | Employment-weighted | +3.41% | +0.49% to +6.41% |
| Preparation + occupation family + skills | Employment-weighted | +1.33% | −1.63% to +4.38% |

Before adding skills, weighting occupations by employment increases the estimate. With skills included, both the equal-weighted and employment-weighted intervals include zero. Employment weighting gives larger occupations more influence; the underlying observations are still occupation-level median wages, not individual wages. See [all seven model results](model_comparison.csv).

## Sources and SQL join

- **Wages:** [BLS May 2025 OEWS national tables](https://www.bls.gov/oes/tables.htm). Use detailed SOC codes and the reported national median annual wage, not hourly wages or industry-specific estimates.
- **Exposure:** [Eloundou, Manning, Mishkin & Rock (Science, 2024)](https://doi.org/10.1126/science.adj0998), [replication repo](https://github.com/openai/GPTs-are-GPTs). Use `human_rating_beta`, a weighted human-annotated task exposure score (E1 + 0.5 × E2), not an unweighted percentage of tasks or a share of jobs lost. Copyright and MIT license for the replication data are included separately.
- **Preparation:** [O*NET 30.0 Job Zones](https://www.onetcenter.org/dictionary/30.0/text/job_zones.html), U.S. Department of Labor, Employment and Training Administration, under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We subset and joined the Job Zone ratings; this project is not endorsed by the source.
- **Skills:** [O*NET 30.0 Skills](https://www.onetcenter.org/dictionary/30.0/text/skills.html), used as occupation-level controls in the sensitivity checks.

`sql/occupation_panel.sql` uses BLS codes as the starting grain and only joins exact O*NET parent codes ending in `.00`. This avoids assigning a BLS wage to several O*NET specializations. It also sacrifices match coverage, so the results only describe occupations that match. Of 830 detailed BLS occupations, 5 lack a numeric annual median and 81 more lack an exact exposure match. The audit applies exclusion reasons in order rather than double-counting. Two-digit SOC prefixes define occupation families; occupation title is not a join key.

## Run the dashboard locally

From the repository root, run in R:

```r
install.packages("shiny") # One-time setup
shiny::runApp(".")
```

The app reads the bundled `occupation_panel.csv` and `model_comparison.csv` at the repository root.

## Reproduce the baseline analysis

The bundle includes the joined analysis table, join audit, source URLs and SHA-256 checksums, and model outputs. Start with the small R script or reproduce the data from public sources with the SQL-based pipeline:

```sh
Rscript models.R
# To rebuild from source and run an independent numerical check:
python -m pip install -r requirements.txt
python build_data.py
python model_check.py
python plot_results.py
```

The base-R and independent Python estimates and intervals were checked to agree within 1e-10. The dependent variable is log median annual wage; report the exact percentage transformation, `100 * (exp(coefficient) - 1)`. The adjusted models use categorical controls. HC3 standard errors use a t interval with residual degrees of freedom.

The project grew out of a course assignment and uses independently downloaded public datasets rather than the original course files.
