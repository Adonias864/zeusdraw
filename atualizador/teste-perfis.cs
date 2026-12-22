using System;
using System.Collections.Generic;
using System.Globalization;
using System.Threading;
using System.Reflection;
using System.Text;
using System.Windows.Forms;
using LaserGRBL;
using LaserGRBL.ComWrapper;

// This serial transport is memory-only: it can never open a real machine.
sealed class MockGrbl : IComWrapper {
    readonly Queue<string> incoming=new Queue<string>();
    readonly Dictionary<int,string> conf=new Dictionary<int,string>{
      {0,"10"},{1,"25"},{2,"0"},{3,"0"},{4,"0"},{5,"0"},{6,"0"},{10,"1"},{11,"0.010"},{12,"0.002"},{13,"0"},
      {20,"0"},{21,"0"},{22,"0"},{23,"0"},{24,"25.000"},{25,"500.000"},{26,"250"},{27,"1.000"},{30,"1000.0"},
      {31,"0.0"},{32,"1"},{100,"80.000"},{101,"80.000"},{102,"250.000"},{110,"500.000"},{111,"500.000"},{112,"500.000"},
      {120,"10.000"},{121,"10.000"},{122,"10.000"},{130,"200.000"},{131,"200.000"},{132,"200.000"}};
    bool opened;
    public int Writes;
    public int MotionCommands;
    public string ReadY { get { lock(incoming) return conf[101]; } }
    public bool IsOpen {get {lock(incoming) return opened;}}
    public void Configure(params object[] p){}
    public void Open(){lock(incoming){opened=true; incoming.Enqueue("Grbl 1.1h ['$' for help]"); Monitor.PulseAll(incoming);}}
    public void Close(bool auto){lock(incoming){opened=false; Monitor.PulseAll(incoming);}}
    public bool HasData(){lock(incoming)return incoming.Count>0;}
    public string ReadLineBlocking(){lock(incoming){while(opened&&incoming.Count==0)Monitor.Wait(incoming,100); if(incoming.Count>0)return incoming.Dequeue(); throw new System.IO.EndOfStreamException();}}
    public void Write(byte b){lock(incoming){if(b==63)incoming.Enqueue("<Idle|MPos:0.000,0.000,0.000|FS:0,0|WCO:0.000,0.000,0.000>"); else if(b==24)incoming.Enqueue("Grbl 1.1h ['$' for help]");Monitor.PulseAll(incoming);}}
    public void Write(byte[] a){if(a.Length==1)Write(a[0]);else Write(Encoding.ASCII.GetString(a));}
    public void Write(string s){
       s=s.Trim();
       lock(incoming){
           if(s=="$$"){foreach(var kv in conf)incoming.Enqueue("$"+kv.Key+"="+kv.Value);}
           else if(s.StartsWith("$101=")){Writes++; conf[101]=s.Substring(5);}
           else if(s=="$I"){incoming.Enqueue("[VER:1.1h.20190825:]");incoming.Enqueue("[OPT:V,15,128]");}
           else if(s.StartsWith("G0")||s.StartsWith("G1")||s.StartsWith("M3")||s.StartsWith("M4")||s.StartsWith("$J"))MotionCommands++;
           incoming.Enqueue("ok");
           Monitor.PulseAll(incoming);
       }
    }
}
sealed class CoreForTest : GrblCore {
    public CoreForTest(Control c, MockGrbl m):base(c,null,null){com=m;}
}
class Smoke {
    static void Assert(bool check, string text) {
        if (!check) throw new Exception("FALHOU: " + text);
        Console.WriteLine("OK: " + text);
    }
    static void WaitIdle(GrblCore c) {
        var end = DateTime.UtcNow.AddSeconds(20);
        while (DateTime.UtcNow < end) {
            if (c.ZeusCanApplyYProfile && c.GrblVersion != null) return;
            Thread.Sleep(20);
        }
        throw new Exception("Controlador virtual não ficou pronto: " + c.MachineStatus);
    }
    [STAThread] static void Main(){int result=Run(); Console.WriteLine("RETORNO="+result); Environment.Exit(result);}
    static int Run() {
        GrblCore c = null;
        Type logger=null;
        try {
            var asm=typeof(GrblCore).Assembly;
            var pg = asm.GetType("LaserGRBL.Program",true);
            pg.GetField("DesignTime",BindingFlags.Static|BindingFlags.Public).SetValue(null,false);
            var version = pg.GetProperty("CurrentVersion",BindingFlags.Static|BindingFlags.Public);
            version.GetSetMethod(true).Invoke(null,new object[]{asm.GetName().Version});
            logger=asm.GetType("LaserGRBL.Logger",true);
            logger.GetMethod("Start", BindingFlags.Static|BindingFlags.NonPublic).Invoke(null,null);
            using (var control = new Control()) {
                var mock=new MockGrbl();
                c = new CoreForTest(control,mock);
                c.OpenCom();
                WaitIdle(c);
                c.ZeusRequireYProfile(80m);
                Assert(c.ZeusProfilePending && !c.JogEnabled,"movimento bloqueado antes de confirmar");
                c.ZeusApplyYProfile(80m,57.866m,80m);
                Assert(!c.ZeusProfilePending && mock.Writes==0 && GrblCore.Configuration.ResolutionY==80m,"mesa já calibrada não regrava EEPROM");
                c.ZeusRequireYProfile(57.866m);
                c.ZeusApplyYProfile(80m,57.866m,57.866m);
                Assert(!c.ZeusProfilePending && mock.Writes==1 && mock.ReadY=="57.866" && GrblCore.Configuration.ResolutionY==57.866m,"mesa para rolete");
                c.ZeusRequireYProfile(80m);
                c.ZeusApplyYProfile(80m,57.866m,80m);
                Assert(!c.ZeusProfilePending && mock.Writes==2 && mock.ReadY=="80.000" && GrblCore.Configuration.ResolutionY==80m,"rolete para mesa");
                c.ZeusRequireYProfile(58m);
                bool rejected=false;
                try { c.ZeusApplyYProfile(81m,58m,58m); } catch (InvalidOperationException) { rejected=true; }
                Assert(rejected && c.ZeusProfilePending && mock.Writes==2 && mock.ReadY=="80.000","valor inesperado recusado sem alterar");
                Assert(mock.MotionCommands==0,"nenhum comando de movimento ou laser");
                c.CloseCom(true);
                Assert(c.ZeusProfilePending,"pendente após desconectar");
            }
            return 0;
        } catch (Exception ex) {
            Console.Error.WriteLine(ex);
            return 1;
        } finally {
            if(c!=null && c.IsConnected) c.CloseCom(true);
            if(logger!=null) logger.GetMethod("Stop", BindingFlags.Static|BindingFlags.NonPublic).Invoke(null,null);
        }
    }
}
