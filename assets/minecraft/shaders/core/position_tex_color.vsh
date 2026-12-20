#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
layout(std140) uniform DynamicTransforms {
mat4 ModelViewMat;
mat4 TextureMat;
vec4 ColorModulator;
vec3 ModelOffset;
};
layout(location = 0) in vec3 Position;
layout(location = 1) in vec2 UV0;
layout(location = 2) in vec4 Color;
layout(location = 0) out vec2 texCoord0;
layout(location = 1) out vec4 vertexColor;
uniform sampler2D Sampler0;
layout(location = 2) flat out int cgBlockCover;
void cgOriginalMain() {
gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
texCoord0 = UV0;
vertexColor = Color;
}
void main() {
cgOriginalMain();
cgBlockCover=0;
ivec2 atlasSize=textureSize(Sampler0,0);
if(cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) &&
abs(Position.z+0.5)<0.00001 && all(lessThan(abs(abs(Position.xy)-vec2(1.0)),vec2(0.00001))) &&
all(greaterThan(atlasSize,ivec2(16))) && Color.a>0.99 && max(max(Color.r,Color.g),Color.b)<0.5) {
cgBlockCover=1;return;
}
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize))) {
float scale=cgScale(ivec2(ScreenSize));
gl_Position.y=gl_Position.y*scale+gl_Position.w*(1.0-scale);
}
}
