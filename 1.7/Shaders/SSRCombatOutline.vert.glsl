#version 450
layout(location=0) in vec3 position; // @vertex Position required
layout(set=0,binding=0) uniform VertexUniforms { mat4 ViewProj; } scene;
layout(std430, set=2, binding=2) readonly buffer _OutlineData { vec4 rows[]; };
layout(location=0) out vec2 mapPoint;
layout(location=1) flat out vec2 identityLod;

//每座建筑用原来的矩形和深度绘制，编号直接取自几何快照。
void main()
{
    vec4 center=rows[gl_InstanceIndex*2];
    vec4 size=rows[gl_InstanceIndex*2+1];
    mapPoint=center.xz+position.xz*size.xy;
    identityLod=vec2(center.w,size.z);
    gl_Position=scene.ViewProj*vec4(mapPoint.x,center.y,mapPoint.y,1.);
}
