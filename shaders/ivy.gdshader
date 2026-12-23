shader_type spatial;
render_mode diffuse_burley;
// Ivy that hangs: every strand swings by itself (scripts/props/ivy_life.gd), and every leaf flutters. The rest is the building shader's.
#define STRANDS 56
#define KNOTS 224
#include "res://shaders/building.gdshaderinc"
