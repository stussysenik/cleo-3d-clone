#ifndef ShaderTypes_h
#define ShaderTypes_h

#include <simd/simd.h>

/// Uniform data passed to vertex/fragment shaders each frame
typedef struct {
    matrix_float4x4 modelMatrix;
    matrix_float4x4 viewMatrix;
    matrix_float4x4 projectionMatrix;
    matrix_float3x3 normalMatrix;
    vector_float3 lightDirection;
    vector_float3 cameraPosition;
    vector_float4 color;
    float wireframeOverlay;
} Uniforms;

/// Per-vertex data (CPU side, matches buffer layout)
typedef struct {
    vector_float3 position;
    vector_float3 normal;
    vector_float2 texCoord;
} VertexIn;

/// Buffer indices
typedef enum {
    BufferIndexVertices = 0,
    BufferIndexUniforms = 1,
} BufferIndex;

#endif
