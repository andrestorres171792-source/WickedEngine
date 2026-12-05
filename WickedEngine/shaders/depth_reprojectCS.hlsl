/* ARQOS GH5086 adaptation of Wicked Engine (MIT), base pin 247fd4281802bb5cefa7c704b91e467e0a6aa995.
 * Source: https://github.com/turanszkij/WickedEngine/blob/247fd4281802bb5cefa7c704b91e467e0a6aa995/WickedEngine/shaders/depth_reprojectCS.hlsl
 * Reprojection writes mip 0; conservative mip reduction runs in a separate pass.
 */
#include "globals.hlsli"
#include "ShaderInterop_Postprocess.h"

PUSHCONSTANT(push, PostProcess);

Texture2D<float> input_depth : register(t0);
Texture2D<float4> input_velocity : register(t1);
RWTexture2D<unorm float> output_mip0 : register(u0);

[numthreads(64, 1, 1)]
void main(uint2 Gid : SV_GroupID, uint groupIndex : SV_GroupIndex)
{
    ShaderCamera camera = GetCamera();
    const uint2 GTid = remap_lane_8x8(groupIndex);
    const uint2 pixel = Gid.xy * 8 + GTid.xy;
    if (any(pixel >= push.resolution))
        return;

    const float2 uv = (pixel + 0.5) * push.resolution_rcp;
    const float2 velocity = input_velocity[pixel].xy;
    const float2 uv_prev = uv + velocity;
    float depth = 0;

    if (is_saturated(uv_prev))
    {
        const float4 depth_prev = input_depth.GatherRed(sampler_linear_clamp, uv_prev);
        depth = min(depth_prev.x, min(depth_prev.y, min(depth_prev.z, depth_prev.w)));

        const float3 pos_prev = reconstruct_position(uv_prev, depth, camera.previous_inverse_view_projection);
        const float4 pos = mul(camera.view_projection, float4(pos_prev, 1));

        if (pos.w > 0)
            depth = pos.z / pos.w;
        else
            depth = 0;
    }

    output_mip0[pixel] = depth;
}
