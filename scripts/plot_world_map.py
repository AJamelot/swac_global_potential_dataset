import cartopy.crs as ccrs
import cartopy.feature as cfeature
from cartopy.mpl.ticker import LongitudeFormatter, LatitudeFormatter, LatitudeLocator
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import numpy as np
import pandas as pd
from matplotlib.lines import Line2D
from matplotlib.colors import ListedColormap
from netCDF4 import Dataset as netcdf_dataset
from pathlib import Path

def column(matrix, i):
    return [row[i] for row in matrix]

BASE_DIR = Path(__file__).resolve().parent  
REPO_DIR = BASE_DIR.parent                  

UTCI_NC = REPO_DIR / "climatology" / "utci_heat_stress_frequency_era5_heat_2022.nc"

ISO_DIR = REPO_DIR / "pipeline_length"
OUTPUT_DIR = REPO_DIR / "maps" / "world"

OUTPUT_DIR.mkdir(parents=True, exist_ok=True)

# =========================
# Data (climatology)
# =========================

dataset = netcdf_dataset(str(UTCI_NC))
utci_b = dataset.variables["utci"][0, :, :]
lats_b = dataset.variables["lat"][:]
lons = dataset.variables["lon"][:]

add_lats = np.arange(-60, -90, -0.25)
add_utci = np.zeros((120, 1440))

lats = np.concatenate((lats_b, add_lats), axis=0)
utci = np.concatenate((utci_b, add_utci), axis=0)

bleu = "#4169e1"
vert = "#7bff7b"
jaune = "#efe52f"
orange = "#ff8c00"
rouge = "#800000"
colorbar_points = ListedColormap([bleu, vert, jaune, orange, rouge, rouge])


# =========================
# Map
# =========================

for degree in np.arange(5, 15.5, 0.5):
    filename = ISO_DIR / f"pipeline_length_{degree:.1f}.txt"
    data = np.loadtxt(str(filename), delimiter=" ", skiprows=1, dtype=str)

    # Clean
    lon = np.genfromtxt(np.array(column(data, 0)))
    lat = np.genfromtxt(np.array(column(data, 1)))
    pipe_length = np.genfromtxt(np.array(column(data, 2)))

    pipe_length[pipe_length < 2] = np.nan
    np_data = np.column_stack((lon, lat, pipe_length))

    indexList = [np.any(i) for i in np.isnan(np_data)]
    clean_data = np.delete(np_data, indexList, axis=0)

    a = pd.DataFrame(clean_data)
    clean_data = a.sort_values(2, ascending=False).to_numpy()

    clean_lon = np.array(column(clean_data, 0), dtype=float)
    clean_lat = np.array(column(clean_data, 1), dtype=float)
    clean_pipe_length = np.array(column(clean_data, 2), dtype=float) / 1000

    fig, ax = plt.subplots(figsize=(20, 10), subplot_kw={"projection": ccrs.PlateCarree()})

    ax.set_extent([-180, 180, -90, 90], crs=ccrs.PlateCarree())
    ax.add_feature(cfeature.LAND)
    ax.add_feature(cfeature.LAKES)
    ax.add_feature(cfeature.RIVERS)
    ax.coastlines()

    # Map ticks
    gl = ax.gridlines(
        crs=ccrs.PlateCarree(),
        draw_labels=True,
        linewidth=2,
        color="gray",
        alpha=0.5,
        linestyle="--",
    )
    gl.top_labels = False
    gl.left_labels = True
    gl.right_labels = True
    gl.xlines = False
    gl.xlocator = mticker.FixedLocator([-180, -45, 0, 45, 180])
    gl.ylocator = LatitudeLocator()
    gl.xformatter = LongitudeFormatter()
    gl.yformatter = LatitudeFormatter()
    gl.xlabel_style = {"size": 15, "color": "gray"}
    gl.xlabel_style = {"color": "red", "weight": "bold"}

    # Plot
    ax.set_aspect("auto", adjustable=None)
    ax.set_title(
        f"World Map of SWAC Pipeline Length for {degree}°C drawing point",
        size=18,
    )

    im = ax.contourf(
        lons, lats, utci,
        alpha=0.5,
        transform=ccrs.PlateCarree(),
        cmap="RdYlBu_r",
        levels=10,
    )
    levels_ticks = np.linspace(0, 100, 11)
    cbar = plt.colorbar(im, ax=ax, ticks=levels_ticks)
    cbar.ax.set_yticklabels([f"{int(level)}" for level in levels_ticks])
    cbar.set_label("Heat Stress Rate (%)", size=14, weight="bold")

    ax.scatter(
        clean_lon, clean_lat,
        c=clean_pipe_length,
        transform=ccrs.PlateCarree(),
        s=8,
        cmap=colorbar_points,
    )

    blue_circle = Line2D([], [], linewidth=0, color=bleu, marker="o", markersize=8, label="0 - 2.5 km")
    green_circle = Line2D([], [], linewidth=0, color=vert, marker="o", markersize=8, label="2.5 - 5 km")
    yellow_circle = Line2D([], [], linewidth=0, color=jaune, marker="o", markersize=8, label="5 - 7.5 km")
    orange_circle = Line2D([], [], linewidth=0, color=orange, marker="o", markersize=8, label="7.5 - 10 km")
    red_circle = Line2D([], [], linewidth=0, color=rouge, marker="o", markersize=8, label="10 - 15 km")

    ax.legend(
        handles=[blue_circle, green_circle, yellow_circle, orange_circle, red_circle],
        loc="lower left",
        framealpha=1,
        prop={"size": 14},
        title="Pipeline length",
    )

    output_file = OUTPUT_DIR / f"world_map_{degree:.1f}.png"
    plt.savefig(output_file, bbox_inches="tight", dpi=300)
    plt.close(fig)
