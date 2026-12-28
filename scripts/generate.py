"""Single source of truth for ReShade UI, Lab parameters and release presets."""
from pathlib import Path
import json
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
def write(path, data):
    target = ROOT/path
    target.parent.mkdir(parents=True,exist_ok=True)
    target.write_text(data,encoding="utf8")

looks = ["Natural","Photorealistic","Cinematic","Dark Fantasy","Hogwarts Nights",
         "Golden Hour","Rainy London","Winter","Magical Atmosphere","True Colors"]
# RGB gain, shadow tint and contrast. Last slot is identity for calibration.
coefficients=[
    (1.01,1,.99, .004,.003,.002,1.01),(1,.995,.99,.006,.006,.008,1.04),
    (1.04,1,.96,-.01,.008,.026,1.07),(.95,.955,.99,.01,0,.022,1.1),
    (1.03,.975,.945,-.009,.009,.038,1.08),(1.06,1,.91,.023,.008,.002,1.02),
    (.97,1,1.025,-.005,.016,.03,1.045),(.975,1,1.04,.01,.019,.032,.99),
    (1.03,.995,1.025,.023,.003,.033,1.04),(1,1,1,0,0,0,1)]
atlas=Image.new("RGB",(256,160))
for row,coeff in enumerate(coefficients):
    for b in range(16):
        for g in range(16):
            for r in range(16):
                rgb=[r/15,g/15,b/15]
                def channel(i,x):
                    v=((x-.45)*coeff[6]+.45)*coeff[i]+(1-sum(rgb)/3)**2*coeff[i+3]
                    return round(255*min(1,max(0,v)))
                atlas.putpixel((16*b+r,row*16+g),tuple(channel(i,x) for i,x in enumerate(rgb)))
(ROOT/"assets/luts").mkdir(parents=True,exist_ok=True)
atlas.save(ROOT/"assets/luts/ArcanaLooks.png")

groups={
"01 Depth / Derinlik":"""DepthReady false
ReverseZ true
FlipY false
NearPlane .1 .01 1
FarPlane 1000 20 10000
VerticalFov 60. 30 110
DepthRange 60. 1 500""",
"02 Light / Isik":"""AO .32 0 1
Bounce .0 0 1
Radius .65 .05 3
LightSamples 8 4 32""",
"03 Reflection / Yansima":"""SSR .0 0 1
DistanceLimit 32. 2 100
TraceLength 14. 1 50
RaySteps 20 6 80
RefineSteps 4 0 8
Thickness .18 .01 1
Roughness .45 0 1
Denoise .65 0 1
EdgeFade .09 .01 .4
FresnelPower 3. 1 8""",
"04 Rain / Yagmur":"""RainMode 0 0 6
CustomRain .5 0 1
Pools .0 0 1
Ripple .18 0 .6""",
"05 Atmosphere / Sis":"""FogDensity .0 0 .03
FogWarmth .0 -1 1
FogStart 12. 0 100""",
"06 Bloom / Parlama":"""Bloom .15 0 1
Threshold .62 .2 1
Knee .16 .01 .4
BloomRadius 6. 3 14""",
"07 Camera / Kamera":"""FocusMode 1 0 3
ManualFocus 4. .2 150
FocusX .5 0 1
FocusY .5 0 1
FocusRadius 6. 0 40
FocusSpeed 5. .1 20
FocalLength 45. 16 135
FStop 3.5 1 22
NearBlur .5 0 1
FarBlur 1. 0 1
MaxBlur 8. 1 32
Blades 6 3 12
Curvature .65 0 1
Rotation .0 0 6.28
Squeeze 1. .45 2
Highlights .6 0 3
LensSamples 20 6 80""",
"08 Color / Renk":"""Exposure .0 -2 2
Temperature .0 -1 1
Tint .0 -1 1
Contrast 1.02 .75 1.3
Saturation .99 0 1.5
Vibrance .035 -.5 .5
Lift .001 0 .025
RollOff .18 0 1
SkinProtect .55 0 1
Look 0 0 9
LookMix .45 0 1""",
"09 Detail / Detay":"""Sharpen .18 0 1
Vignette .0 0 .5
Dither .0 0 1""",
"09b Adaptation / Goz":"""MeterTarget .16 .04 .4
AdaptAmount .35 0 1
AdaptSpeed 1.6 .1 8
AdaptLimit .35 .01 1""",
"10 Debug / Inceleme":"DebugMode 1 1 14"}
items={"RainMode":["Dry","Slightly Wet","Wet","Heavy Rain","Storm","After Rain","Custom"],
       "FocusMode":["Manual","Center","Point","Mouse"],"Look":looks}
tips={"DepthReady":"Verify Debug depth first / Once derinligi kontrol et",
      "Pools":"Camera-relative experiment / Kamera ile kayabilir",
      "Sharpen":"Set to zero with game sharpening / Cift keskinlestirmeden kacin",
      "VerticalFov":"Simulated vertical degrees / Tahmini dikey aci",
      "SSR":"Screen space only / Yalniz ekranda gorunen kaynaklar",
      "DebugMode":"1 Depth | 2 Normal | 3 Ground | 4 Wet | 5 Pool | 6 AO | 7 Hit | 8 Bloom | 9 EV | 10 Focus | 11 CoC | 12 Y | 13 Clip | 14 Peaking"}
