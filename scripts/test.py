from stage import *
import tempfile,json,re,os,sys,math
from PIL import Image
fxc=Path(os.environ.get("RESHADE_FXC",build/"ReShade/bin/x64/Release/fxc.exe"))
fx=payload/"Shaders/Arcana.fx"
def run(*args,**options):
    return subprocess.run(args,check=True,**options)
def shaders():
    entries=set(re.findall(r'(?:Vertex|Pixel)Shader=(\w+);',fx.read_text()))
    assert len(entries)==14
    for width,height in [(1920,1080),(2560,1440),(3840,2160)]:
        for key in sorted(entries):
            binary=build/(key+".bin")
            run(fxc,"--width",str(width),"--height",str(height),"--dxbc","-E","F__"+key,"-Fo",binary,fx)
            assert binary.read_bytes()[:4]==b"DXBC"
    run(fxc,"--width","160","--height","90","--hlsl","-Fo",build/"lab.hlsl",fx)
    print("ReShade FX: 42 DXBC binaries OK")
def profiles():
    image=Image.open(payload/"Textures/ArcanaLooks.png")
    assert image.size==(256,160) and image.mode=="RGB"
    (build/"atlas.raw").write_bytes(image.convert("RGBA").tobytes())
    html=(stage/"Arcana Graphics Lab.html").read_text(encoding="utf8")
    config=json.loads(html.split("const config=")[1].split(",atlasURL=")[0])
    unique=set()
    for file in (payload/"Presets").rglob("*.ini"):
        data=file.read_text()
        assert data not in unique
        unique.add(data)
        values=dict(line.split("=") for line in data.split("[Arcana.fx]\n")[1].splitlines())
        assert values.keys()==config["controls"].keys() and values["DepthReady"]=="0"
        for k,v in values.items():
            default,lo,hi,kind=config["controls"][k]
            assert lo<=float(v)<=hi and (kind=="float" or float(v).is_integer())
        assert set(data.splitlines()[0][11:].split(","))<=set(config["order"])
    assert len(unique)==36
    print("Profiles, controls, LUT OK")
    probe=build/"lab_test.html"
    probe.write_text(html.replace("</script>",(root/"tests/visual/lab.js").read_text()+"</script>"),encoding="utf8")
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        chrome=os.environ.get("CHROME",r"C:\Program Files\Google\Chrome\Application\chrome.exe")
        result=run(chrome,"--headless","--disable-gpu","--no-first-run","--disable-background-networking",
                   "--user-data-dir="+temp,"--virtual-time-budget=5000","--dump-dom",probe.as_uri(),
                   capture_output=True,timeout=45)
        assert b"<body>LAB_OK</body>" in result.stdout,result.stdout[-600:]
    print("Lab browser tests OK")
def installer():
    with tempfile.TemporaryDirectory() as temp:
        run(csc,"/nologo","/codepage:65001","/platform:x64","/main:Mock","/out:"+str(build/"Mock.exe"),root/"src/installer/Setup.cs",root/"tests/installer/Mock.cs")
        run(build/"Mock.exe",stage,temp)
if __name__=="__main__":
    prepare()
    installer()
    profiles()
    shaders()
    run(root/'scripts/warp.cmd')

