Offline tile bundles are stored here for mobile-first map fallback.

Expected structure:

assets/offline_tiles/faisalabad/{z}/{x}/{y}.png

Generate Faisalabad tiles:

python scripts/download_faisalabad_tiles.py --min-zoom 11 --max-zoom 15

Then refresh Flutter assets:

flutter pub get

Notes:
- This offline bundle is used automatically on mobile when internet is unavailable.
- Web fallback continues using online OSM + browser cache.
