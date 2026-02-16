import cartopy.crs as ccrs
import cartopy.feature as cfeature
from cartopy.mpl.ticker import LongitudeFormatter, LatitudeFormatter, LatitudeLocator
import matplotlib.pyplot as plt
import matplotlib.ticker as mticker
import numpy as np
import pandas as pd
from pathlib import Path
import matplotlib.colors
from mpl_toolkits.axes_grid1 import make_axes_locatable

def column(matrix, i):
    return [row[i] for row in matrix]


BASE_DIR = Path(__file__).resolve().parent
REPO_DIR = BASE_DIR.parent

ISO_DIR = REPO_DIR / "pipeline_length"
MAPS_DIR = REPO_DIR / "maps"

for sub in ["asia", "us", "europe"]:
    (MAPS_DIR / sub).mkdir(parents=True, exist_ok=True)

new_cmap = matplotlib.colors.LinearSegmentedColormap.from_list(
    "b2g", ["green", "chartreuse", "yellow", "orange", "red"]
)

regions = {
    "asia":   {"title": "Asia", "extent": [67, 179, -12, 44]},
    "us":     {"title": "US", "extent": [-134, -36, 3, 44]},
    "europe": {"title": "Europe", "extent": [-14, 45, 34, 60]},
}

for degree in np.arange(5, 15.5, 0.5):
    filename = ISO_DIR / f"pipeline_length_{degree:.1f}.txt"
    if not filename.exists():
        print(f"[WARN] fichier manquant : {filename.name}")
        continue

    data = np.loadtxt(str(filename), delimiter=" ", skiprows=1, dtype=str)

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

    for region_key, region in regions.items():
        fig, ax = plt.subplots(figsize=(20, 10), subplot_kw={"projection": ccrs.PlateCarree()})

        ax.set_extent(region["extent"], crs=ccrs.PlateCarree())
        ax.add_feature(cfeature.LAND, facecolor="grey")
        ax.add_feature(cfeature.OCEAN, facecolor="darkgray")
        ax.coastlines()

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

        ax.set_aspect("auto", adjustable=None)
        ax.set_title(
            f"{region['title']} Map of SWAC Pipeline Length for {degree}°C drawing point",
            size=18,
        )

        sc = ax.scatter(
            clean_lon, clean_lat,
            c=clean_pipe_length,
            transform=ccrs.PlateCarree(),
            s=8,
            cmap=new_cmap,
        )

        divider = make_axes_locatable(ax)
        cax = divider.append_axes("right", size="4.0%", pad=0.08, axes_class=plt.Axes)
        cbar = fig.colorbar(sc, cax=cax)
        cbar.set_label("Pipeline Length (km)", size=14, weight="bold")

        output_file = MAPS_DIR / region_key / f"{region_key}_map_{degree:.1f}.png"
        plt.savefig(output_file, bbox_inches="tight", dpi=300)
        plt.close(fig)
