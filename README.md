# swac_global_potential_dataset
Global geospatial dataset of deep-ocean isotherm depth and coastal pipeline length for assessing SWAC (Sea Water Air Conditioning) potential across different intake temperatures.

## What this repository contains

This repository provides geospatial datasets describing:

1. The depth of deep-ocean isotherms for multiple intake temperature thresholds.
2. The offshore pipeline length required from coastal points to reach those depths along cross-shore bathymetric profiles.

It also includes supporting climatology, aggregated summary tables, and pre-generated visualization maps.

All datasets are provided in open formats (NetCDF, CSV, TXT, PNG, GIF).  
All processing scripts use relative paths to ensure reproducibility.

---

## Repository structure

```
bathymetric_profile/        Bathymetric cross-shore profiles (TXT)
climatology/                Input climatologies (NetCDF)
maps/                       Pre-generated visualization maps (PNG/GIF)
metrics/                    Aggregated summary tables (CSV)
pipeline_length/            SWAC pipeline length datasets (TXT)
scripts/                    Processing and plotting scripts (MATLAB/Python)
seawater_intake_depth/      Isotherm depth matrices (MATLAB .mat)
README.md
```

---

## Data folders and file contents

### 1) `climatology/`

- `seawater_temperature_climatology_2000_2020.nc`  
  Seawater temperature climatology used to derive isotherm depths.

- `utci_heat_stress_frequency_era5_heat_2022.nc`  
  UTCI heat-stress frequency dataset derived from ERA5-HEAT.

---

### 2) `seawater_intake_depth/`

Contains MATLAB matrices describing the depth (m) of seawater isotherms for intake temperatures from **5.0 to 15.0 degC (0.5 degC step)**.

Files:
- `iso_<T>_matrix.mat`  
  Example: `iso_5.0_matrix.mat`, `iso_12.5_matrix.mat`

Each file contains the matrix `Mat_prof` (depth in meters).

---

### 3) `bathymetric_profile/`

Bathymetric cross-shore profiles used to compute offshore pipeline distances.

Files:
- `bathymetric_profiles_part01.txt` … `bathymetric_profiles_part08.txt`

Profiles are split into multiple parts to keep file sizes manageable.

A folder-specific README describes column structure and formatting.

---

### 4) `pipeline_length/`

Contains SWAC pipeline length values (meters) associated with coastal grid points for each intake temperature.

Files:
- `pipeline_length_<T>.txt`  
  Example: `pipeline_length_5.0.txt`, `pipeline_length_14.5.txt`

Each file contains:
```
longitude latitude pipeline_length
```

Missing or invalid values are represented as `NaN`.

---

### 5) `metrics/`

Aggregated summary tables derived from the pipeline length datasets.

- `swac_coastal_points_summary.csv`  
  Counts of feasible coastal points per region (US, Asia, Europe), grouped by:
  - intake temperature
  - SWAC pipeline-length class

- `swac_metrics_summary.csv`  
  Aggregated indicators per region and intake temperature:
  - Coastline point increase rate (%)
  - Average SWAC length reduction (km)
  - Standard deviation of length reduction (km)

See `metrics/README.md` for column definitions.

---

### 6) `maps/`

Pre-generated visualization outputs.

Subfolders:
- `maps/world/`
- `maps/asia/`
- `maps/europe/`
- `maps/us/`

Each contains:
- `*_map_<T>.png` maps for intake temperatures from 5.0 to 15.0 degC
- `*_map_all.gif` animated overview across drawing temperatures

---

### 7) `scripts/`

Processing and visualization scripts.

MATLAB:
- `compute_seawater_isotherm_depth.m`
- `compute_swac_pipeline_length.m`
- `compute_swac_metrics.m`
- `haversine.m`

Python:
- `plot_world_map.py`
- `plot_zoom_maps.py`
- `generate_all_gifs.py`

Scripts use relative paths and are designed to be executed from within the `scripts/` directory.

---

## Naming conventions

Temperature thresholds are encoded with one decimal place:

- `iso_5.0_matrix.mat`
- `pipeline_length_12.5.txt`
- `world_map_9.5.png`

---

## Formats

- NetCDF (`.nc`) – climatology datasets  
- MAT (`.mat`) – isotherm depth matrices  
- TXT (`.txt`) – bathymetric profiles and pipeline length outputs  
- CSV (`.csv`) – aggregated summary tables  
- PNG/GIF (`.png`, `.gif`) – maps and animations  

## Data availability

⚠ Large data files are not stored directly in this GitHub repository.

They are hosted on Zenodo and can be downloaded here:  
https://doi.org/10.5281/zenodo.18655593

After downloading the archive, extract its contents and place the files in this directory, preserving the original repository structure.

The processing and visualization scripts used to generate these datasets are available on GitHub:  
https://github.com/ksanjivy/swac_global_potential_dataset

---

## Citation

If you use this dataset, please cite the associated article:

Sanjivy, K., Hopuare, M., Jamelot, A., Ferrucci, F., Marc, O., Lucas, F.,  
*Exploring global accessibility of deep ocean water for sea water air conditioning (SWAC) process: Identifying feasibility areas depending on temperature source*,  
Sustainable Energy Technologies and Assessments 61 (2024) 103601.  
https://doi.org/10.1016/j.seta.2023.103601

---

## License

This dataset is distributed under the Creative Commons Attribution 4.0 International License (CC BY 4.0).

You are free to share and adapt the material for any purpose, including commercial use, provided appropriate credit is given to the authors.

Full license text: https://creativecommons.org/licenses/by/4.0/
