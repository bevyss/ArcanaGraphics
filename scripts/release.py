"""Run the release gate and assemble only allow-listed runtime content."""
from stage import *
import zipfile,sys,tempfile
version="0.1.0-alpha"
subprocess.run([sys.executable,root/"scripts/test.py"],check=True)
for doc in ["README.md","INSTALLATION.md","TESTING.md","CHANGELOG.md","FEATURES.md","COMPATIBILITY.md",
            "ROADMAP.md","THIRD_PARTY_LICENSES.md","docs/RESEARCH.md","engine/compatibility/UE427.md"]:
    (stage/doc).parent.mkdir(exist_ok=True,parents=True)
    shutil.copy(root/doc,stage/doc)
manifest(stage,"SHA256SUMS.txt")
out=root/"releases"
out.mkdir(exist_ok=True)
base="ARCANA-Graphics-Overhaul-v"+version
def checksum(path):
    text=hashlib.sha256(path.read_bytes()).hexdigest()+"  "+path.name+"\n"
    (out/(path.name+".sha256")).write_text(text,encoding="ascii")
    print(text.strip())
def verify(folder):
    checks=(folder/"SHA256SUMS.txt").read_text().splitlines()
    assert len(checks)==sum(p.is_file() for p in folder.rglob("*"))-1
    for row in checks:
        digest,name=row.split("  ",1)
        assert hashlib.sha256((folder/name).read_bytes()).hexdigest()==digest
        assert not name.lower().endswith(".dll")
    print(len(checks),"verified files plus manifest")
archive=out/(base+".zip")
with zipfile.ZipFile(archive,"w",zipfile.ZIP_DEFLATED,compresslevel=9) as z:
    for p in sorted(stage.rglob("*")):
        if p.is_file():z.write(p,p.relative_to(build))
with tempfile.TemporaryDirectory() as tmp,zipfile.ZipFile(archive) as z:
    assert z.testzip() is None
    z.extractall(tmp)
    verify(Path(tmp)/"ARCANA")
    subprocess.run([build/"Mock.exe",Path(tmp)/"ARCANA",Path(tmp)/"Mock Game"],check=True)
checksum(archive)
rar=Path(r"C:\Program Files\WinRAR\Rar.exe")
if rar.exists():
    with tempfile.TemporaryDirectory() as tmp:
        path=Path(tmp)/(base+".rar")
        subprocess.run([rar,"a","-idq","-r",path,"ARCANA"],cwd=build,check=True)
        subprocess.run([rar,"t","-idq",path],check=True)
        subprocess.run([rar,"x","-idq",path],cwd=tmp,check=True)
        verify(Path(tmp)/"ARCANA")
        shutil.copy(path,out)
        checksum(out/path.name)
