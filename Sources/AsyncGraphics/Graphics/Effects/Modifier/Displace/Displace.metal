//
//  Created by Anton Heestand on 2017-11-14.
//  Copyright © 2017 Anton Heestand. All rights reserved.
//

#include <metal_stdlib>
using namespace metal;

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
};

struct Uniforms {
    float offset;
    packed_float2 origin;
    packed_float2 modifierUVScale;
};

fragment float4 displace(VertexOut out [[stage_in]],
                         texture2d<float> leadingTexture [[ texture(0) ]],
                         texture2d<float> trailingTexture [[ texture(1) ]],
                         const device Uniforms& uniforms [[ buffer(0) ]],
                         sampler sampler [[ sampler(0) ]]) {
    
    float u = out.texCoord[0];
    float v = out.texCoord[1];
    float2 uv = float2(u, v);
    
    float2 uvPlacement = (uv - 0.5) * uniforms.modifierUVScale + 0.5;
    
    float4 sampleColor = trailingTexture.sample(sampler, uvPlacement);
    float2 sampleUV = float2(u + (sampleColor.r - uniforms.origin.x) * uniforms.offset,
                             v + (sampleColor.g - uniforms.origin.y) * uniforms.offset);
    
    float4 color = leadingTexture.sample(sampler, sampleUV);
    
    return color;
}


