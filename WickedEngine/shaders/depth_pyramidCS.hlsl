/* ARQOS GH5086 adaptation of Wicked Engine (MIT), base pin 247fd4281802bb5cefa7c704b91e467e0a6aa995.
 * Source: https://github.com/turanszkij/WickedEngine/blob/247fd4281802bb5cefa7c704b91e467e0a6aa995/WickedEngine/shaders/depth_pyramidCS.hlsl
 * Minimum reduction uses normalized UV-overlap footprints for every destination mip.
 */
#ifndef GH5086_MODE
#define GH5086_MODE 0
#endif

Texture2D<float> input_depth : register(t0);
RWTexture2D<unorm float> output_mip0 : register(u0);

[numthreads(8, 8, 1)]
void main(uint3 dispatchThreadID : SV_DispatchThreadID)
{
    uint srcWidth, srcHeight, dstWidth, dstHeight;
    input_depth.GetDimensions(srcWidth, srcHeight);
    output_mip0.GetDimensions(dstWidth, dstHeight);

    const uint2 destination = dispatchThreadID.xy;
    if (destination.x >= dstWidth || destination.y >= dstHeight)
        return;

    const uint2 sourceSize = uint2(srcWidth, srcHeight);
    const uint2 destinationSize = uint2(dstWidth, dstHeight);
    uint2 begin;
    uint2 end;

#if GH5086_MODE == 1
    begin = destination * 2;
    end = min(begin + 2, sourceSize);
#elif GH5086_MODE == 2
    begin = destination * 2;
    end = min(begin + 2, sourceSize);
    if (destination.x + 1 == dstWidth) end.x = srcWidth;
    if (destination.y + 1 == dstHeight) end.y = srcHeight;
#else
    begin = destination * 2;
    end = min(begin + 2, sourceSize);
    if (sourceSize.x != destinationSize.x * 2)
    {
        begin.x = destination.x * sourceSize.x / destinationSize.x;
        const uint numeratorX = (destination.x + 1) * sourceSize.x;
        end.x = (numeratorX + destinationSize.x - 1) / destinationSize.x;
    }
    if (sourceSize.y != destinationSize.y * 2)
    {
        begin.y = destination.y * sourceSize.y / destinationSize.y;
        const uint numeratorY = (destination.y + 1) * sourceSize.y;
        end.y = (numeratorY + destinationSize.y - 1) / destinationSize.y;
    }
#endif

    float minimumDepth = 1.0;
    for (uint y = begin.y; y < end.y; ++y)
    {
        for (uint x = begin.x; x < end.x; ++x)
            minimumDepth = min(minimumDepth, input_depth.Load(int3(x, y, 0)));
    }
    output_mip0[destination] = minimumDepth;
}
