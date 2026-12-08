#version 450
layout(location=0) in vec3 position; // @vertex Position required
layout(set=0,binding=0) uniform VertexUniforms { mat4 ViewProj; } scene;
layout(push_constant) uniform Push { mat4 modelMatrix; } push;
layout(location=0) out vec2 mapPoint;
void main()
{
    vec4 world=push.modelMatrix*vec4(position,1);
    mapPoint=world.xz;
    gl_Position=scene.ViewProj*world;
}
