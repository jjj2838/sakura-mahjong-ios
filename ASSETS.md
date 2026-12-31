# 3x art drop-in

Replace the PNG inside each imageset. Keep the filename. Gameplay images are authored at 3x; the catalog lists only the 3x slot.

| Imageset | File | Pixel size |
| --- | --- | --- |
| AppIcon | AppIcon.png | 1024×1024 |
| bg_home | bg_home.png | 1290×2796 |
| bg_zen_garden | bg_zen_garden.png | 1290×2796 |
| logo_title | logo_title.png | 2318×888 |
| tile_base | tile_base.png | 792×1035 |
| tile_shadow | tile_shadow.png | 792×1035 |
| tile_highlight | tile_highlight.png | 792×1035 |
| tile_face_dots_1 … tile_face_dots_9 | matching .png | 792×1035 |
| tile_face_bamboo_1 … tile_face_bamboo_9 | matching .png | 792×1035 |
| tile_face_char_1 … tile_face_char_9 | matching .png | 792×1035 |
| tile_face_wind_east/south/west/north | matching .png | 792×1035 |
| tile_face_dragon_red/green/white | matching .png | 792×1035 |
| tile_face_flower_plum/orchid/chrysanthemum/bamboo | matching .png | 792×1035 |
| tile_face_season_spring/summer/autumn/winter | matching .png | 792×1035 |
| btn_play | btn_play.png | 866×530 |
| btn_hint, btn_undo, btn_shuffle | matching .png | ~478×492 |
| btn_settings, btn_pause, btn_back | matching .png | ~306×318 |
| hud_pill | hud_pill.png | 1206×348 |
| panel_bg | panel_bg.png | 1827×732 |
| coin_icon | coin_icon.png | 351×345 |
| star_full, star_empty | matching .png | ~530×505 |
| petal_particle, sparkle_particle | matching .png | ~250×270 |

Tile faces are transparent PNGs drawn on the same 792×1035 canvas as `tile_base`. The opaque body is inset 96px, bbox `(96, 96, 696, 939)`. The board stacks `tile_shadow`, `tile_base`, `tile_face_*`, then `tile_highlight`.

`logo_title.png` is rebuilt by `scripts/rebuild_logo.py` so the plaque reads Sakura Mahjong with a Zen Garden subtitle.

`LaunchBackground` is a color set, not a PNG.
