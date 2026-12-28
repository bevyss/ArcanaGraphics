float viewZ(float2 uv){
    if(FlipY) uv.y=1-uv.y;
    float d=saturate(tex2Dlod(DepthTex,float4(saturate(uv),0,0)).r);
    if(ReverseZ) d=1-d;
    return NearPlane/max(1-d+d*NearPlane/FarPlane,1e-8);
}
float2 frustum(){return float2(Aspect,-1)*tan(VerticalFov*.008726646);}
float3 positionVS(float2 uv){return float3((uv*2-1)*frustum(),1)*viewZ(uv);}
float2 projectVS(float3 p){return .5+.5*p.xy/(max(p.z,.0001)*frustum());}
float3 tangentVS(float2 uv,float2 stepUV,float3 p){
    float3 a=positionVS(uv+stepUV)-p,b=p-positionVS(uv-stepUV);
    return abs(a.z)<abs(b.z)?a:b;
}
float3 normalVS(float2 uv,float3 p){
    float3 n=unitVector(cross(tangentVS(uv,float2(PixelSize.x,0),p),
                              tangentVS(uv,float2(0,PixelSize.y),p)));
    return dot(n,p)>0?-n:n;
}