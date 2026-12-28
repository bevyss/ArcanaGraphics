using System;
using System.IO;
using System.Linq;
using System.Text;
using System.Drawing;
using System.Diagnostics;
using System.Windows.Forms;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Text.RegularExpressions;
using Microsoft.Win32;

class Package {
    public static string Base = AppDomain.CurrentDomain.BaseDirectory;
    public static string Home = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),"ArcanaGraphics");
    public static string Resolve(string path) {
        string dir = Path.GetFullPath(path);
        if (File.Exists(Path.Combine(dir,@"Phoenix\Binaries\Win64\HogwartsLegacy.exe")))
            dir=Path.Combine(dir,@"Phoenix\Binaries\Win64");
        var exe=Path.Combine(dir,"HogwartsLegacy.exe");
        if(!dir.EndsWith(@"\Phoenix\Binaries\Win64",StringComparison.OrdinalIgnoreCase)||!File.Exists(exe))
            throw new Exception("Select game root or Phoenix\\Binaries\\Win64 / Oyun klasörünü seçin.");
        using(var f=new BinaryReader(File.OpenRead(exe))) {
            if(f.ReadUInt16()!=0x5a4d)throw new Exception("Invalid EXE");
            f.BaseStream.Position=60;
            f.BaseStream.Position=f.ReadUInt32();
            if(f.ReadUInt32()!=0x4550||f.ReadUInt16()!=0x8664)throw new Exception("Expected x64 PE");
        }
        return dir;
    }
    public static IEnumerable<string> Discover() {
        var steam=Registry.GetValue(@"HKEY_CURRENT_USER\Software\Valve\Steam","SteamPath",null) as string;
        if(steam!=null){
            var libraries=new List<string>{steam};
            string vdf=Path.Combine(steam,@"steamapps\libraryfolders.vdf");
            if(File.Exists(vdf))foreach(Match m in Regex.Matches(File.ReadAllText(vdf),"\"path\"\\s+\"([^\"]+)\""))
                libraries.Add(m.Groups[1].Value.Replace(@"\\",@"\"));
            foreach(var lib in libraries)yield return Path.Combine(lib,@"steamapps\common\Hogwarts Legacy");
        }
        string epic=Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData),@"Epic\EpicGamesLauncher\Data\Manifests");
        if(Directory.Exists(epic))foreach(var file in Directory.GetFiles(epic,"*.item")){
            var m=Regex.Match(File.ReadAllText(file),"\"InstallLocation\"\\s*:\\s*\"([^\"]+)\"");
            if(m.Success)yield return m.Groups[1].Value.Replace(@"\\",@"\");
        }
    }
    static string Hash(string file){
        using(var h=SHA256.Create())using(var s=File.OpenRead(file))
            return BitConverter.ToString(h.ComputeHash(s)).Replace("-","").ToLowerInvariant();
    }
    const string Record="arcana.files";
    static Dictionary<string,string> Index(string folder){
        var result=new Dictionary<string,string>(StringComparer.OrdinalIgnoreCase);
        foreach(var line in File.ReadAllLines(Path.Combine(folder,Record))){
            if(!Regex.IsMatch(line,@"^[0-9a-f]{64}  (Shaders/[A-Za-z0-9_/]+\.fxh?|Textures/ArcanaLooks\.png|Presets/[A-Za-z0-9_/]+\.ini|Active\.ini)$"))
                throw new Exception("Unsafe manifest / Geçersiz liste");
            result.Add(line.Substring(66),line.Substring(0,64));
        }
        if(!result.ContainsKey("Shaders/Arcana.fx"))throw new Exception("Missing Arcana.fx");
        return result;
    }
    static void CheckPath(string folder,string name){
        for(var d=new FileInfo(Path.Combine(folder,name)); d!=null; ){
            if((Directory.Exists(d.FullName)||File.Exists(d.FullName))&&
               (File.GetAttributes(d.FullName)&FileAttributes.ReparsePoint)!=0)
                throw new Exception("Link / Bağlantı: "+d.FullName);
            if(String.Equals(d.FullName,folder,StringComparison.OrdinalIgnoreCase))break;
            d=new FileInfo(d.DirectoryName);
        }
    }
    static void Copy(string src,string dst){
        Directory.CreateDirectory(Path.GetDirectoryName(dst));
        File.Copy(src,dst,false);
        if(Hash(src)!=Hash(dst))throw new IOException("Copy verification failed");
    }
    public static string Apply(string path,string mode,string profile,bool preview,Action<int> progress){
        var dir=Resolve(path);
        string target=Path.Combine(dir,"ARCANA"),payload=Path.Combine(Base,"Payload");
        string id=BitConverter.ToString(SHA256.Create().ComputeHash(Encoding.UTF8.GetBytes(dir.ToUpperInvariant()))).Replace("-","");
        string store=Path.Combine(Home,id);
        CheckPath(target,Record);
        bool installed=File.Exists(Path.Combine(target,Record));
        if(!installed&&!Directory.Exists(store)&&Directory.Exists(target)&&Directory.EnumerateFileSystemEntries(target).Any())
            throw new Exception("Unmanaged ARCANA folder / Yönetilmeyen klasör");
        var old=installed?Index(target):new Dictionary<string,string>();
        if(mode=="Restore"){
            string latest=Directory.Exists(store)?Directory.GetDirectories(store).Where(x=>File.Exists(Path.Combine(x,"complete"))).OrderByDescending(x=>x).FirstOrDefault():null;
            if(latest==null)throw new Exception("No backup / Yedek yok");
            payload=latest;
        }
        if(!installed&&(mode=="Remove"||mode=="Repair"))throw new Exception("Not installed / Kurulu değil");
        var next=mode=="Remove"?new Dictionary<string,string>():Index(payload);
        var sources=new Dictionary<string,string>();
        foreach(var key in next.Keys){
            CheckPath(payload,key);
            string src=Path.Combine(payload,key);
            if(Hash(src)!=next[key])throw new Exception("Damaged file / Bozuk dosya: "+key);
            sources[key]=src;
        }
        if(mode=="Install"||mode=="Repair"){
            string chosen="Presets/quality/"+profile+".ini";
            sources["Active.ini"]=sources[chosen];
            next["Active.ini"]=next[chosen];
            if(mode=="Repair"&&old.ContainsKey("Active.ini")&&File.Exists(Path.Combine(target,"Active.ini"))){
                sources["Active.ini"]=Path.Combine(target,"Active.ini");
                next["Active.ini"]=Hash(sources["Active.ini"]);
            }
        }
        var names=old.Keys.Union(next.Keys,StringComparer.OrdinalIgnoreCase).ToList();
        var changes=new List<string>();
        foreach(string key in names){
            CheckPath(target,key);
            var dest=Path.Combine(target,key);
            if(File.Exists(dest)&&!old.ContainsKey(key))throw new Exception("Conflict / Çakışma: "+key);
            if(File.Exists(dest)&&Hash(dest)!=old[key])changes.Add(key);
        }
        var hints=new[]{"ReShade.ini","ReShade.log","dxgi.dll","d3d12.dll","d3d11.dll","dinput8.dll","version.dll","reshade-shaders"}.Where(x=>File.Exists(Path.Combine(dir,x))||Directory.Exists(Path.Combine(dir,x)));
        var info=mode+" • "+profile+"\r\n"+target+"\r\nDetected / Bulunan: "+String.Join(", ",hints)+
            "\r\nChanged / Değişmiş (backup): "+String.Join(", ",changes)+"\r\n"+String.Join("\r\n",names.Select(x=>(next.ContainsKey(x)?"Write  ":"Remove  ")+x));
        if(preview)return info;
        if(Process.GetProcessesByName("HogwartsLegacy").Length>0)throw new Exception("Close game / Oyunu kapatın");
        string backup=Path.Combine(store,DateTime.UtcNow.ToString("yyyyMMddHHmmssfffffff"));
        Directory.CreateDirectory(backup);
        var saved=new List<string>();
        foreach(var key in old.Keys){
            string src=Path.Combine(target,key);
            if(!File.Exists(src))continue;
            Copy(src,Path.Combine(backup,key));saved.Add(Hash(src)+"  "+key);
        }
        if(installed){
            Copy(Path.Combine(target,Record),Path.Combine(backup,"prior.txt"));
            File.WriteAllLines(Path.Combine(backup,Record),saved);
            if(saved.Any(x=>x.EndsWith("  Shaders/Arcana.fx")))File.WriteAllText(Path.Combine(backup,"complete"),dir);
        }
        var touched=new List<string>();
        try{
            foreach(string key in names.Concat(new[]{Record})){
                string dest=Path.Combine(target,key);
                if(File.Exists(dest)){
                    if(key!=Record&&!old.ContainsKey(key)||key==Record&&!installed)throw new IOException("Conflict");
                    File.Delete(dest);
                }
                touched.Add(key);
                if(key==Record){
                    if(next.Count>0)File.WriteAllLines(dest,next.Select(kv=>kv.Value+"  "+kv.Key));
                }else if(next.ContainsKey(key)){
                    string src=sources[key]==dest?Path.Combine(backup,key):sources[key];
                    Copy(src,dest);
                }
                progress(touched.Count*100/(names.Count+1));
            }
            File.WriteAllText(Path.Combine(backup,"operation.log"),info);
        }catch{
            foreach(var key in touched.AsEnumerable().Reverse()){
                string dest=Path.Combine(target,key),src=Path.Combine(backup,key==Record?"prior.txt":key);
                if(File.Exists(dest))File.Delete(dest);
                if(File.Exists(src))Copy(src,dest);
            }
            throw;
        }
        return "OK • "+mode+"\r\n"+target+"\r\nBackup / Log: "+backup;
    }
}

