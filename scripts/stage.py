from pathlib import Path
import shutil,hashlib,subprocess
root=Path(__file__).resolve().parents[1]
build=root/"build"
stage=build/"ARCANA"
payload=stage/"Payload"
csc=Path(r'C:\Windows\Microsoft.NET\Framework64\v4.0.30319\csc.exe')
def manifest(folder,name):
    out=folder/name
    out.write_text("".join(hashlib.sha256(p.read_bytes()).hexdigest()+"  "+p.relative_to(folder).as_posix()+"\n"
                    for p in sorted(folder.rglob("*")) if p.is_file() and p!=out),encoding="utf8")
def prepare():
    subprocess.run(["python",root/"scripts/generate.py"],check=True)
    if stage.exists():
        assert stage.resolve()==root/"build"/"ARCANA"
        shutil.rmtree(stage)
    for src,dst in [("src/shaders","Shaders"),("assets/luts","Textures"),("presets","Presets")]:
        shutil.copytree(root/src,payload/dst)
    manifest(payload,"arcana.files")
    subprocess.run([csc,"/nologo","/codepage:65001","/target:winexe","/optimize+","/out:"+str(stage/"ArcanaSetup.exe"),root/"src/installer/Setup.cs"],check=True)
    shutil.copy(root/"Arcana Graphics Lab.html",stage)
if __name__=="__main__":prepare()

