#version 330
#extension GL_ARB_separate_shader_objects : require
#include <connected_ores:viewport.glsl>
layout(location = 2) flat in int cgBlockCover;
layout(std140) uniform DynamicTransforms {
mat4 ModelViewMat;
mat4 TextureMat;
vec4 ColorModulator;
vec3 ModelOffset;
};
uniform sampler2D Sampler0;
layout(location = 0) in vec2 texCoord0;
layout(location = 1) in vec4 vertexColor;
layout(location = 0) out vec4 fragColor;
void cgOriginalMain() {
vec2 uv=texCoord0;
if(cgBlockCover!=0) {
float rows=float(cgRows(ivec2(ScreenSize)));
uv-=dFdy(texCoord0)*(rows*(1.0-gl_FragCoord.y/ScreenSize.y)/cgScale(ivec2(ScreenSize)));
}
vec4 color = texture(Sampler0, uv) * vertexColor;
if (color.a == 0.0) {
discard;
}
fragColor = color * ColorModulator;
}
void main() {
if(cgBlockCover!=0 && gl_FragCoord.y<float(cgRows(ivec2(ScreenSize)))) {
fragColor=vec4(0.0,0.0,0.0,1.0);return;
}
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize)) && gl_FragCoord.y < float(cgRows(ivec2(ScreenSize)))) discard;
cgOriginalMain();
}
