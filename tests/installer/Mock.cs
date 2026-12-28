using System;
using System.IO;
using System.Linq;
class Mock {
    static void Expect(bool value){if(!value)throw new Exception("Assertion failed");}
    static void Reject(Action action){
        try{action();}catch{return;}
        throw new Exception("Expected rejection");
    }
    public static void Main(string[] args){
        Package.Base=args[0];
        var root=args[1];
        Package.Home=Path.Combine(root,"Backups");
        var dir=Path.Combine(root,@"Phoenix\Binaries\Win64");
        Directory.CreateDirectory(dir);
        var exe=Path.Combine(dir,"HogwartsLegacy.exe");
        File.WriteAllText(exe,"wrong");
        Reject(()=>Package.Resolve(root));
        File.Copy(typeof(Mock).Assembly.Location,exe,true);
        var foreign=Path.Combine(dir,"dxgi.dll");
        File.WriteAllText(foreign,"other");
        var target=Path.Combine(dir,"ARCANA");
        string active=Path.Combine(target,"Active.ini"),fx=Path.Combine(target,@"Shaders\Arcana.fx");
        Action<string> run=mode=>Package.Apply(root,mode,"Balanced",false,x=>{});
        Expect(Package.Apply(dir,"Install","Balanced",true,x=>{}).Contains("dxgi.dll"));
        Expect(!Directory.Exists(target));
        Directory.CreateDirectory(target);File.WriteAllText(active,"unowned");
        Reject(()=>run("Install"));Expect(File.ReadAllText(active)=="unowned");
        File.Delete(active);
        run("Install");
        var original=File.ReadAllText(fx);
        File.WriteAllText(active,"custom");
        File.WriteAllText(fx,"changed");
        Reject(()=>Package.Apply(root,"Install","High",false,x=>{if(x>=80)throw new IOException("test");}));
        Expect(File.ReadAllText(fx)=="changed"&&File.ReadAllText(active)=="custom");
        run("Repair");
        Expect(File.ReadAllText(fx)==original&&File.ReadAllText(active)=="custom");
        run("Install");Expect(File.ReadAllText(active)!="custom");
        run("Restore");Expect(File.ReadAllText(active)=="custom");
        run("Remove");Expect(!File.Exists(fx)&&File.Exists(exe));
        run("Restore");Expect(File.ReadAllText(fx)==original);
        var untouched=Path.Combine(target,"notes.txt");File.WriteAllText(untouched,"keep");
        run("Remove");Expect(File.Exists(untouched)&&File.ReadAllText(foreign)=="other");
        Console.WriteLine("Mock installer OK");
    }
}