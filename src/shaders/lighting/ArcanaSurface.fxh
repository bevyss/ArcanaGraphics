float3 surface(float2 uv,float3 c,int mode){
    float3 p=positionVS(uv);
    if(mode==1)return saturate(p.z/DepthRange).xxx;
    float3 n=normalVS(uv,p);
    if(mode==2)return .5+.5*n;
    if(p.z>=FarPlane*.98)return mode==0?mist(c,p.z):float3(0,0,0);
    float ground=groundMask(p,n);
    float pool=poolMask(p)*ground*rainAmount();
    float wet=ground*rainAmount()*lerp(1.,.55+.45*poolMask(p),Pools);
    if(mode==3)return ground.xxx;
    if(mode==4)return wet.xxx;
    if(mode==5)return pool.xxx;
    if(AO>0||Bounce>0||mode==6){
        float4 g=gatherLight(uv,p,n);
        if(mode==6)return saturate(1-2*g.a).xxx;
        c=c*(1-saturate(2*AO*g.a))+Bounce*g.rgb;
    }
    c*=1-.21*wet;
    if(ground>0&&(SSR>0||mode==7)){
        n=rippleNormal(p,n,pool);
        float4 hit=traceScreen(p,n);
        if(mode==7)return hit.aaa;
        float fresnel=pow(1-saturate(dot(-unitVector(p),n)),FresnelPower);
        float amount=saturate(SSR*hit.a*(.04*ground+.58*wet+.38*pool)*(.18+.82*fresnel));
        c=lerp(c,hit.rgb,amount);
    }
    if(mode==7)return 0;
    return mist(c,p.z);
}
float4 SurfacePS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    if(!DepthReady)return float4(readRGB(uv),1);
    return float4(encode(surface(uv,linearize(readRGB(uv)),0)),1);
}