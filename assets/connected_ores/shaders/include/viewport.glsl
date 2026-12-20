#ifndef CONNECTED_GLASS_VIEWPORT
#define CONNECTED_GLASS_VIEWPORT
#ifndef CG_POST
#include <minecraft:globals.glsl>
#include <minecraft:projection.glsl>
#define CG_FRAME_SIZE ScreenSize
#endif
#ifdef CG_SODIUM
vec2 cgCaptureSize;
#define CG_CAPTURE_SIZE cgCaptureSize
#define CG_FRAME_SIZE cgCaptureSize
#endif
const int CG_GRID_SIZE = 128;
const int CG_BOUND_GROUP_COUNT = 512;
const int CG_BRICK_SIZE=4;
const int CG_BRICKS=CG_GRID_SIZE/CG_BRICK_SIZE;
bool cgPerspective(mat4 projection) {
vec3 row=vec3(projection[0][3],projection[1][3],projection[2][3]);
return dot(row,row)>1e-8;
}
const int CG_GRID_HALF = CG_GRID_SIZE / 2;
int cgActiveGrid(ivec2 size) {
int width=max(size.x,1),height=max(size.y-65,0);
if(width*height>=CG_GRID_SIZE*CG_GRID_SIZE*CG_GRID_SIZE) return CG_GRID_SIZE;
if(CG_GRID_SIZE>96 && width*height>=96*96*96) return 96;
if(CG_GRID_SIZE>64 && width*height>=64*64*64) return 64;
if(CG_GRID_SIZE>32 && width*height>=32*32*32) return 32;
return 16;
}
int cgRows(ivec2 size) { int grid=cgActiveGrid(size);return 1+(grid*grid*grid+max(size.x,1)-1)/max(size.x,1); }
bool cgEnabled(ivec2 size) { return size.x >= 44 && size.y - cgRows(size) >= 64; }
float cgScale(ivec2 size) { return float(size.y-cgRows(size))/float(size.y); }
#endif
