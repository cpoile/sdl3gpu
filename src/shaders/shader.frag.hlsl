
struct PSInput {
    [[vk::location(0)]] float4 color: COLOR0;
};

struct PSOutput {
    float4 color: SV_Target0;
};

PSOutput main(PSInput input) {
    PSOutput output = (PSOutput)0;
    output.color = input.color;

    return output;
}
