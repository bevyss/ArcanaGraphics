uniform float2 MousePixel <source="mousepoint";>;
uniform float FrameTime <source="frametime";>;
texture ArcanaFocus {Width=1;Height=1;Format=R32F;};
texture ArcanaPrevious {Width=1;Height=1;Format=R32F;};
sampler FocusTex {Texture=ArcanaFocus;};
sampler PrevTex {Texture=ArcanaPrevious;};
float focalTarget(){
    if(FocusMode==0||!DepthReady)return ManualFocus;
    float2 uv=FocusMode==1?float2(.5,.5):(FocusMode==2?float2(FocusX,FocusY):MousePixel*PixelSize);
    float2 d=FocusRadius*PixelSize;
    float z=viewZ(uv),a=viewZ(uv+d),b=viewZ(uv-d);
    return clamp(z,min(a,b),max(a,b));
}
float4 FocusPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float z=focalTarget(),old=tex2D(PrevTex,.5.xx).r;
    if(old>NearPlane&&old<=FarPlane&&FocusMode!=0)z=lerp(old,z,1-exp(-FrameTime*.001*FocusSpeed));
    return z.xxxx;
}
float4 RememberPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    return tex2D(FocusTex,uv);
}
float coc(float z,float focus){
    float f=FocalLength*.001;
    float scale=f*f*BUFFER_WIDTH/(.072*FStop*max(.01,focus-f));
    return min(MaxBlur,scale*abs(1-focus/z)*(z<focus?NearBlur:FarBlur));
}
float4 LensPS(float4 pos:SV_Position,float2 uv:TEXCOORD):SV_Target{
    float3 c=readRGB(uv);
    if(!DepthReady)return float4(c,1);
    float z=viewZ(uv),focus=tex2D(FocusTex,.5.xx).r;
    float radius=coc(z,focus);
    if(radius<.55)return float4(c,1);
    float3 sum=linearize(c);
    float total=1;
    float sector=6.283185/Blades;
    [loop] for(int i=0;i<LensSamples;i++){
        float a=i*2.399963+Rotation;
        float shape=cos(sector*.5)/cos((frac((a-Rotation)/sector)-.5)*sector);
        float r=radius*sqrt((i+.5)/LensSamples)*lerp(shape,1.,Curvature);
        float2 q=uv+r*PixelSize*float2(cos(a)*Squeeze,sin(a));
        float depth=viewZ(q);
        float3 sampleRGB=linearize(readRGB(q));
        float w=(1+Highlights*luma(sampleRGB))*saturate(1-abs(z-depth)/(.18*z));
        sum+=sampleRGB*w;
        total+=w;
    }
    return float4(encode(sum/total),1);
}