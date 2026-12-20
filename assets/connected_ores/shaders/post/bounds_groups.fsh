#version 330
#extension GL_ARB_separate_shader_objects : require
#define CG_POST
#include <connected_ores:viewport.glsl>
uniform sampler2D OccupancySampler;
layout(location=0) out vec4 fragColor;
void main() {
int group=int(gl_FragCoord.x),mode=int(gl_FragCoord.y),occupied=0,uniformOccupied=0;
ivec3 bounds=mode==0?ivec3(CG_GRID_SIZE):ivec3(0);
for(int n=0;n<64;n++) {
int i=group*64+n;
vec4 summary=texelFetch(OccupancySampler,ivec2(i%CG_BRICKS,i/CG_BRICKS),0);
if(summary.a<0.25) continue;
if(summary.a>0.75) uniformOccupied++;
ivec3 brick=ivec3(i%CG_BRICKS,(i/CG_BRICKS)%CG_BRICKS,i/(CG_BRICKS*CG_BRICKS));
ivec3 cell=(brick+ivec3(mode))*CG_BRICK_SIZE;
bounds=mode==0?min(bounds,cell):max(bounds,cell);occupied++;
}
fragColor=vec4(vec3(bounds)/255.0,float(mode==0?occupied:uniformOccupied)/64.0);
}
