// View-space spiral. RGB contains diffuse bounce, A contains visibility loss.
float4 gatherLight(float2 uv,float3 p,float3 n){
    float4 sum=0;
    float r=min(.22,Radius/(2*p.z*abs(frustum().y)));
    [loop] for(int i=0;i<LightSamples;i++){
        float a=i*2.399963;
        float2 q=uv+float2(cos(a)/Aspect,sin(a))*r*sqrt((i+.5)/LightSamples);
        if(border(q)<=0) continue;
        float3 v=positionVS(q)-p;
        float w=saturate(dot(n,unitVector(v))-.06)*saturate(1-dot(v,v)/(Radius*Radius));
        sum.a+=w;
        if(Bounce>0) sum.rgb+=linearize(readRGB(q))*w;
    }
    return sum/LightSamples;
}