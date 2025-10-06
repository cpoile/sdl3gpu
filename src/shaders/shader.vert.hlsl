
struct VSInput {
    //float3 position : POSITION;
    uint id         : SV_VertexID;
};

struct VSOutput {
    float4 position : SV_Position;
    float3 color    : COLOR0;
};

//cbuffer UBO : register(b0, space1) {
//    float4x4 proj;
//}

[[vk::binding(0, 1)]]
cbuffer UBO {
    float4x4 proj;
};

VSOutput main(VSInput input) {
    VSOutput output = (VSOutput)0;
    float4 position;
    if (input.id == 0) {
        position = float4(-0.5, -0.5, 0, 1);
    } else if (input.id == 1) {
        position = float4(0, 0.5, 0, 1);
    } else if (input.id == 2) {
        position = float4(0.5, -0.5, 0, 1);
    }

    output.position = mul(position, proj);
    return output;
}
