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
void cgOriginalMain() {
gl_Position = ProjMat * ModelViewMat * vec4(Position, 1.0);
texCoord0 = UV0;
vertexColor = Color;
}
void main() {
cgOriginalMain();
if (cgPerspective(ProjMat) && cgEnabled(ivec2(ScreenSize))) {
float scale=cgScale(ivec2(ScreenSize));
gl_Position.y=gl_Position.y*scale+gl_Position.w*(1.0-scale);
}
}
