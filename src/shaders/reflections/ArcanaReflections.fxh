// Return visible radiance and confidence separately to avoid black misses.
float4 traceScreen(float3 p,float3 n){
    float3 dir=reflect(unitVector(p),n);
    float3 start=p+n*.025;
    float prev=0;
    [loop] for(int i=1;i<=RaySteps;i++){
        float u=float(i)/RaySteps;
        float t=TraceLength*u*(.12+.88*u);
        float3 probe=start+dir*t;
        if(probe.z<=NearPlane)break;
        float2 q=projectVS(probe);
        if(border(q)<=0)break;
        float delta=probe.z-viewZ(q);
        if(delta>=0){
            float lo=prev,hi=t;
            [loop] for(int j=0;j<RefineSteps;j++){
                float mid=(lo+hi)*.5;
                float3 b=start+dir*mid;
                if(b.z>viewZ(projectVS(b)))hi=mid;else lo=mid;
            }
            float3 hit=start+dir*hi;
            q=projectVS(hit);
            float z=viewZ(q);
            float weight=smoothstep(0.,EdgeFade,border(q))*(1-smoothstep(.55,1.,u))
                *saturate(1-abs(hit.z-z)/Thickness)*smoothstep(.04,.24,hi);
            if(z>=FarPlane*.98||weight<=0)return 0;
            float2 d=PixelSize*Roughness*(1+u*9);
            float3 c=linearize(readRGB(q));
            float3 blur=linearize(readRGB(q+d))+linearize(readRGB(q-d))
                       +linearize(readRGB(q+float2(d.x,-d.y)))+linearize(readRGB(q+float2(-d.x,d.y)));
            return float4(lerp(c,blur*.25,Denoise),weight);
        }
        prev=t;
    }
    return 0;
}