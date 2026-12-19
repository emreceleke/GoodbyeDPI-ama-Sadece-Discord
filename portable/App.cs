using System;
using System.IO;
using System.Reflection;
using System.Text;
using System.Linq;
using System.Diagnostics;
using System.Threading;
using System.Threading.Tasks;
using System.Security.Principal;
using System.Net.Http;
using System.Net.WebSockets;
using System.Windows;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Shapes;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Threading;
using System.Windows.Media.Imaging;
using System.Runtime.InteropServices;
using System.Windows.Interop;
using Path=System.IO.Path;
[assembly:System.Runtime.Versioning.TargetFramework(".NETFramework,Version=v4.8")]
[assembly:AssemblyTitle("Sadece Discord için GoodbyeDPI")]
[assembly:AssemblyVersion("1.0.0.0")]
[assembly:AssemblyFileVersion("1.0.0.0")]
[assembly:AssemblyInformationalVersion("1.0")]
[assembly:AssemblyProduct("Sadece Discord için GoodbyeDPI")]
public class Portable {
 const string Title="Sadece Discord için GoodbyeDPI";
 static readonly string[] Hosts={"discord.com","gateway.discord.gg","cdn.discordapp.com","updates.discord.com"};
 static readonly string[] Paths={"/api/v10/gateway","/?v=10&encoding=json","/embed/avatars/0.png","/distributions/app/manifests/latest?channel=stable&platform=win&arch=x64"};
 static readonly string[] Assets={@"x86_64\goodbyedpi.exe",@"x86_64\WinDivert.dll",@"x86_64\WinDivert64.sys","Discord.cmd","discord-only.txt","readme.txt",@"licenses\LICENSE-getline.txt",@"licenses\LICENSE-goodbyedpi.txt",@"licenses\LICENSE-uthash.txt",@"licenses\LICENSE-windivert.txt","Worker.ps1"};
 static readonly string Programs=Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles);
 static readonly string Target=Path.Combine(Programs,"Discord-Servis");
 static readonly HttpClient Client=new HttpClient(new HttpClientHandler{UseProxy=false,AllowAutoRedirect=false,UseCookies=false}){MaxResponseContentBufferSize=1048576};
 static Stream Resource(string s){return Assembly.GetExecutingAssembly().GetManifestResourceStream(Path.GetFileName(s))??throw new Exception("Paket eksik: "+s);}
 static Brush ColorOf(string hex){return (Brush)new BrushConverter().ConvertFromString(hex);}
 public Window win;
 T Get<T>(string key) where T:class{return win.FindName(key) as T;}
 bool admin,working,checking;
 Button setup,undo,status,priv;
 TextBlock result,note;
 DispatcherTimer timer=new DispatcherTimer();
 int sequence;
 public Portable(){
  System.Net.ServicePointManager.SecurityProtocol=System.Net.SecurityProtocolType.Tls12;
  using(var xml=Resource("Window.xaml"))win=(Window)XamlReader.Load(xml);
  admin=new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator);
  setup=Get<Button>("install");undo=Get<Button>("remove");status=Get<Button>("status");priv=Get<Button>("priv");
  result=Get<TextBlock>("result");note=Get<TextBlock>("note");
  Get<Grid>("bar").MouseLeftButtonDown+=(s,e)=>{if(e.ButtonState==MouseButtonState.Pressed)win.DragMove();};
  Get<Button>("mini").Click+=(s,e)=>win.WindowState=WindowState.Minimized;
  Get<Button>("close").Click+=(s,e)=>win.Close();
  win.Closing+=(s,e)=>{if(working){e.Cancel=true;note.Text="İşlem bitene kadar lütfen pencereyi açık tutun.";}};
  win.Closed+=(s,e)=>timer.Stop();
  setup.Click+=async(s,e)=>await Change(true);
  undo.Click+=async(s,e)=>await Change(false);
  status.Click+=async(s,e)=>await Refresh();
  priv.Click+=(s,e)=>{
   if(admin||working)return;
   try{var proc=Process.Start(new ProcessStartInfo(Assembly.GetExecutingAssembly().Location){UseShellExecute=true,Verb="runas"});if(proc!=null)win.Close();}
   catch(System.ComponentModel.Win32Exception ex){note.Text=ex.NativeErrorCode==1223?"Yönetici izni verilmedi. Bağlantı kontrolü açık.":ex.Message;}
  };
  Get<Button>("version").Click+=(s,e)=>{
   try{Process.Start(new ProcessStartInfo("https://github.com/emreceleke"){UseShellExecute=true});}
   catch(Exception){MessageBox.Show(win,"Tarayıcı açılamadı. Adres: https://github.com/emreceleke",Title);}
  };
  Access(admin);
  timer.Interval=TimeSpan.FromSeconds(60);
  timer.Tick+=async(s,e)=>await Refresh();
  win.ContentRendered+=async(s,e)=>{timer.Start();await Refresh();};
 }
 public void Access(bool elevated){
  setup.IsEnabled=undo.IsEnabled=elevated&&!working;
  var suffix=elevated?"":" Kullanmak için alttaki yönetici düğmesine tıklayın.";
  setup.ToolTip="Discord için bağlantı profillerini sırayla dener. Onayladığınız profili Windows ile başlayan bir hizmet olarak kurar."+suffix;
  undo.ToolTip="Kayıtlı GoodbyeDPI hizmetini ve bu aracın Discord DNS kurallarını kaldırır. Program dosyaları korunur."+suffix;
  Get<Ellipse>("privLight").Fill=ColorOf(elevated?"#45DB9B":"#FF687D");
  Get<TextBlock>("privLabel").Text=elevated?"Yönetici olarak çalışıyor":"Yönetici olarak başlatın";
  priv.ToolTip=elevated?"Hizmet kurulumu ve kaldırma için gerekli yetki var.":"Windows izin penceresini açar ve uygulamayı yönetici olarak yeniden başlatır.";
  priv.Cursor=elevated?Cursors.Arrow:Cursors.Hand;
  priv.Focusable=!elevated;
 }
 static async Task<bool> Probe(int i){
  using(var cts=new CancellationTokenSource(8500)){
   try{
    if(i==1){
     using(var ws=new ClientWebSocket()){
      ws.Options.Proxy=null;
      await ws.ConnectAsync(new Uri("wss://"+Hosts[i]+Paths[i]),cts.Token).ConfigureAwait(false);
      var data=new byte[4096];
      var msg=await ws.ReceiveAsync(new ArraySegment<byte>(data),cts.Token).ConfigureAwait(false);
      var json=Encoding.UTF8.GetString(data,0,msg.Count);
      return msg.MessageType==WebSocketMessageType.Text&&json.Contains("heartbeat_interval");
     }
    }
    using(var r=await Client.GetAsync("https://"+Hosts[i]+Paths[i],cts.Token).ConfigureAwait(false)){
     if((int)r.StatusCode!=200||r.Content.Headers.ContentType==null)return false;
     string type=r.Content.Headers.ContentType.MediaType;
     byte[] b=await r.Content.ReadAsByteArrayAsync().ConfigureAwait(false);
     if(i==2)return type.StartsWith("image/")&&b.Length>8&&b[0]==137&&b[1]==80;
     string text=Encoding.UTF8.GetString(b);
     return type.Contains("json")&&(i==0?text.Contains("gateway.discord.gg"):text.Contains("version"));
    }
   }catch(Exception){return false;}
  }
 }
 static Task<bool[]> ProbeAll(){return Task.WhenAll(Enumerable.Range(0,4).Select(i=>Task.Run(()=>Probe(i))));}
 public void Paint(bool[] checks){
  bool pending=checks==null,ok=!pending&&checks.All(x=>x);
  var b=ColorOf(pending?"#FFBE65":ok?"#49E1A3":"#FF697D");
  Get<Ellipse>("light").Fill=Get<Ellipse>("halo").Fill=b;
  result.Text=pending?"Kontrol ediliyor…":ok?"Discord'a Erişim Var":"Discord'a Erişim Yok";
  result.Foreground=b;
  status.ToolTip=pending?"Discord adresleri kontrol ediliyor…":string.Join("\n",Hosts.Select((h,i)=>h+(checks[i]?"  ✓":"  ✕")))+"\n\nYeniden kontrol etmek için tıklayın.";
 }
 async Task Refresh(){
  if(working||checking)return;
  checking=true;int id=++sequence;
  try{
   if(!timer.IsEnabled||result.Text.Contains("Kontrol")||status.IsMouseOver)Paint(null);
   var tests=await ProbeAll();
   if(id==sequence)Paint(tests);
  }finally{checking=false;}
 }
 MessageBoxResult Ask(string question,MessageBoxButton buttons){
  return MessageBox.Show(win,question,Title,buttons,MessageBoxImage.Question,MessageBoxResult.No);
 }
 async Task Change(bool install){
  if(!admin||working)return;
  var text=install?"Kurulum için şu klasör oluşturulacak veya mevcut klasör kullanılacak:\n\n"+Target+"\n\nVarsa GoodbyeDPI hizmeti kaldırılacak. Yalnızca listedeki Discord adresleri için Google DNS (8.8.8.8) ve DPI profilleri kullanılacak. Diğer sitelerin trafiği yönlendirilmeyecek. Bağlantı kısa süreliğine kesilebilir.\n\nDevam etmek istiyor musunuz?":"Kayıtlı GoodbyeDPI hizmeti ve bu aracın Discord DNS kuralları kaldırılacak. Program dosyaları korunacak.\n\nDevam etmek istiyor musunuz?";
  if(Ask(text,MessageBoxButton.YesNo)!=MessageBoxResult.Yes)return;
  working=true;sequence++;Access(admin);Paint(null);status.IsEnabled=false;
  note.Text=install?"Kurulum hazırlanıyor…":"Hizmet ve DNS kuralları kaldırılıyor…";
  try{
   var final=await Task.Run(()=>RunWorker(install?"install":"remove"));
   note.Text=final;
  }catch(Exception ex){note.Text="İşlem tamamlanamadı.";MessageBox.Show(win,ex.Message,Title,MessageBoxButton.OK,MessageBoxImage.Warning);}
  finally{Paint(await ProbeAll());working=false;status.IsEnabled=true;Access(admin);}
 }
 string RunWorker(string action){
  var test=action=="verify";
  var stage=Path.Combine(test?Path.GetTempPath():Programs,"DiscordSetup-"+Guid.NewGuid().ToString("N"));
  Directory.CreateDirectory(stage);
  try{
   foreach(string entry in Assets){
    var file=Path.Combine(stage,entry);Directory.CreateDirectory(Path.GetDirectoryName(file));
    using(var src=Resource(entry))using(var dest=new FileStream(file,FileMode.CreateNew,FileAccess.Write))src.CopyTo(dest);
   }
   var psi=new ProcessStartInfo(Path.Combine(Environment.SystemDirectory,@"WindowsPowerShell\v1.0\powershell.exe"),
    "-NoLogo -NoProfile -NonInteractive -Command \"& ([scriptblock]::Create([IO.File]::ReadAllText((Join-Path $env:DISCORD_STAGE 'Worker.ps1'))))\""){
     WorkingDirectory=stage,CreateNoWindow=true,UseShellExecute=false,RedirectStandardError=true,RedirectStandardInput=true,RedirectStandardOutput=true,StandardOutputEncoding=Encoding.UTF8,StandardErrorEncoding=Encoding.UTF8};
   psi.EnvironmentVariables["DISCORD_STAGE"]=stage;
   psi.EnvironmentVariables["DISCORD_ACTION"]=action;
   using(var proc=Process.Start(psi)){
    var err=proc.StandardError.ReadToEndAsync();
    string msg,error="",final="";
    while((msg=proc.StandardOutput.ReadLine())!=null){
     var line=msg;
     if(line.StartsWith("STEP "))win.Dispatcher.Invoke(()=>{note.Text=line.Substring(5);});
     if(line=="PROBE"){
      bool ok=ProbeAll().GetAwaiter().GetResult().All(x=>x);
      proc.StandardInput.WriteLine(ok?"OK":"FAIL");
     }
     if(line.StartsWith("ASK ")){
      var answer=win.Dispatcher.Invoke(()=>Ask(line.Substring(4)+" ile dört bağlantı testi de geçti.\n\nEvet — Bu profili otomatik hizmet olarak kur\nHayır — Sonraki çalışan profile geç\nİptal — Önceki ayarlara dön",MessageBoxButton.YesNoCancel));
      proc.StandardInput.WriteLine(answer==MessageBoxResult.Yes?"E":answer==MessageBoxResult.No?"S":"H");
     }
     if(line.StartsWith("FAIL "))error=line.Substring(5);
     if(line=="DONE"||line=="CANCEL"||line=="VERIFIED")final=line;
    }
    proc.WaitForExit();
    if(final=="CANCEL"&&proc.ExitCode==2)return "Kurulum iptal edildi. Önceki ayarlar geri yüklendi.";
    if(proc.ExitCode!=0||final!=(test?"VERIFIED":"DONE"))throw new Exception(error!=""?error:err.Result!=""?err.Result:"İşlem doğrulanamadı.");
    return action=="install"?"Hizmet kuruldu. Windows ile otomatik başlar. Uygulamayı tekrar açmanız gerekmez.":"Hizmet ve Discord DNS kuralları kaldırıldı.";
   }
  }finally{
   foreach(string a in Assets)File.Delete(Path.Combine(stage,a));
   foreach(string sub in new[]{"licenses","x86_64",""}){
    var d=Path.Combine(stage,sub);if(Directory.Exists(d))Directory.Delete(d,false);
   }
  }
 }
 [STAThread] public static int Main(string[] args){
  try{
   var app=new Application();
   var ui=new Portable();
   return app.Run(ui.win);
  }catch(Exception ex){MessageBox.Show(ex.Message,Title);return 1;}
 }
}
