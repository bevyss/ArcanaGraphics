float4 DebugPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float3 c=readRGB(uv);
    float y=luma(linearize(c));
    if(DebugMode<=7)c=surface(uv,c,DebugMode);
    else if(DebugMode==8)c=encode(bright(linearize(c)));
    else if(DebugMode==9)c=(y*exp2(Exposure)).xxx;
    else if(DebugMode==10)c=(focalTarget()/DepthRange).xxx;
    else if(DebugMode==11)c=(coc(viewZ(uv),focalTarget())/MaxBlur).xxx;
    else if(DebugMode==12)c=y.xxx;
    else if(DebugMode==13)c=max(c.r,max(c.g,c.b))>=.998?float3(1,0,0):(y<.0004?float3(0,.4,1):c*.6);
    else if(coc(viewZ(uv),focalTarget())<.8)c=float3(0,1,.35);
    return float4(saturate(c),1);
}