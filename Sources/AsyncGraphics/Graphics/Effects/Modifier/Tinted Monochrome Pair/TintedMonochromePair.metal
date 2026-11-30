#include <metal_stdlib>
using namespace metal;

#import "../../../../Shaders/Effects/place_header.metal"

struct VertexOut {
    float4 position [[position]];
    float2 texCoord;
};

struct TintedMonochromePairUniforms {
    packed_float4 leadingTint;
    packed_float4 trailingTint;
    int placement;
};

struct TintedMonochromePairOutput {
    float4 foreground [[color(0)]];
    float4 backdropMask [[color(1)]];
};

fragment TintedMonochromePairOutput tintedMonochromePair(VertexOut out [[stage_in]],
                                 texture2d<float> leading [[texture(0)]],
                                 texture2d<float> trailing [[texture(1)]],
                                 constant TintedMonochromePairUniforms& uniforms [[buffer(0)]],
                                 sampler sampleFilter [[sampler(0)]]) {
    float2 trailingUV = place(uniforms.placement, out.texCoord, leading.get_width(), leading.get_height(),
                              trailing.get_width(), trailing.get_height());
    float4 first = leading.sample(sampleFilter, out.texCoord);
    float4 second = trailing.sample(sampleFilter, trailingUV);
    float4 leadingTint = uniforms.leadingTint;
    float4 trailingTint = uniforms.trailingTint;
    float3 firstWeight = leadingTint.rgb * saturate(leadingTint.a);
    float3 secondWeight = trailingTint.rgb * saturate(trailingTint.a);

    float firstGray = (first.r + first.g + first.b) / 3.0;
    float secondGray = (second.r + second.g + second.b) / 3.0;
    float3 foreground = firstGray * firstWeight + secondGray * secondWeight;
    float3 coverage = saturate(first.a * firstWeight + second.a * secondWeight);
    float alpha = max(coverage.r, max(coverage.g, coverage.b));
    // Under multiply blending the mask transmits (1 - alpha) + (alpha - coverage).
    return {float4(foreground, alpha), float4(alpha - coverage, alpha)};
}
