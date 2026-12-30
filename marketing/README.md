# Launch art

`icon.png`, the two thumbnails and `description.txt` are ready to upload to Roblox.

To redraw them (needs `pip install bpy pillow numpy`, and [Anton](https://github.com/google/fonts/tree/main/ofl/anton) at the path in `ART_FONT`), run from the repo root:

```
lune run tools/export v3
python marketing/render.py store 1920 1080 40 /tmp/art/store.png
python marketing/render.py hotel 1920 1080 40 /tmp/art/hotel.png
python marketing/render.py icon_you 1024 1024 48 /tmp/art/icon_you.png
python marketing/render.py icon_copy 1024 1024 48 /tmp/art/icon_copy.png
python marketing/finish.py /tmp/art marketing
```

The rooms come from the real game file. `shots.py` says where the camera, people and lights go.
