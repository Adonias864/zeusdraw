using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Security.Cryptography;
using System.Threading;
using System.Windows.Forms;
using System.Drawing;
using Microsoft.Win32;

[assembly: AssemblyTitle("ZeusDraw + ZeusLaser")]
[assembly: AssemblyProduct("ZeusDraw")]
[assembly: AssemblyFileVersion("0.59.0.8")]
[assembly: AssemblyVersion("0.59.0.8")]
namespace ZeusInstaller {
    static class Setup {
        const string BaseHash = "651cd926d0f0663906020043cd643a25d6cfee6761fbe3c9073932077954e1f8";
        const string PluginHash = "8ff671744818c8d824b1f821f70f39e8130cbee65284c02c4f140b8b81f291ad";
        const string SourceHash = "ac922b931ed22e0c3b373c883636b15aba8b2ed3064e02b1e285aba5805729e3";
        const string Reg = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\ZeusDraw";
        static string Root { get { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), @"Programs\ZeusDraw"); } }
        static string Hash(string file) { using (var s = File.OpenRead(file)) using(var sha=SHA256.Create()) return BitConverter.ToString(sha.ComputeHash(s)).Replace("-","").ToLowerInvariant(); }
        static void Verify(string file,string hash) { if (!File.Exists(file) || Hash(file)!=hash) throw new IOException("Arquivo inválido: "+Path.GetFileName(file)); }
        static void Extract(string resource,string path,string sha) {
            using (Stream s=Assembly.GetExecutingAssembly().GetManifestResourceStream(resource)) {
                if(s==null) throw new IOException("Arquivo ausente: "+resource);
                using(var f=new FileStream(path,FileMode.CreateNew)) s.CopyTo(f);
            }
            Verify(path,sha);
        }
        static void Guard() {
            if (!Environment.Is64BitOperatingSystem) throw new IOException("É necessário Windows de 64 bits.");
            foreach(string n in new string[]{"ZeusDraw","LaserGRBL"}) if(Process.GetProcessesByName(n).Length>0) throw new IOException("Feche o ZeusDraw e o ZeusLaser antes de instalar.");
            using(var k=Registry.CurrentUser.OpenSubKey(Reg)) if(k!=null) {
                var path=k.GetValue("InstallLocation") as string;
                if(!string.IsNullOrWhiteSpace(path) && !string.Equals(Path.GetFullPath(path).TrimEnd('\\'),Root.TrimEnd('\\'),StringComparison.OrdinalIgnoreCase)) throw new IOException("Instalação encontrada em outra pasta; nada foi alterado.");
                string v=k.GetValue("DisplayVersion") as string;
                Version parsed;
                if(!string.IsNullOrEmpty(v) && (!Version.TryParse(v,out parsed) || parsed>new Version(0,59,0,8))) throw new IOException("Existe uma versão mais recente ou desconhecida. Não vou substituí-la.");
            }
        }
        static void ReplaceVerified(string staged,string dest,string hash) {
            string temp=dest+".novo-"+Guid.NewGuid().ToString("N");
            try {
                File.Copy(staged,temp);
                Verify(temp,hash);
                if(File.Exists(dest)) File.Replace(temp,dest,null);
                else File.Move(temp,dest);
                Verify(dest,hash);
            } finally { if(File.Exists(temp)) File.Delete(temp); }
        }
        static void Install() {
            Guard();
            string stage=Path.Combine(Path.GetTempPath(),"ZeusDraw-"+Guid.NewGuid().ToString("N"));
            Directory.CreateDirectory(stage);
            try {
                string baseExe=Path.Combine(stage,"base.exe"), plugin=Path.Combine(stage,"LaserGRBL.exe"), source=Path.Combine(stage,"fonte.tar.gz");
                Extract("ZeusBase",baseExe,BaseHash); Extract("ZeusPlugin",plugin,PluginHash); Extract("ZeusFonte",source,SourceHash);
                Guard();
                string dest=Path.Combine(Root,@"LaserGRBL\LaserGRBL.exe");
                string backup=dest+".antes-instalador-"+Guid.NewGuid().ToString("N");
                if(File.Exists(dest) && Hash(dest)!=PluginHash) { File.Copy(dest,backup,false); Verify(backup,Hash(dest)); }
                using(var proc=Process.Start(new ProcessStartInfo(baseExe,"/S"){UseShellExecute=false,CreateNoWindow=true})) {
                    if(proc==null) throw new IOException("Não foi possível iniciar a instalação.");
                    proc.WaitForExit(); if(proc.ExitCode!=0) throw new IOException("Instalação do ZeusDraw não concluída: "+proc.ExitCode);
                }
                Guard();
                using(var k=Registry.CurrentUser.OpenSubKey(Reg)) {
                    if(k==null || !string.Equals(k.GetValue("InstallLocation") as string,Root,StringComparison.OrdinalIgnoreCase)) throw new IOException("A instalação não foi confirmada.");
                }
                if(!File.Exists(Path.Combine(Root,"ZeusDraw.exe")) || !File.Exists(dest)) throw new IOException("Arquivos da instalação não encontrados.");
                // Distribute the corresponding GPL source alongside the modified executable.
                ReplaceVerified(source,Path.Combine(Root,@"LaserGRBL\Codigo-fonte-LaserGRBL-7.14.1-ZeusLaser.tar.gz"),SourceHash);
                ReplaceVerified(plugin,dest,PluginHash);
            } finally { try { Directory.Delete(stage,true); } catch {} }
        }
        [STAThread] static int Main(string[] args) {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            bool silent=Array.IndexOf(args,"/S")>=0;
            if(silent) { try { Install(); return 0; } catch(Exception ex){Console.Error.WriteLine(ex.Message);return 1;} }
            using(var f=new Form()) {
                f.Text="Instalar ZeusDraw"; f.Font=new Font("Segoe UI",10); f.StartPosition=FormStartPosition.CenterScreen;f.FormBorderStyle=FormBorderStyle.FixedDialog; f.MinimizeBox=false;f.MaximizeBox=false;f.ClientSize=new Size(460,255);
                var h=new Label(){Text="ZeusDraw + ZeusLaser",Font=new Font("Segoe UI",19,FontStyle.Bold),AutoSize=true,Location=new Point(22,17)};
                var d=new Label(){Text="Editor 0.59.0.8 • Laser com perfis 1.0.1\n\nA instalação já inclui a escolha Mesa plana ou Rolete. Os valores são específicos da calibração de Adonias.",Location=new Point(24,60),Size=new Size(412,106)};
                var bar=new ProgressBar(){Location=new Point(24,175),Size=new Size(412,15),Style=ProgressBarStyle.Marquee,Visible=false};
                var b=new Button(){Text="Instalar",Location=new Point(304,207),Size=new Size(132,34),FlatStyle=FlatStyle.Flat};
                var cancel=new Button(){Text="Cancelar",Location=new Point(170,207),Size=new Size(120,34),DialogResult=DialogResult.Cancel};
                bool busy=false;int result=0;
                f.FormClosing+=(s,e)=>{if(busy)e.Cancel=true;};
                b.Click+=(s,e)=>{
                    busy=true;b.Enabled=false;cancel.Enabled=false;bar.Visible=true;
                    var t=new Thread(()=>{
                        Exception error=null;try{Install();}catch(Exception ex){error=ex;}
                        f.BeginInvoke((Action)(()=>{
                            busy=false;bar.Visible=false;
                            if(error!=null){result=1;MessageBox.Show(f,error.Message,"Instalação não concluída",MessageBoxButtons.OK,MessageBoxIcon.Error);b.Enabled=true;cancel.Enabled=true;}
                            else { result=0;if(MessageBox.Show(f,"ZeusDraw e ZeusLaser instalados. Abrir o ZeusDraw agora?","Instalação concluída",MessageBoxButtons.YesNo,MessageBoxIcon.Information)==DialogResult.Yes){try{Process.Start(Path.Combine(Root,"ZeusDraw.exe"));}catch{}} f.Close(); }
                        }));
                    });t.IsBackground=true;t.Start();
                };
                f.Controls.AddRange(new Control[]{h,d,bar,b,cancel});f.CancelButton=cancel;f.AcceptButton=b;f.ShowDialog();return result;
            }
        }
    }
}
