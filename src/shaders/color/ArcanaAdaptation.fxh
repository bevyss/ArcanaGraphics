// Meter the geometric mean on a fixed grid, once per frame.
texture ArcanaMeter {Width=1;Height=1;Format=R32F;};
texture ArcanaHistory {Width=1;Height=1;Format=R32F;};
sampler MeterTex {Texture=ArcanaMeter;};
sampler HistoryTex {Texture=ArcanaHistory;};
float4 MeterPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float sum=0;
    [loop]for(int i=0;i<64;i++){
        float2 q=(float2(i & 7,i >> 3)+.5)/8.;
        sum+=log2(max(.002,luma(linearize(readRGB(q)))));
    }
    float target=exp2(clamp((log2(MeterTarget)-sum/64)*AdaptAmount,-AdaptLimit,AdaptLimit));
    float old=tex2D(HistoryTex,uv).r;
    if(old>=.49&&old<=2.01)target=lerp(old,target,1-exp(-FrameTime*.001*AdaptSpeed));
    return target.xxxx;
}
float4 HistoryPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    return tex2D(MeterTex,uv);
}
float4 AdaptPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float3 x=linearize(readRGB(uv));
    float gain=tex2D(MeterTex,.5.xx).r;
    return float4(encode(x*gain/(1+x*(gain-1))),1);
}