class Setup:Form {
    TextBox path=new TextBox(),log=new TextBox();
    ComboBox quality=new ComboBox(),mode=new ComboBox();
    ProgressBar bar=new ProgressBar();
    void Place(Control c,int x,int y,int w,int h){
        c.SetBounds(x,y,w,h);Controls.Add(c);
    }
    Button ActionButton(string title,int x,int y,int w,EventHandler click){
        var b=new Button{Text=title,FlatStyle=FlatStyle.Flat,ForeColor=Color.Wheat};
        b.Click+=click;Place(b,x,y,w,36);return b;
    }
    Setup(){
        Text="ARCANA   •   Graphics Overhaul    0.1.0 Alpha";
        ClientSize=new Size(720,555);BackColor=Color.FromArgb(24,27,30);ForeColor=Color.WhiteSmoke;
        Font=new Font("Segoe UI",10);FormBorderStyle=FormBorderStyle.FixedDialog;MaximizeBox=false;
        Place(new Label{Text="ARCANA     /     Hogwarts Legacy     •     SDR",ForeColor=Color.Wheat,Font=new Font("Georgia",16)},22,18,660,34);
        Place(path,22,66,528,30);
        ActionButton("Browse / Seç",562,60,136,delegate{
            using(var d=new FolderBrowserDialog())if(d.ShowDialog()==DialogResult.OK)path.Text=d.SelectedPath;
        });
        quality.DropDownStyle=mode.DropDownStyle=ComboBoxStyle.DropDownList;
        foreach(var f in Directory.GetFiles(Path.Combine(Package.Base,@"Payload\Presets\quality"),"*.ini"))quality.Items.Add(Path.GetFileNameWithoutExtension(f));
        quality.SelectedItem="Balanced";Place(quality,22,112,204,28);
        mode.Items.AddRange(new[]{"Install / Kur veya güncelle","Repair / Onar","Remove / Kaldır","Restore / Yedeği yükle"});
        mode.SelectedIndex=0;Place(mode,240,112,290,28);
        ActionButton("Preview / Önizle",542,106,156,Run);
        log.Multiline=true;log.ScrollBars=ScrollBars.Both;log.ReadOnly=true;log.WordWrap=false;
        log.BackColor=Color.FromArgb(16,18,21);log.ForeColor=Color.Gainsboro;Place(log,22,160,676,287);
        Place(bar,22,462,676,10);
        ActionButton("ReShade.me",22,490,144,delegate{Process.Start("https://reshade.me/");});
        ActionButton("Apply / Uygula",490,490,208,Run);
        try{path.Text=Package.Discover().FirstOrDefault(x=>File.Exists(Path.Combine(x,@"Phoenix\Binaries\Win64\HogwartsLegacy.exe")))??"";}catch(Exception e){log.Text=e.Message;}
        log.AppendText("\r\nRead INSTALLATION.md • Kurulum rehberini okuyun.\r\nReShade must be configured separately. ReShade ayrıca yapılandırılmalıdır.");
    }
    void Run(object sender,EventArgs e){
        try{
            string cmd=mode.Text.Split(' ')[0];
            bar.Value=0;
            log.Text=Package.Apply(path.Text,cmd,quality.Text,true,x=>{});
            if(((Button)sender).Text.StartsWith("Preview"))return;
            if(MessageBox.Show("Apply listed changes? / Listedeki işlemler uygulansın mı?\nInstall resets Active.ini. / Kurulum Active.ini dosyasını sıfırlar.",cmd,MessageBoxButtons.YesNo)!=DialogResult.Yes)return;
            log.Text=Package.Apply(path.Text,cmd,quality.Text,false,x=>{bar.Value=x;bar.Refresh();});
        }catch(Exception ex){log.Text=ex.Message;}
    }
    [STAThread] static void Main(){
        Application.EnableVisualStyles();
        try{Application.Run(new Setup());}catch(Exception e){MessageBox.Show(e.Message);}
    }
}