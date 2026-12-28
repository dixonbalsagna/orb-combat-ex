// The water's corners on the tile ground read off the card, bit by bit (RenderGroundRead): water_tile.gdshader's own vertex stage, its answer written out as pixels. Never in play.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;

#define TILE_GROUND
#define RIM_READ
#include "res://render/shaders/water.gdshaderinc"
