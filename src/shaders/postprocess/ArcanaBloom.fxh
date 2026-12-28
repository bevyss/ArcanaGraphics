texture ArcanaHalf {Width=BUFFER_WIDTH/2;Height=BUFFER_HEIGHT/2;Format=RGBA16F;};
texture ArcanaQuarter {Width=BUFFER_WIDTH/4;Height=BUFFER_HEIGHT/4;Format=RGBA16F;};
sampler HalfTex {Texture=ArcanaHalf;};
sampler QuarterTex {Texture=ArcanaQuarter;};
float3 bright(float3 c){
    float y=luma(c);
    float t=clamp(y-Threshold+Knee,0.,2*Knee);
    return c*(max(y-Threshold,t*t/(4*Knee))/max(y,.0001));
}
float4 ExtractPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float2 d=.5*PixelSize;
    float2 e=float2(d.x,-d.y);
    return float4(.25*(bright(linearize(readRGB(uv+d)))+bright(linearize(readRGB(uv-d)))
          +bright(linearize(readRGB(uv+e)))+bright(linearize(readRGB(uv-e)))),1);
}
float3 tent(sampler s,float2 uv,float2 d){
    return .25*tex2D(s,uv).rgb+.125*(tex2D(s,uv+float2(d.x,0)).rgb+tex2D(s,uv-float2(d.x,0)).rgb+
           tex2D(s,uv+float2(0,d.y)).rgb+tex2D(s,uv-float2(0,d.y)).rgb)+
           .0625*(tex2D(s,uv+d).rgb+tex2D(s,uv-d).rgb+tex2D(s,uv+float2(d.x,-d.y)).rgb+tex2D(s,uv+float2(-d.x,d.y)).rgb);
}
float4 SpreadPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    return float4(tent(HalfTex,uv,PixelSize*3),1);
}
float4 BloomPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float3 c=linearize(readRGB(uv));
    float3 glow=lerp(tent(HalfTex,uv,PixelSize*2),tent(QuarterTex,uv,PixelSize*BloomRadius),.67);
    return float4(encode(c+(1-c)*glow*Bloom),1);
}