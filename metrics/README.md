# SWAC feasibility metrics

This folder contains aggregated metrics derived from the processed geospatial datasets describing the feasibility of Sea Water Air Conditioning (SWAC) systems.

The metrics are computed from the `pipeline_length_X.X.txt` datasets generated for seawater intake temperatures ranging from 5.0 to 15.0 degC (step 0.5 degC).

---

## Files description

### swac_metrics_summary.csv

This file contains aggregated indicators describing changes in offshore intake distances across seawater intake temperature scenarios.

The file is structured in **temperature blocks**.  
Each block corresponds to one intake temperature and reports metrics for three regions: US, Asia, and Europe.

For each temperature, the following indicators are provided:

- `Coastline point increase rate (%)`  
  Relative increase in the number of feasible coastal points compared to the reference temperature (5.0 degC).

- `Average length reduction (km)`  
  Mean reduction in offshore pipeline length relative to the reference temperature (km).

- `Standard deviation of length reduction (km)`  
  Standard deviation of pipeline length reduction (km).

Structure:

Temperature X.X degC : ; US ; Asia ; Europe  
Coastline point increase rate (%)  
Average length reduction (km)  
Standard deviation of length reduction (km)

---

### swac_coastal_points_summary.csv

This file provides counts of coastal grid points where SWAC intake conditions are met, classified by intake temperature and offshore pipeline length class.

The file is structured in **temperature blocks**.  
Each block corresponds to one intake temperature and reports results for US, Asia, and Europe.

For each temperature, the following pipeline length classes (km) are reported:

- `0_to_2.5`
- `2.5_to_5`
- `5_to_7.5`
- `7.5_to_10`
- `10_to_15`
- `Total`

Structure:

Temperature X.X degC : ; US ; Asia ; Europe  
0_to_2.5  
2.5_to_5  
5_to_7.5  
7.5_to_10  
10_to_15  
Total  

---

## Notes

- The reference temperature for comparison is **5.0 degC**.
- Pipeline lengths are expressed in meters in the raw datasets and converted to kilometers for metric computation.
- Regional extents used for aggregation:
  - US: longitude [-134, -36], latitude [3, 44]
  - Asia: longitude [67, 179], latitude [-12, 44]
  - Europe: longitude [-14, 45], latitude [34, 60]
- CSV files are semicolon-separated (`;`) to ensure compatibility with European spreadsheet settings.
- These files contain aggregated metrics only and do not include spatial coordinates.
