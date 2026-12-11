//以整数读取模型编号和物理表面深度，使相邻建筑的轮廓可以各自闭合。
uvec4 maskAt(sampler2D image, ivec2 p)
{
    ivec2 size = textureSize(image,0);
    if (any(lessThan(p,ivec2(0))) || any(greaterThanEqual(p,size))) return uvec4(0);
    return uvec4(round(texelFetch(image,p,0)*255.0));
}
uint groupOf(uvec4 sampleValue) { return sampleValue.r + (sampleValue.g << 8); }
