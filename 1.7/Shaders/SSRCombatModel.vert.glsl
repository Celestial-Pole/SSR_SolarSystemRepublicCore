#version 450
#include "SSRCombatModel.glsl"
layout(location=0) in vec3 position; // @vertex Position required
layout(location=1) in vec3 normal; // @vertex Normal required
layout(location=3) in vec4 uv; // @vertex TexCoord0 optional @default = vec4(0.0, 0.0, 0.0, 0.0)
layout(set=0,binding=0) uniform VertexUniforms { mat4 ViewProj; } scene;
layout(push_constant) uniform Push { mat4 modelMatrix; } push;
layout(location=0) out vec3 viewPosition;
layout(location=1) out vec3 viewNormal;
layout(location=2) out vec2 surfaceUv;
void main()
{
    viewPosition = (m._ObjectToView * vec4(position,1)).xyz;
    viewNormal = mat3(m._NormalToView) * normal;
    surfaceUv = uv.xy * m._MainTex_ST.zw + m._MainTex_ST.xy;
    vec4 world = push.modelMatrix * vec4(position,1);
    if (m._Flags.z > 0.)
    {
        //独立飞行物用同一地面高度尺度，交叉时较高的表面遮住较低的表面。
        float height = dot(viewPosition.yz, vec2(.5,.8660254));
        world.y = m._Flags.w + m._Flags.z * height / (1. + abs(height));
    }
    gl_Position = scene.ViewProj * world;
}
