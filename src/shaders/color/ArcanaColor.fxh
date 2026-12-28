texture ArcanaAtlas <source="ArcanaLooks.png";> {Width=256;Height=160;Format=RGBA8;};
sampler Looks {Texture=ArcanaAtlas;MinFilter=LINEAR; MagFilter=LINEAR;};
float3 lookupLook(float3 c){
    float3 v=saturate(c)*15;
    float2 q=(v.rg+.5+16*float2(floor(v.b),Look))/float2(256,160);
    return lerp(tex2D(Looks,q).rgb,tex2D(Looks,q+float2(1./16,0)).rgb,frac(v.b));
}
// SDR shoulder keeps values under the pivot intact.
float3 grade(float3 c){
    float skin=smoothstep(.01,.11,c.r-c.b)*smoothstep(0.,.06,c.g-c.b)*(1-smoothstep(.22,.5,c.r-c.g));
    float3 x=linearize(c)*exp2(Exposure);
    x*=1+float3(Temperature,-Tint,-Temperature)*.12;
    x=max(0.,x+Lift*(1-saturate(x))*(1-saturate(x)));
    float3 shoulder=max(x-.72,0.);
    x=lerp(x,min(x,.72)+shoulder/(1+shoulder/.28),RollOff);
    float3 rgb=encode(x);
    rgb=saturate((rgb-.45)*Contrast+.45);
    float sat=max(rgb.r,max(rgb.g,rgb.b))-min(rgb.r,min(rgb.g,rgb.b));
    float3 styled=saturate(lerp(luma(rgb).xxx,rgb,Saturation+Vibrance*(1-sat)));
    styled=lerp(styled,lookupLook(styled),LookMix);
    return lerp(styled,rgb,skin*SkinProtect);
}
float4 ColorPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    return float4(grade(readRGB(uv)),1);
}