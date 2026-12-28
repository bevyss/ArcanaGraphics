float3 mist(float3 c,float z){
    float f=1-exp(-FogDensity*max(0.,min(z,180.)-FogStart));
    return lerp(c,float3(.34,.405,.48)+FogWarmth*float3(.12,.02,-.11),f*.65);
}