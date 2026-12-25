shader_type spatial;
render_mode diffuse_lambert, specular_disabled, cull_disabled;
// Trees, bushes and grass. Apart from plant.gdshader because cutting holes
// keeps a phone from skipping what is hidden.
#define LEAFY
#include "res://world/plant.gdshaderinc"
