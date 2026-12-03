-- Population: May 2025 BLS national detailed occupations.
-- Only exact O*NET parent records (.00). Do not average children or replicate wages.
SELECT w.soc_code, w.occupation, substr(w.soc_code, 1, 2) AS family_code,
       w.employment, w.median_annual_wage, e.exposure_beta, z.job_zone,
       CASE
           WHEN w.median_annual_wage IS NULL THEN 'no_numeric_annual_median'
           WHEN e.exposure_beta IS NULL THEN 'no_exact_exposure'
           WHEN z.job_zone IS NULL THEN 'no_exact_job_zone'
           ELSE 'eligible'
       END AS analysis_status
FROM wages AS w
LEFT JOIN exposure AS e ON e.onet_soc = w.soc_code || '.00'
LEFT JOIN job_zones AS z ON z.onet_soc = w.soc_code || '.00'
ORDER BY w.soc_code;
