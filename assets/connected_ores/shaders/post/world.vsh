#version 330
#extension GL_ARB_separate_shader_objects : require
#define CG_POST
uniform sampler2D InSampler;
#define CG_FRAME_SIZE textureSize(InSampler,0)
#include <connected_ores:viewport.glsl>
#include <connected_ores:capture.glsl>
uniform sampler2D DepthSampler;
uniform sampler2D BoundsGroupsSampler;
layout(location=0) out vec2 texCoord;
layout(location=1) flat out int cgValid;
layout(location=2) flat out mat4 inverseMV;
layout(location=6) flat out mat4 inverseProj;
layout(location=10) flat out vec3 origin;
layout(location=11) flat out vec4 fogColor;
layout(location=12) flat out vec4 fogDistances;
layout(location=13) flat out vec4 cgProjectionEye;
layout(location=14) flat out vec3 cgBoundsMin;
layout(location=15) flat out vec3 cgBoundsMax;
layout(location=16) noperspective out vec4 cgRay;
layout(location=17) noperspective out vec4 cgViewBase;
layout(location=18) flat out vec4 cgScreenBounds;
float decode(int p) {
uvec4 b=uvec4(round(texelFetch(InSampler,ivec2(p,0),0)*255.0));
return uintBitsToFloat(b.r | (b.g<<8u) | (b.b<<16u) | (b.a<<24u));
}
void main() {
vec2 uv=vec2((gl_VertexIndex<<1)&2,gl_VertexIndex&2);
gl_Position=vec4(uv*2.0-1.0,0.0,1.0);texCoord=uv;
cgProjectionEye=vec4(0.0);cgBoundsMin=vec3(0.0);cgBoundsMax=vec3(0.0);
cgValid=0;inverseMV=mat4(1.0);inverseProj=mat4(1.0);
cgRay=vec4(0.0,0.0,1.0,1.0);cgViewBase=vec4(0.0);
cgScreenBounds=vec4(0.0,0.0,1.0,1.0);
origin=vec3(float(CG_GRID_HALF));fogColor=vec4(0.0);fogDistances=vec4(1000.0);
if(!cgEnabled(textureSize(InSampler,0))) return;
ivec3 signature=ivec3(round(texelFetch(InSampler,ivec2(CG_SIGNATURE_PIXEL,0),0).rgb*255.0));
if(!all(equal(signature,CG_SIGNATURE)) || texelFetch(DepthSampler,ivec2(CG_SIGNATURE_PIXEL,0),0).r<CG_CAPTURE_DEPTH_MIN) return;
mat4 mv,proj;
for(int c=0;c<4;c++)for(int r=0;r<4;r++) {mv[c][r]=decode(c*4+r);proj[c][r]=decode(16+c*4+r);}
inverseMV=inverse(mv);inverseProj=inverse(proj);
vec4 eye=inverseProj*vec4(0.0,0.0,1.0,0.0);
if(abs(eye.w)<1e-8) return;
cgProjectionEye=vec4(eye.xyz/eye.w,1.0);
cgViewBase=inverseProj*vec4(uv*2.0-1.0,0.0,1.0);
vec4 rayPoint=cgViewBase+inverseProj[2]*0.5;
cgRay=vec4(mat3(inverseMV)*(rayPoint.xyz-cgProjectionEye.xyz*rayPoint.w),rayPoint.w);
cgBoundsMin=vec3(float(CG_GRID_SIZE));cgBoundsMax=vec3(0.0);
float density=0.0,uniformDensity=0.0;bool found=false;
for(int group=0;group<CG_BOUND_GROUP_COUNT;group++) {
vec4 lo=texelFetch(BoundsGroupsSampler,ivec2(group,0),0);
density+=lo.a/float(CG_BOUND_GROUP_COUNT);
if(lo.a<0.001) continue;
vec4 hi=texelFetch(BoundsGroupsSampler,ivec2(group,1),0);
uniformDensity+=hi.a/float(CG_BOUND_GROUP_COUNT);
cgBoundsMin=min(cgBoundsMin,round(lo.rgb*255.0));
cgBoundsMax=max(cgBoundsMax,round(hi.rgb*255.0));found=true;
}
if(!found) return;
cgProjectionEye.w=(density<0.8?1.0:0.0)+(uniformDensity>density*0.1?2.0:0.0);
vec3 captureOffset=vec3(decode(32),decode(33),decode(34));
origin=inverseMV[3].xyz+mat3(inverseMV)*cgProjectionEye.xyz-captureOffset+vec3(float(CG_GRID_HALF));
vec2 screenMin=vec2(1e20),screenMax=vec2(-1e20);
bool screenBounded=true;
for(int corner=0;corner<8;corner++) {
bvec3 high=bvec3((corner&1)!=0,(corner&2)!=0,(corner&4)!=0);
vec3 point=mix(cgBoundsMin,cgBoundsMax,high)+captureOffset-vec3(float(CG_GRID_HALF));
vec4 clip=proj*mv*vec4(point,1.0);
if(clip.w<=0.00001) {screenBounded=false;break;}
vec2 screen=clip.xy/clip.w*0.5+0.5;
screenMin=min(screenMin,screen);screenMax=max(screenMax,screen);
}
if(screenBounded) {
vec2 margin=2.0/vec2(textureSize(InSampler,0));
cgScreenBounds=vec4(screenMin-margin,screenMax+margin);
}
fogColor=vec4(decode(36),decode(37),decode(38),decode(39));
fogDistances=vec4(decode(40),decode(41),decode(42),decode(43));
cgValid=1;
}
