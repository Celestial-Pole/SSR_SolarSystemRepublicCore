#version 450
layout(location=0) in vec2 mapPoint;
layout(location=0) out vec4 result;
layout(set=2,binding=1) uniform sampler2D _GrabSSRCombatBackdrop;
void main() { result=texelFetch(_GrabSSRCombatBackdrop,ivec2(gl_FragCoord.xy),0); }