controls={}
lines=[]
for group,block in groups.items():
    for row in block.splitlines():
        key,value,*bounds=row.split()
        kind="bool" if not bounds else ("float" if "." in value else "int")
        initial=int(value=="true") if not bounds else float(value) if kind=="float" else int(value)
        tags=f'ui_category="{group}";'
        if key in tips: tags+=f' ui_tooltip="{tips[key]}";'
        if key in items:
            labels="".join(x+"\\0" for x in items[key])
            tags+=f' ui_type="combo"; ui_items="{labels}";'
        elif bounds:
            step=1 if kind=="int" else (.0005 if float(bounds[1])<.1 else .01 if float(bounds[1])<10 else .1)
            tags+=f' ui_type="slider"; ui_min={bounds[0]}; ui_max={bounds[1]}; ui_step={step};'
        controls[key]=[initial,*map(float,bounds or [0,1]),kind]
        lines.append(f'uniform {kind} {key} <{tags}> = {value};')
write("src/shaders/core/Controls.fxh","\n".join(lines)+"\n")

order=["Arcana"+name+"@Arcana.fx" for name in ("Surface","Bloom","ADOF","Color","Detail","Adapt","Debug")]
profiles={}
def preset(folder,name,params,lens=False):
    current={k:v[0] for k,v in controls.items()}
    current.update(params)
    assert current.keys()==controls.keys()
    active=[v for i,v in enumerate(order) if i in (3,4) or i==0 and any(current[k] for k in ("AO","SSR","FogDensity","Bounce","RainMode")) or i==1 and current["Bloom"] or i==2 and lens]
    sorting=order[:3]+[order[5]]+order[3:5]+order[6:]
    header="Techniques="+",".join(active)+"\nTechniqueSorting="+",".join(sorting)
    data=header+"\nKeyArcanaADOF@Arcana.fx=118,0,0,0\n\n[Arcana.fx]\n"
    write("presets/"+folder+"/"+name+".ini",data+"".join(f"{k}={v}\n" for k,v in current.items()))
    profiles[name]=current

keys="AO LightSamples Bounce SSR RaySteps RefineSteps RainMode FogDensity Bloom Look LookMix Contrast Sharpen LensSamples MaxBlur Vignette".split()
for row in """Performance 0 4 0 0 8 1 0 0 0 0 .2 1.01 .14 8 4 0
Balanced .32 8 0 0 20 4 0 0 .15 0 .45 1.02 .18 20 8 0
High .4 12 .1 .35 24 4 0 .0006 .18 1 .4 1.02 .2 24 10 0
Ultra .44 16 .16 .55 36 5 0 .0008 .2 1 .55 1.02 .21 32 12 .035
Extreme .48 28 .18 .68 64 7 0 .001 .22 1 .6 1.03 .22 56 14 .04
Cinematic .38 16 .14 .5 32 5 0 .002 .25 2 .7 1.025 .09 36 15 .16
Photorealistic .3 16 .08 .42 36 5 0 .0007 .13 1 .65 1.01 .16 28 9 .02
Photography .4 24 .16 .65 56 6 0 .001 .19 8 .4 1.015 .13 64 20 .08
Rainy_Night .36 16 .12 .92 48 6 3 .003 .31 6 .73 1.02 .12 32 12 .1
Dark_Fantasy .46 12 .08 .3 28 4 1 .004 .21 3 .7 1.04 .15 24 10 .14
Vanilla_Plus 0 4 0 0 8 1 0 0 .06 9 0 1 .1 10 5 0
Custom .22 10 .05 .22 18 3 0 .0003 .12 8 .25 1 .16 16 6 .02""".splitlines():
    name,*values=row.split()
    params=dict(zip(keys,map(json.loads,[("0"+x if x.startswith(".") else x) for x in values]),strict=True))
    preset("quality",name,params,name in ("Cinematic","Photography"))

for row in """Clear 0 0 0 0 0
Sunny .0004 .35 .12 0 0
Cloudy .0012 -.3 -.04 0 1
Overcast .002 -.42 -.09 0 6
Foggy .012 -.1 .04 0 6
Light_Rain .002 -.2 -.04 1 6
Heavy_Rain .004 -.36 -.13 3 6
Thunderstorm .006 -.45 -.25 4 4
Snow .007 -.25 .14 0 7
Winter .003 -.34 .06 0 7
Autumn .0018 .32 0 0 5
Spring .001 .08 .08 0 8
Summer .0005 .26 .05 0 1
Sunrise .004 .45 .04 0 5
Sunset .002 .63 -.06 0 5
Midnight .0015 -.5 -.32 0 4""".splitlines():
    name,density,warm,ev,rain,look=row.split()
    preset("weather",name,dict(FogDensity=float(density),FogWarmth=float(warm),Exposure=float(ev),
           RainMode=int(rain),SSR=.78 if int(rain) else 0,Look=int(look),Temperature=float(warm),LookMix=.65))
for row in """Gameplay 28 8 4 1
Cinematic 50 2.8 14 1
Portrait 85 2 19 1
Landscape 24 11 5 1
Close_Up 65 2.4 22 1
Photography 58 2 20 1
Anamorphic 55 2.2 17 .58
Dialogue 48 3.2 10 1""".splitlines():
    name,f,stop,blur,squeeze=row.split()
    preset("photography","Camera_"+name,dict(FocalLength=float(f),FStop=float(stop),MaxBlur=float(blur),
           Squeeze=float(squeeze),LensSamples=40,Look=2,LookMix=.32),name!="Gameplay")

import base64
lab=ROOT/"src/configurator"
config=json.dumps(dict(controls=controls,profiles=profiles,looks=looks,order=order))
image=base64.b64encode((ROOT/"assets/luts/ArcanaLooks.png").read_bytes()).decode()
if (lab/"Lab.html").exists():
    write("Arcana Graphics Lab.html",(lab/"Lab.html").read_text(encoding="utf8")
          .replace("/*CONFIG*/",config).replace("/*ATLAS*/",image)
          .replace("/*CODE*/",(lab/"lab.js").read_text(encoding="utf8")))

