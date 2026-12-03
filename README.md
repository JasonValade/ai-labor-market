# AI Exposure & the Labor Market

**Question:** Do occupations with greater potential exposure to large language models pay more, and does the relationship persist when comparing occupations with similar preparation requirements and in the same occupational family?

## First result

National U.S. occupational median wages, May 2025. Each observation is one detailed occupation, not a worker or a job posting. All three models use the same 744 occupations.

| Model | Wage difference associated with +10 points on the exposure score | 95% HC3 confidence interval |
| --- | ---: | ---: |
| Unadjusted | +8.90% | +7.49% to +10.33% |
| Adjusted for O*NET Job Zone | −1.86% | −3.31% to −0.39% |
| Adjusted for Job Zone and occupation family | −0.07% | −2.08% to +1.98% |

The positive raw relationship is not evident in the fully adjusted model. This is descriptive, not a causal estimate. Exposure is about how much tasks might be affected, not how widely employers use AI, whether tasks are automated, or whether AI changes wages. Job Zone combines education, training, and experience and is not a direct measure of workers' education. Occupations are given equal weight; these estimates do not describe the average worker. Confidence intervals address model uncertainty with heteroskedasticity-robust errors, not measurement error in the source series.

![Exposure estimates and confidence intervals](results/model_comparison.png)

## Sources and SQL join

- **Wages:** [BLS May 2025 OEWS national tables](https://www.bls.gov/oes/tables.htm). Use detailed SOC codes and the reported national median annual wage, not hourly wages or industry-specific estimates.
- **Exposure:** [Eloundou, Manning, Mishkin & Rock (Science, 2024)](https://doi.org/10.1126/science.adj0998), [replication repo](https://github.com/openai/GPTs-are-GPTs). Use `human_rating_beta`, a weighted human-annotated task exposure score (E1 + 0.5 × E2), not an unweighted percentage of tasks or a share of jobs lost. Copyright and MIT license for the replication data are included separately.
- **Preparation:** [O*NET 30.0 Job Zones](https://www.onetcenter.org/dictionary/30.0/text/job_zones.html), U.S. Department of Labor, Employment and Training Administration, under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). We subset and joined the Job Zone ratings; this project is not endorsed by the source.

`sql/occupation_panel.sql` uses BLS codes as the starting grain and only joins exact O*NET parent codes ending in `.00`. This avoids assigning a BLS wage to several O*NET specializations. It also sacrifices match coverage, so the results only describe occupations that match. Of 830 detailed BLS occupations, 5 lack a numeric annual median and 81 more lack an exact exposure match. The audit applies exclusion reasons in order rather than double-counting. Two-digit SOC prefixes define occupation families; occupation title is not a join key.

## Reproduce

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

**Next:** Add carefully chosen skill requirements (which may overlap conceptually with the exposure measure), run an employment-weighted sensitivity check, and use the validated table in a Shiny explorer. The course assignment is the starting idea; this bundle uses independently downloaded public datasets, not the original course files.
