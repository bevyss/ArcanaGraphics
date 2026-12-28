float4 DetailPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float2 d=float2(PixelSize.x,0),e=float2(0,PixelSize.y);
    float3 c=readRGB(uv),a=readRGB(uv+d),b=readRGB(uv-d),f=readRGB(uv+e),g=readRGB(uv-e);
    float3 lo=min(c,min(min(a,b),min(f,g))),hi=max(c,max(max(a,b),max(f,g)));
    float rangeY=luma(hi-lo);
    float gain=Sharpen*smoothstep(.012,.065,rangeY)*(1-smoothstep(.22,.65,rangeY));
    float3 result=clamp(c+gain*(c-.25*(a+b+f+g)),lo,hi);
    float2 v=uv-.5;
    result*=1-Vignette*smoothstep(.06,.5,dot(v,v));
    return float4(saturate(result+(noiseCell(pos.xy)-.5)*Dither/255),1);
}