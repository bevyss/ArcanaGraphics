// Offline software rasterizer. No game process, hooks or runtime DLL installation.
#include <d3d11.h>
#include <d3dcompiler.h>
#include <wrl/client.h>
#include <fstream>
#include <vector>
#include <string>
#include <iostream>
#include <cmath>
#include <algorithm>
#include <map>
#pragma comment(lib,"d3d11.lib")
#pragma comment(lib,"d3dcompiler.lib")
using Microsoft::WRL::ComPtr;
constexpr int W=160,H=90;
struct Pixel {float r,g,b,a;};
using Buffer=std::vector<Pixel>;
ComPtr<ID3D11Device> device;
ComPtr<ID3D11DeviceContext> ctx;
void require(bool ok,const std::string& msg){if(!ok){std::cerr<<msg<<"\n";exit(1);}}
void check(HRESULT hr){require(SUCCEEDED(hr),"D3D "+std::to_string(hr));}
ComPtr<ID3DBlob> compile(std::string entry,bool vs=false){
    ComPtr<ID3DBlob> data,errors;
    HRESULT hr=D3DCompileFromFile(L"lab.hlsl",nullptr,nullptr,("F__"+entry).c_str(),vs?"vs_5_0":"ps_5_0",
                                 D3DCOMPILE_ENABLE_STRICTNESS,0,&data,&errors);
    if(errors)std::cerr<<(const char*)errors->GetBufferPointer();
    check(hr);return data;
}
D3D11_TEXTURE2D_DESC desc(int w,int h){
    D3D11_TEXTURE2D_DESC d={};
    d.Width=w;d.Height=h;d.MipLevels=d.ArraySize=d.SampleDesc.Count=1;
    d.Format=DXGI_FORMAT_R32G32B32A32_FLOAT;return d;
}
void bind(int slot,int w,int h,const void* data,bool lut=false){
    auto d=desc(w,h);d.BindFlags=D3D11_BIND_SHADER_RESOURCE;
    if(lut)d.Format=DXGI_FORMAT_R8G8B8A8_UNORM;
    D3D11_SUBRESOURCE_DATA input={data,UINT(w*(lut?4:16)),0};
    ComPtr<ID3D11Texture2D> t;check(device->CreateTexture2D(&d,&input,&t));
    ComPtr<ID3D11ShaderResourceView> view;check(device->CreateShaderResourceView(t.Get(),nullptr,&view));
    ctx->PSSetShaderResources(slot,1,view.GetAddressOf());
}
std::map<std::string,float> values;
Buffer render(std::string name,int w=W,int h=H){
    static std::map<std::string,ComPtr<ID3DBlob>> cache;
    if(!cache.count(name))cache[name]=compile(name);
    auto code=cache[name];
    ComPtr<ID3D11PixelShader> shader;
    check(device->CreatePixelShader(code->GetBufferPointer(),code->GetBufferSize(),nullptr,&shader));
    ctx->PSSetShader(shader.Get(),nullptr,0);
    ComPtr<ID3D11ShaderReflection> reflection;
    check(D3DReflect(code->GetBufferPointer(),code->GetBufferSize(),IID_PPV_ARGS(&reflection)));
    auto globals=reflection->GetConstantBufferByName("_Globals");
    D3D11_SHADER_BUFFER_DESC cb={};
    if(SUCCEEDED(globals->GetDesc(&cb))){
        std::vector<char> bytes(cb.Size,0);
        for(UINT i=0;i<cb.Variables;i++){
            auto var=globals->GetVariableByIndex(i);
            D3D11_SHADER_VARIABLE_DESC vd;check(var->GetDesc(&vd));
            D3D11_SHADER_TYPE_DESC type;check(var->GetType()->GetDesc(&type));
            float v=values[std::string(vd.Name).substr(3)];
            int n=int(v);
            if(type.Type==D3D_SVT_FLOAT)memcpy(&bytes[vd.StartOffset],&v,4);
            else memcpy(&bytes[vd.StartOffset],&n,4);
        }
        D3D11_BUFFER_DESC bd={};bd.ByteWidth=cb.Size;bd.BindFlags=D3D11_BIND_CONSTANT_BUFFER;
        D3D11_SUBRESOURCE_DATA src={bytes.data(),0,0};
        ComPtr<ID3D11Buffer> constants;check(device->CreateBuffer(&bd,&src,&constants));
        ctx->PSSetConstantBuffers(0,1,constants.GetAddressOf());
    }
    auto d=desc(w,h);d.BindFlags=D3D11_BIND_RENDER_TARGET;
    ComPtr<ID3D11Texture2D> target,stage;
    check(device->CreateTexture2D(&d,nullptr,&target));
    ComPtr<ID3D11RenderTargetView> view;check(device->CreateRenderTargetView(target.Get(),nullptr,&view));
    ctx->OMSetRenderTargets(1,view.GetAddressOf(),nullptr);
    D3D11_VIEWPORT vp={0,0,float(w),float(h),0,1};ctx->RSSetViewports(1,&vp);
    ctx->Draw(3,0);
    d.BindFlags=0;d.Usage=D3D11_USAGE_STAGING;d.CPUAccessFlags=D3D11_CPU_ACCESS_READ;
    check(device->CreateTexture2D(&d,nullptr,&stage));ctx->CopyResource(stage.Get(),target.Get());
    D3D11_MAPPED_SUBRESOURCE m;check(ctx->Map(stage.Get(),0,D3D11_MAP_READ,0,&m));
    Buffer out(w*h);
    for(int y=0;y<h;y++)memcpy(&out[y*w],(char*)m.pData+y*m.RowPitch,w*16);
    ctx->Unmap(stage.Get(),0);
    for(auto p:out)for(auto f:{p.r,p.g,p.b,p.a})require(std::isfinite(f)&&f>=-.0001f&&f<=(w==1?10001.f:1.001f),name+" invalid value");
    return out;
}
int main(){
    check(D3D11CreateDevice(nullptr,D3D_DRIVER_TYPE_WARP,nullptr,0,nullptr,0,D3D11_SDK_VERSION,&device,nullptr,&ctx));
    auto code=compile("Fullscreen",true);
    ComPtr<ID3D11VertexShader> vs;check(device->CreateVertexShader(code->GetBufferPointer(),code->GetBufferSize(),nullptr,&vs));
    ctx->VSSetShader(vs.Get(),nullptr,0);ctx->IASetPrimitiveTopology(D3D11_PRIMITIVE_TOPOLOGY_TRIANGLELIST);
    for(int i=0;i<2;i++){
        D3D11_SAMPLER_DESC sd={};sd.AddressU=sd.AddressV=sd.AddressW=D3D11_TEXTURE_ADDRESS_CLAMP;
        sd.Filter=i?D3D11_FILTER_MIN_MAG_MIP_POINT:D3D11_FILTER_MIN_MAG_MIP_LINEAR;
        sd.MaxLOD=D3D11_FLOAT32_MAX;
        ComPtr<ID3D11SamplerState> s;check(device->CreateSamplerState(&sd,&s));ctx->PSSetSamplers(i,1,s.GetAddressOf());
    }
    std::ifstream preset("ARCANA/Payload/Presets/quality/Rainy_Night.ini");
    std::string line;
    while(std::getline(preset,line))if(line=="[Arcana.fx]")break;
    while(std::getline(preset,line)){
        auto i=line.find('=');values[line.substr(0,i)]=std::stof(line.substr(i+1));
    }
    require(values["RainMode"]==3,"preset missing");
    Buffer frame(W*H),depth(W*H);
    for(int y=0;y<H;y++)for(int x=0;x<W;x++){
        float slope=(y+.5f-H*.5f)*1.1547005f/H;
        float z=slope>0?(std::min)(12.f,1.5f/slope):12.f;
        float raw=(.1f/z-.0001f)/.9999f;
        depth[y*W+x]={raw,0,0,1};
        frame[y*W+x]=x>65&&x<93&&y>24&&y<49?Pixel{1,.96f,.8f,1}:Pixel{.25f,.22f,.2f,1};
    }
    bind(0,W,H,frame.data());bind(1,W,H,depth.data());
    std::vector<char> lut(256*160*4);
    require(bool(std::ifstream("atlas.raw",std::ios::binary).read(lut.data(),lut.size())),"lut");
    bind(4,256,160,lut.data(),true);
    auto off=render("SurfacePS");
    require(fabs(off[0].r-.25f)<.001,"depth lock");
    values["DepthReady"]=1;values["Pools"]=.6f;values["FrameTime"]=16;
    auto surface=render("SurfacePS");
    require(surface[80*W+15].r<.25f && surface[80*W+80].r>.25f,"wet shading and lamp reflection");
    for(int mode=1;mode<=14;mode++){
        values["DebugMode"]=float(mode);
        auto debug=render("DebugPS");
        if(mode==1)require(fabs(debug[0].r-.2f)<.002,"view depth");
        if(mode==2)require(debug[80*W+80].g>.99f,"ground normal");
        if(mode==3||mode==4)require(debug[80*W+80].r>.4f&&debug[20*W+80].r<.01,"mask");
        if(mode==7)require(std::any_of(debug.begin(),debug.end(),[](Pixel p){return p.r>.3f;}),"SSR hit");
    }
    auto half=render("ExtractPS",W/2,H/2);bind(2,W/2,H/2,half.data());
    auto quarter=render("SpreadPS",W/4,H/4);bind(3,W/4,H/4,quarter.data());
    require(render("BloomPS")[36*W+64].r>.25,"bloom missing");
    Pixel blank={};bind(6,1,1,&blank);
    auto focus=render("FocusPS",1,1);bind(5,1,1,focus.data());
    require(fabs(render("RememberPS",1,1)[0].r-12)<.01,"focus");
    bind(8,1,1,&blank);
    auto meter=render("MeterPS",1,1);bind(7,1,1,meter.data());
    require(render("HistoryPS",1,1)[0].r>1&&render("AdaptPS")[0].r>.25,"adaptation");
    values["MaxBlur"]=32;values["FStop"]=1;values["FocalLength"]=135;
    render("LensPS");render("DetailPS");
    require(fabs(render("ColorPS")[0].r-.25f)>.001,"color");
    std::cout<<"WARP OK: all passes, 14 debug views, synthetic plane and wall\n";
}

