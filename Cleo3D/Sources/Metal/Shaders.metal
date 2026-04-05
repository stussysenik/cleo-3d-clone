#include <metal_stdlib>
using namespace metal;

#include "ShaderTypes.h"

// Vertex shader output — Metal attributes must be in MSL, not shared header
struct RasterizerData {
    float4 position [[position]];
    float3 worldPosition;
    float3 worldNormal;
    float2 texCoord;
};

// MARK: - Vertex Shaders

vertex RasterizerData vertex_main(
    const device VertexIn* vertices [[buffer(BufferIndexVertices)]],
    constant Uniforms& uniforms [[buffer(BufferIndexUniforms)]],
    uint vid [[vertex_id]])
{
    RasterizerData out;

    float4 worldPosition = uniforms.modelMatrix * float4(vertices[vid].position, 1.0);
    out.worldPosition = worldPosition.xyz;
    out.position = uniforms.projectionMatrix * uniforms.viewMatrix * worldPosition;
    out.worldNormal = uniforms.normalMatrix * vertices[vid].normal;
    out.texCoord = vertices[vid].texCoord;

    return out;
}

// MARK: - Fragment Shaders

/// Blinn-Phong lit shader for meshes
fragment float4 fragment_lit(
    RasterizerData in [[stage_in]],
    constant Uniforms& uniforms [[buffer(BufferIndexUniforms)]])
{
    float3 N = normalize(in.worldNormal);
    float3 L = normalize(-uniforms.lightDirection);
    float3 V = normalize(uniforms.cameraPosition - in.worldPosition);
    float3 H = normalize(L + V);

    // Ambient
    float3 ambient = 0.15 * uniforms.color.rgb;

    // Diffuse
    float NdotL = max(dot(N, L), 0.0);
    float3 diffuse = NdotL * uniforms.color.rgb * 0.7;

    // Specular (subtle for fabric)
    float NdotH = max(dot(N, H), 0.0);
    float3 specular = pow(NdotH, 32.0) * float3(0.15);

    // Back-face: show both sides, dim the back
    float faceFactor = dot(N, V) > 0.0 ? 1.0 : 0.4;

    float3 result = (ambient + diffuse + specular) * faceFactor;
    return float4(result, uniforms.color.a);
}

/// Flat color for wireframe, seam lines
fragment float4 fragment_flat(
    RasterizerData in [[stage_in]],
    constant Uniforms& uniforms [[buffer(BufferIndexUniforms)]])
{
    return uniforms.color;
}

/// Grid — fades with camera distance
fragment float4 fragment_grid(
    RasterizerData in [[stage_in]],
    constant Uniforms& uniforms [[buffer(BufferIndexUniforms)]])
{
    float dist = length(in.worldPosition - uniforms.cameraPosition);
    float fade = 1.0 - smoothstep(200.0, 500.0, dist);
    return float4(uniforms.color.rgb, uniforms.color.a * fade);
}
