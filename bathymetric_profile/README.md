# Bathymetric cross-shore profiles


This tool is using BASH script so can be run on any Linux OS.

-----------------------------------------------------------------------
## Requirements

* GMT 6+
* Linux Operating System ( should have the system tool awk already installed)
* GEBCO dataset downloaded from [https://www.gebco.net/data-products/gridded-bathymetry-data](here)


-----------------------------------------------------------------------
## Usage

Check available options

```
./extractProfiles.bash --help
```

```
 GMT 6.4.0 is available
 GNU Awk 5.1.0, API: 3.0 (GNU MPFR 4.1.0-p9, GNU MP 6.2.0) is available
-------------------------
Usage: ./extractProfiles.bash [options]

Options:
  --year       <YEAR/INTEGER> ... Year to process [default 2026)
  --outputdir  <FILE> ........... Output dir path [default ./output]
  --gebcodir   <DIR> ............ GEBCO root directory path ( where GEBCO_<YEAR>.nc have been saved) 
                                  [default /home/jamelot/Documents/GEBCO/GEBCO_2026]
  --gebco      <FILE> ........... GEBCO file directly to use [default: /home/jamelot/Documents/GEBCO/GEBCO_2026/GEBCO_2026.nc] 
  --domain     <minLON/maxLON/minLAT/maxLAT> Extraction zone [default: -180/180/-40/40]
  --proflength <INTEGER> ........ Total profile length in KM to extract  [default 30]
  --profres    <INTEGER/FLOAT> .. Profile sampling in KM to extract depth from GEBCO  [default and min 0.3]
  --coaststep  <INTEGER> ........ Distance step in KM along coast to extract profiles [default 20]
  --mindepth   <INTEGER> ........ Depth are negative values, so give the minimal requested depth you 
                                  want to select relevant cross profiles. [default: -950 m]

  -h, --help   .................. Show this help message

Example:

  Extract orthogonal bathymetry/topography profile every 10 km along coastline, 
  each profile has a total length of 20km meaning 10 km towards ocean and 10 km towards land.
  Also each profiles will be extracted with the default spatial resolution of 0.3 meters

  ./extractProfiles.bash --year 2024 --gebco /data/GEBCO/GEBCO_2024.nc --domain -180/180/-60/60  --proflength 20 --coaststep 10 

--------------------------

```

-----------------------------------------------------------------------
## Processing

Coastline is extracted from GMT6 database in order to avoid any bias from input GEBCO dataset and also in order to compare the dataset.

User can define the distance between each profile along the coastline to be extracted.

Be aware that it can generate huge file size, as an example
- Domain of interest = -180/180/-40/40
- Profile length = 30 km with a dx = 300 m
- Profile extrated every 20 km along coast

This will generate a *203M* ascii file containing all profiles.

Below an example of stdout running the program.
```
 GMT 6.4.0 is available
 awk GNU Awk 5.1.0, API: 3.0 (GNU MPFR 4.1.0-p9, GNU MP 6.2.0) is available
----------------------------------------------
 STEP 1. -- COASTLINE EXTRACTION           ...
----------------------------------------------
 + Generate an ocean mask from GMT (high resolution level) ocean = 0 / others = 1
 + Extract the coarser coastline (from a 0.01 deg resolution) by checking contour 1
 + Resample the coastline point to every  km
 * Coastline constructed for domain : -180/180/-40/40
coastline_20km.xy: N = 47836	<-179.995/179.995>	<-39.995/39.995>	<1/1>
----------------------------------------------
 STEP 2. -- DEPTH/TOPO PROFILE EXTRACTION  ...
----------------------------------------------
 + Extracting all the orthogonal depth profile on each contour points...
 + Extraction finished.
----------------------------------------------
 STEP 3. -- DEPTH/TOPO PROFILE ANALYSIS    ...
----------------------------------------------
 Analysis of ./output/profilesGEBCO2026_res0.3km_length30km_every20km.txt ...
 + Total number of profiles : 47836
 + Number of points per profiles : 101/51
 Total Profiles Available: 47836
    *  Rejected profiles: 22763 (47.59%)
    * WITH SWAC capacity: 3874 (8.10%/all) -> (15.45%)
    *   NO SWAC capacity: 21199 (44.32%/all) -> (84.55%)

----------------------------------------------
 STEP 4. -- PLOT RESULTS ...
----------------------------------------------
gnuplot 5.4 patchlevel 3 is available
 Begin to plot ....
 Convert PS file to ./output/SWAC_availability_GEBCO2026.png ...
```

-----------------------------------------------------------------------
## Example of quick analysis

We check by using a user defined minimal depth (see --mindepth -950) if the profile reach at least a depth <= $mindepth (-950 m as default).
If non , we consider a no availbility of implementation, below an example of this quick and rough analysis :


```
----------------------------------------------
 STEP 3. -- DEPTH/TOPO PROFILE ANALYSIS    ...
----------------------------------------------
 Analysis of ./output/profilesGEBCO2026_res0.3km_length30km_every20km.txt ...
 + Total number of profiles : 47836
 + Number of points per profiles : 101/51
 Total Profiles Available: 47836
    *  Rejected profiles: 22763 (47.59%)
    * WITH SWAC capacity: 3874 (8.10%/all) -> (15.45%)
    *   NO SWAC capacity: 21199 (44.32%/all) -> (84.55%)
```
Rejected profiles are the ones with an issue in the length or values, as you can see in this configuration 47.59 % of the cross profiles have been rejected. This value will decrease if you are using a higher coastline resolution with cross profiles extracted every 10 km or les, See below another example for comparison :

```
$> ./extractProfiles.bash --year 2026 --coaststep 1 --outputdir europe --domain -15/43/30/60
 GMT 6.4.0 is available
 GNU Awk 5.1.0, API: 3.0 (GNU MPFR 4.1.0-p9, GNU MP 6.2.0) is available
----------------------------------------------
 STEP 1. -- COASTLINE EXTRACTION           ...
----------------------------------------------
 *** File coastline_1km.xy already generated, skipping this step. ***
coastline_1km.xy: N = 110378	<-13.695/41.7830436692>	<30.005/59.9950000392>	<1/1>
----------------------------------------------
 STEP 2. -- DEPTH/TOPO PROFILE EXTRACTION  ...
----------------------------------------------
 *** Depth & Topo profiles haven been already generated ***
 Check the file europe/profilesGEBCO2026_res0.3km_length30km_every1km.txt
----------------------------------------------
 STEP 3. -- DEPTH/TOPO PROFILE ANALYSIS    ...
----------------------------------------------
 Analysis of europe/profilesGEBCO2026_res0.3km_length30km_every1km.txt ...
 + Total number of profiles : 110378
 + Number of points per profiles : 101/51
 *** Quick SWAC Analysis for Deep Depth profiles and selection done ***
 Total Profiles Available: 110378
    *  Rejected profiles: 543 (0.49%)
    * WITH SWAC capacity: 5989 (5.43%/all) -> (5.45%)
    *   NO SWAC capacity: 103846 (94.08%/all) -> (94.55%)

----------------------------------------------
 STEP 4. -- PLOT RESULTS ...
----------------------------------------------
gnuplot 5.4 patchlevel 3 is available
 Begin to plot ....
 Convert PS file to europe/SWAC_availability_GEBCO2026.png ...
```

-----------------------------------------------------------------------
## Output files description

Below an example for output files after running the example below

```
./extractProfiles.bash --year 2026 --coaststep 20 --proflength 30 --gebco /data/GEBCO_2026.nc --outputdir world
```
```
$> ls -C1 world/
profilesGEBCO2026_res0.3km_length30km_every20km.txt ...................# All raw profiles extracted from GEBCO.
SWAC_Deep-950mProfiles_GEBCO2026_res0.3km_length30km_every20km.txt ....# Only the profiles with a SWAC capability based on a
                                                                       # quick test if along the profile a minimal depth (default -950m)
								       # is reachable.
SWAC_analyis_GEBCO2026_res0.3km_length30km_every20km.txt ..............# A 3 columns files that contains LON, LAT, SWACC-APABILITY.
SWAC_availability_GEBCO2026.png                          ..............# A simple map of the quick analysis results.
```


-----------------------------------------------------------------------
## Pre-computed Data availability

⚠ Large data files are not stored directly in this GitHub repository.

They are hosted on Zenodo and can be downloaded here:  
https://doi.org/10.5281/zenodo.18655593

After downloading the archive, extract its contents and place the files in this directory, preserving the original repository structure.

The processing and visualization scripts used to generate these datasets are available on GitHub:  
https://github.com/ksanjivy/swac_global_potential_dataset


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
