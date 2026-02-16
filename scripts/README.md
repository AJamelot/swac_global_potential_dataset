# Scripts overview

This folder contains all processing and visualization scripts used to generate the SWAC potential dataset and maps.

## Workflow overview

The recommended execution order is:

1. **compute_seawater_isotherm_depth.m**  
   → Generates isotherm depth matrices from climatology NetCDF data  
   → Output: `/seawater_intake_depth/iso_X.X_matrix.mat`

2. **compute_swac_pipeline_length.m**  
   → Associates coastline bathymetric profiles with GLORYS isotherm depths  
   → Computes offshore pipeline length  
   → Output: `/pipeline_length/pipeline_length_X.X.txt`

3. **compute_swac_metrics.m**  
   → Aggregates regional metrics (US, Asia, Europe)  
   → Output:  
      `/metrics/swac_metrics_summary.csv`  
      `/metrics/swac_coastal_points_summary.csv`

4. **plot_world_map.py**  
   → Generates global SWAC feasibility maps

5. **plot_zoom_maps.py**  
   → Generates regional zoom maps (US / Asia / Europe)

6. **generate_all_gifs.py**  
   → Creates animated GIFs from the generated PNG maps  
   → Processes all subfolders in `/maps/` (`world`, `us`, `asia`, `europe`)  
   → Output:  
      `/maps/world/world_map_all.gif`  
      `/maps/us/us_map_all.gif`  
      `/maps/asia/asia_map_all.gif`  
      `/maps/europe/europe_map_all.gif`

7. **haversine.m**  
   → Computes great-circle distance between two geographic points  
   → Used internally by `compute_swac_pipeline_length.m`  
   → Required for coastline-to-grid distance calculations

---

## Notes

- All scripts use relative paths based on the repository structure.
- Scripts are designed to be executed from within the `scripts/` directory.
- `haversine.m` must remain in the same directory as the main MATLAB scripts.
- MATLAB scripts require the Statistics Toolbox (for `pdist2`).
- Python scripts require: `numpy`, `pandas`, `matplotlib`, `cartopy`, `netCDF4`, `pillow` (PIL).
