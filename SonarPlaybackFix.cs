using System;
using System.Runtime.InteropServices;
[ComImport,Guid("a95664d2-9614-4f35-a746-de8db63617e6"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface E {void a(); void Get(int flow,int role,out D d);}
[ComImport,Guid("D666063F-1587-4E43-81F1-B948E807363F"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface D {void a();void b();void Id([MarshalAs(UnmanagedType.LPWStr)]out string id);void State(out int s);}
[ComImport,Guid("f8679f50-850a-41cf-9c72-430f290290c8"),InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
interface P {void a();void b();void c();void d();void e();void f();void g();void h();void i();void j();void Set([MarshalAs(UnmanagedType.LPWStr)]string id,int role);void Show([MarshalAs(UnmanagedType.LPWStr)]string id,int visible);}
public class Audio {
static object Make(string id){return Activator.CreateInstance(Type.GetTypeFromCLSID(new Guid(id)));}
public static string Default(int flow,int role){D d;string id;((E)Make("BCDE0395-E52F-467C-8E3D-C4579291692E")).Get(flow,role,out d);d.Id(out id);return id;}
static P Policy(){return (P)Make("870af99c-171d-4f9e-af0d-e63df40c2bc9");}
public static void Show(string id,int v){Policy().Show(id,v);}
public static void Set(string id,int r){Policy().Set(id,r);}
}
class PlaybackFix {
 const string root=@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\MMDevices\Audio\Render\";
 const string prefix="{0.0.0.00000000}.";
 static string dir=AppDomain.CurrentDomain.BaseDirectory;
 static int State(string key){return Convert.ToInt32(Microsoft.Win32.Registry.GetValue(root+key,"DeviceState",0));}
 static void Check(){
  string target=null;
  foreach(string key in System.IO.File.ReadAllLines(dir+"outputs.txt")){
   if(State(key)==1){target=prefix+key;break;}
  }
  if(target==null)return;
  using(var render=Microsoft.Win32.Registry.LocalMachine.OpenSubKey(root.Substring(19).TrimEnd('\\'))){
   foreach(string key in render.GetSubKeyNames()){
    if(State(key)!=1)continue;
    string name=Microsoft.Win32.Registry.GetValue(root+key+@"\Properties","{a45c254e-df1c-4efd-8020-67d146a850e0},2",null) as string;
    if(name!="SteelSeries Sonar - Gaming" && name!="SteelSeries Sonar - Chat")continue;
    for(int role=0;role<3;role++)
     if(string.Equals(Audio.Default(0,role),prefix+key,StringComparison.OrdinalIgnoreCase))Audio.Set(target,role);
    Audio.Show(prefix+key,0);
   }
  }
 }
 static int Main(){
  int result=0;
  foreach(int delay in new int[]{1,3,5,8,12,15,20,30,30}){
   System.Threading.Thread.Sleep(delay*1000);
   try{Check();result=0;}catch(Exception e){result=1;try{System.IO.File.WriteAllText(dir+"error.log",e.ToString());}catch{}}
  }
  return result;
 }
}
