#version 450
#include "SSRCombatModel.glsl"
layout(location=0) in vec3 viewPosition;
layout(location=1) in vec3 viewNormal;
layout(location=2) in vec2 surfaceUv;
layout(location=3) flat in vec4 gGroup;
layout(location=4) flat in vec4 gRotor;
layout(location=5) flat in vec4 gPivot;
layout(location=6) flat in vec4 gFlags;
layout(location=0) out vec4 result;
void main()
{
    if (gFlags.y > .5 && dot(viewPosition.yz, vec2(.5,.8660254)) < 0) discard;
    uint group = uint(gGroup.x);
    uint depth = uint(round(clamp((viewPosition.z-gGroup.y)/gGroup.z,0,1)*65535));
    result = vec4(group & 255u, group >> 8, depth & 255u, depth >> 8) / 255.0;
}
