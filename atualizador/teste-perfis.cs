using System;
using System.Threading;
using System.Reflection;
using System.Windows.Forms;
using LaserGRBL;
using LaserGRBL.ComWrapper;
class Smoke {
    static void Assert(bool check, string text) {
        if (!check) throw new Exception("FALHOU: " + text);
        Console.WriteLine("OK: " + text);
    }
    static void WaitIdle(GrblCore c) {
        var end = DateTime.UtcNow.AddSeconds(20);
        while (DateTime.UtcNow < end) {
            Application.DoEvents();
            if (c.ZeusCanApplyYProfile && c.GrblVersion != null) return;
            Thread.Sleep(20);
        }
        throw new Exception("Emulador não ficou pronto: " + c.MachineStatus);
    }
    [STAThread] static int Main() {
        GrblCore c = null;
        try {
            var asm=typeof(GrblCore).Assembly;
            var pg = asm.GetType("LaserGRBL.Program",true);
            pg.GetField("DesignTime",BindingFlags.Static|BindingFlags.Public).SetValue(null,false);
            var version = pg.GetProperty("CurrentVersion",BindingFlags.Static|BindingFlags.Public);
            version.GetSetMethod(true).Invoke(null,new object[]{asm.GetName().Version});
            var logger=asm.GetType("LaserGRBL.Logger",true);
            logger.GetMethod("Start", BindingFlags.Static|BindingFlags.NonPublic).Invoke(null,null);
            Application.EnableVisualStyles();
            using (var control = new Control()) {
                var handle = control.Handle;
                c = new GrblCore(control,null,null);
                c.Configure(WrapperType.Emulator);
                c.OpenCom();
                WaitIdle(c);
                c.ZeusRequireYProfile(80m);
                Assert(c.ZeusProfilePending && !c.JogEnabled,"movimento bloqueado antes de confirmar");
                c.ZeusApplyYProfile(250m,80m,80m);
                Assert(!c.ZeusProfilePending && GrblCore.Configuration.ResolutionY==80m,"perfil inicial 80");
                c.ZeusRequireYProfile(57.866m);
                c.ZeusApplyYProfile(80m,57.866m,57.866m);
                Assert(!c.ZeusProfilePending && GrblCore.Configuration.ResolutionY==57.866m,"mesa para rolete");
                c.ZeusRequireYProfile(80m);
                c.ZeusApplyYProfile(80m,57.866m,80m);
                Assert(!c.ZeusProfilePending && GrblCore.Configuration.ResolutionY==80m,"rolete para mesa");
                c.ZeusRequireYProfile(58m);
                bool rejected=false;
                try { c.ZeusApplyYProfile(81m,58m,58m); } catch (InvalidOperationException) { rejected=true; }
                Assert(rejected && c.ZeusProfilePending && GrblCore.Configuration.ResolutionY==80m,"valor inesperado recusado sem alterar");
                c.CloseCom(true);
                Assert(c.ZeusProfilePending,"pendente após desconectar");
            }
            return 0;
        } catch (Exception ex) {
            Console.Error.WriteLine(ex);
            return 1;
        } finally {
            if(c!=null && c.IsConnected) c.CloseCom(true);
            LaserGRBL.GrblEmulator.EmulatorUI.HideUI();
        }
    }
}
