
cbuffer UBO : register(b0, space1) {
  float4x4 mvp;
}

//[[vk::binding(0, 1)]]
//cbuffer UBO {
//   float4x4 mvp;
//};

struct VSInput {
    [[vk::location(0)]] float3 position: POSITION;
    [[vk::location(1)]] float4 color:    COLOR0;
    uint id: SV_VertexID;
};

struct VSOutput {
    float4 position: SV_Position;
    [[vk::location(0)]] float4 color: COLOR0;
};

VSOutput main(VSInput input) {
    VSOutput output = (VSOutput)0;

    output.position = mul(mvp, float4(input.position, 1));
    output.color = input.color;
    return output;
}
