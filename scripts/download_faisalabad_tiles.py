#!/usr/bin/env python3
"""
Download OpenStreetMap raster tiles for Faisalabad to use as bundled offline tiles.

Output folder structure matches flutter_map asset tile template:
assets/offline_tiles/faisalabad/{z}/{x}/{y}.png

Usage:
  python scripts/download_faisalabad_tiles.py --min-zoom 11 --max-zoom 15
"""

from __future__ import annotations

import argparse
import math
import pathlib
import time
import urllib.error
import urllib.request


USER_AGENT = "DisasterSOSOfflineTileBuilder/1.0 (+local build script)"
BASE_URL = "https://tile.openstreetmap.org/{z}/{x}/{y}.png"

# Faisalabad bounds (rough city coverage)
MIN_LAT = 31.31
MAX_LAT = 31.58
MIN_LON = 72.98
MAX_LON = 73.26


def lon_to_tile_x(lon: float, zoom: int) -> int:
    n = 2 ** zoom
    return int((lon + 180.0) / 360.0 * n)


def lat_to_tile_y(lat: float, zoom: int) -> int:
    n = 2 ** zoom
    lat_rad = math.radians(lat)
    y = (1.0 - math.log(math.tan(lat_rad) + (1 / math.cos(lat_rad))) / math.pi) / 2.0 * n
    return int(y)


def download_tile(z: int, x: int, y: int, out_path: pathlib.Path, delay_ms: int) -> bool:
    out_path.parent.mkdir(parents=True, exist_ok=True)
    if out_path.exists():
        return True

    url = BASE_URL.format(z=z, x=x, y=y)
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    try:
        with urllib.request.urlopen(req, timeout=15) as response:
            if response.status != 200:
                return False
            out_path.write_bytes(response.read())
        time.sleep(delay_ms / 1000.0)
        return True
    except (urllib.error.URLError, TimeoutError, OSError):
        return False


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--min-zoom", type=int, default=11)
    parser.add_argument("--max-zoom", type=int, default=15)
    parser.add_argument("--delay-ms", type=int, default=120)
    parser.add_argument(
        "--output-dir",
        type=str,
        default="assets/offline_tiles/faisalabad",
    )
    args = parser.parse_args()

    output_root = pathlib.Path(args.output_dir)
    total = 0
    ok = 0

    for z in range(args.min_zoom, args.max_zoom + 1):
        x_min = lon_to_tile_x(MIN_LON, z)
        x_max = lon_to_tile_x(MAX_LON, z)
        y_min = lat_to_tile_y(MAX_LAT, z)
        y_max = lat_to_tile_y(MIN_LAT, z)

        for x in range(min(x_min, x_max), max(x_min, x_max) + 1):
            for y in range(min(y_min, y_max), max(y_min, y_max) + 1):
                total += 1
                tile_path = output_root / str(z) / str(x) / f"{y}.png"
                if download_tile(z, x, y, tile_path, args.delay_ms):
                    ok += 1

    print(f"Downloaded {ok}/{total} tiles into {output_root}")
    print("Now run: flutter pub get")


if __name__ == "__main__":
    main()
