#version 330
#extension GL_ARB_separate_shader_objects : require
#define CG_POST
uniform sampler2D InSampler;
#define CG_FRAME_SIZE textureSize(InSampler,0)
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
uniform sampler2D DepthSampler;
layout(location=0) out vec4 fragColor;
void main() {
fragColor=vec4(0.0);
ivec2 size=textureSize(InSampler,0);
if(!cgEnabled(size)) return;
ivec3 signature=ivec3(round(texelFetch(InSampler,ivec2(CG_SIGNATURE_PIXEL,0),0).rgb*255.0));
if(any(notEqual(signature,CG_SIGNATURE)) || texelFetch(DepthSampler,ivec2(CG_SIGNATURE_PIXEL,0),0).r<CG_CAPTURE_DEPTH_MIN) return;
int index=int(gl_FragCoord.x)+CG_BRICKS*int(gl_FragCoord.y);
ivec3 brick=ivec3(index%CG_BRICKS,(index/CG_BRICKS)%CG_BRICKS,index/(CG_BRICKS*CG_BRICKS));
ivec3 base=brick*CG_BRICK_SIZE;
int uniformMaterial=-1;
for(int z=0;z<CG_BRICK_SIZE;z++)
for(int y=0;y<CG_BRICK_SIZE;y++)
for(int x=0;x<CG_BRICK_SIZE;x++) {
ivec3 cell=base+ivec3(x,y,z);
if(!cgCellInBounds(cell)) return;
ivec2 p=cgCellAddress(cell,size.x);
int id=0;
if(texelFetch(DepthSampler,p,0).r>=CG_CAPTURE_DEPTH_MIN)
id=cgDecodeCell(texelFetch(InSampler,p,0).rgb);
if(uniformMaterial<0) uniformMaterial=id;
else if(id!=uniformMaterial) {
fragColor=vec4(cgEncodeId(CG_MIXED_ID),0.5);return;
}
}
fragColor=vec4(cgEncodeId(uniformMaterial),uniformMaterial==0?0.0:1.0);
}
