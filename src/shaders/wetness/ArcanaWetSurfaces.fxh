uniform float ClockMs <source="timer";>;
float rainAmount(){
    if(RainMode==0)return 0;
    if(RainMode==1)return .22;
    if(RainMode==2)return .52;
    if(RainMode==3)return .8;
    if(RainMode==4)return 1;
    if(RainMode==5)return .64;
    return CustomRain;
}
float groundMask(float3 p,float3 n){
    return smoothstep(.62,.94,n.y)*smoothstep(.02,.35,-p.y)*(1-smoothstep(.6,1.,p.z/DistanceLimit));
}
// Deliberately opt-in. View-space coordinates lack a world transform.
float poolMask(float3 p){
    return Pools*smoothstep(.35,.7,smoothNoise(p.xz*1.4)*.75+.25*smoothNoise(p.xz*5));
}
float3 rippleNormal(float3 p,float3 n,float pool){
    if(RainMode<3||RainMode==5||pool<=0)return n;
    float2 cell=p.xz*2.5;
    float2 v=frac(cell)-.5;
    float radius=length(v);
    float age=frac(ClockMs*.0012+noiseCell(floor(cell)));
    float wave=sin((radius-age*.47)*72)*exp(-abs(radius-age*.47)*22)*(1-age)*(1-smoothstep(.35,.49,radius));
    return unitVector(n+float3(v.x,0,v.y)*wave*pool*Ripple);
}