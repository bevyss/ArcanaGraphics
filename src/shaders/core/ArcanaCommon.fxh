texture ArcanaFrame : COLOR;
texture ArcanaZ : DEPTH;
sampler FrameTex { Texture=ArcanaFrame; };
sampler DepthTex { Texture=ArcanaZ; MinFilter=POINT; MagFilter=POINT; MipFilter=POINT; };
static const float2 PixelSize=float2(BUFFER_RCP_WIDTH,BUFFER_RCP_HEIGHT);
static const float Aspect=BUFFER_WIDTH * BUFFER_RCP_HEIGHT;
void Fullscreen(uint id:SV_VertexID,out float4 pos:SV_Position,out float2 uv:TEXCOORD)
{
    uv=float2((id<<1)&2,id&2);
    pos=float4(uv*float2(2,-2)+float2(-1,1),0,1);
}
float3 readRGB(float2 uv){return tex2Dlod(FrameTex,float4(saturate(uv),0,0)).rgb;}
float luma(float3 c){return dot(c,float3(.2126,.7152,.0722));}
float3 unitVector(float3 v){return v*rsqrt(max(dot(v,v),1e-12));}
float border(float2 uv){float2 d=min(uv,1-uv);return min(d.x,d.y);}
float3 linearize(float3 c){return c<=.04045 ? c/12.92 : pow(abs((c+.055)/1.055),2.4);}
float3 encode(float3 c){c=saturate(c);return c<=.0031308 ? 12.92*c : 1.055*pow(abs(c),1./2.4)-.055;}
float noiseCell(float2 p){return frac(52.982*frac(dot(p,float2(.06711,.005837))));}
float smoothNoise(float2 p){
    float2 i=floor(p),f=smoothstep(0.,1.,frac(p));
    return lerp(lerp(noiseCell(i),noiseCell(i+float2(1,0)),f.x),
                lerp(noiseCell(i+float2(0,1)),noiseCell(i+1),f.x),f.y);
}