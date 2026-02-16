## Data availability

⚠ Large data files are not stored directly in this GitHub repository.

They are hosted on Zenodo and can be downloaded here:  
https://doi.org/10.5281/zenodo.18655593

After downloading the archive, extract its contents and place the files in this directory, preserving the original repository structure.

The processing and visualization scripts used to generate these datasets are available on GitHub:  
https://github.com/ksanjivy/swac_global_potential_dataset

# Bathymetric cross-shore profiles

This folder contains bathymetric cross-shore profiles extracted perpendicular to the coastline and used to characterize offshore depth gradients.

## File content

Each text file contains several bathymetric profiles.  
Each profile starts with a header line beginning with the symbol `>` followed by numerical data.

### Header format

Cross profile number -LXXXXXX-YY at LON/LAT az=AZIMUTH

Where:
- `LXXXXXX-YY` is the profile identifier
- `LON` is the coastal longitude (degrees east)
- `LAT` is the coastal latitude (degrees north)
- `AZIMUTH` is the orientation of the profile measured clockwise from north (degrees)

## Numerical data format

Following each header, bathymetric data are provided as five tab-separated columns:

| Column | Description | Unit |
|------|------------|------|
| 1 | Longitude of the profile point | degrees east |
| 2 | Latitude of the profile point | degrees north |
| 3 | Cross-shore distance from the coastline | km |
| 4 | Profile azimuth | degrees |
| 5 | Seabed elevation (negative values indicate depth below sea level) | m |

Each row represents a point along the cross-shore profile, ordered from offshore or onshore toward the coastline.

## Notes

- Positive and negative distance values indicate the relative position along the profile axis, with zero corresponding to the coastal reference point.
- Bathymetric elevation values follow the geophysical convention where negative values represent depth below mean sea level.
- Profiles are provided as individual text-based records to preserve traceability with the original bathymetric extraction process.
