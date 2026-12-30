# bindfb.ps1 [-Try]: attach the installed (Google-signed) Android bootloader driver to the tablet's boot loader mode, 18D1:D00D.
param([switch]$Try)
Add-Type -TypeDefinition @'
using System; using System.Runtime.InteropServices; using System.ComponentModel;
public static class Bind {
 [StructLayout(LayoutKind.Sequential)] public struct DID { public int cb; public Guid g; public uint inst; public IntPtr r; }
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] public struct DRV { public int cb; public uint type; public IntPtr r; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string desc; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string mfg; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=256)] public string prov; public long date; public ulong ver; }
 [StructLayout(LayoutKind.Sequential,CharSet=CharSet.Unicode)] public struct PRM { public int cb; public uint flags; public uint flagsEx; public IntPtr hwnd; public IntPtr h; public IntPtr ctx; public IntPtr q; public IntPtr cr; public uint res; [MarshalAs(UnmanagedType.ByValTStr,SizeConst=260)] public string path; }
 const string S="setupapi.dll";
 [DllImport(S,SetLastError=true)] static extern IntPtr SetupDiCreateDeviceInfoList(IntPtr g, IntPtr h);
 [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiOpenDeviceInfoW(IntPtr s,string id,IntPtr h,uint f,ref DID d);
 [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiSetDeviceRegistryPropertyW(IntPtr s,ref DID d,uint p,byte[] b,int n);
 [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiGetDeviceInstallParamsW(IntPtr s,ref DID d,ref PRM p);
 [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiSetDeviceInstallParamsW(IntPtr s,ref DID d,ref PRM p);
 [DllImport(S,SetLastError=true)] static extern bool SetupDiBuildDriverInfoList(IntPtr s,ref DID d,uint t);
 [DllImport(S,SetLastError=true,CharSet=CharSet.Unicode)] static extern bool SetupDiEnumDriverInfoW(IntPtr s,ref DID d,uint t,uint i,ref DRV v);
 [DllImport("newdev.dll",SetLastError=true,CharSet=CharSet.Unicode)] static extern bool DiInstallDevice(IntPtr h,IntPtr s,ref DID d,ref DRV v,uint f,out bool reboot);
 static void C(bool ok,string w){ if(!ok) throw new Win32Exception(Marshal.GetLastWin32Error(), w+" "+Marshal.GetLastWin32Error().ToString("X")); }
 public static string Run(string id,string inf,string want,bool install){
  IntPtr s=SetupDiCreateDeviceInfoList(IntPtr.Zero,IntPtr.Zero); var d=new DID(); d.cb=Marshal.SizeOf(d);
  C(SetupDiOpenDeviceInfoW(s,id,IntPtr.Zero,0,ref d),"open");
  if(install){ var g=System.Text.Encoding.Unicode.GetBytes("{3F966BD9-FA04-4ec5-991C-D326973B5128}\0"); C(SetupDiSetDeviceRegistryPropertyW(s,ref d,8,g,g.Length),"class"); d=new DID(); d.cb=Marshal.SizeOf(d); C(SetupDiOpenDeviceInfoW(s,id,IntPtr.Zero,0,ref d),"reopen"); }
  var p=new PRM(); p.cb=Marshal.SizeOf(p); C(SetupDiGetDeviceInstallParamsW(s,ref d,ref p),"getp"); p.flags|=0x00010000; p.flagsEx|=0x800; p.path=inf; C(SetupDiSetDeviceInstallParamsW(s,ref d,ref p),"setp");
  C(SetupDiBuildDriverInfoList(s,ref d,1),"build"); string o="class "+d.g+" sizes "+d.cb+"/"+p.cb+"\n";
  for(uint i=0;;i++){ var v=new DRV(); v.cb=Marshal.SizeOf(v); if(!SetupDiEnumDriverInfoW(s,ref d,1,i,ref v)){ o+="end "+Marshal.GetLastWin32Error(); break; } o+=v.desc+" | "+v.prov+"\n";
   if(v.desc==want){ if(!install) return o+"found"; bool rb; C(DiInstallDevice(IntPtr.Zero,s,ref d,ref v,0,out rb),"install"); return o+"INSTALLED reboot="+rb; } }
  return o; } }
'@
$inf="$PSScriptRoot\..\tools\usb_driver_dl\usb_driver\android_winusb.inf"; $inf=(Resolve-Path $inf).Path
$id=(Get-PnpDevice | Where-Object { $_.InstanceId -match '^USB\\VID_18D1&PID_D00D\\' } | Select-Object -First 1).InstanceId
if($Try){ [Bind]::Run($id,$inf,'Android Bootloader Interface',$false); exit }
$end=(Get-Date).AddMinutes(90); "waiting"
while((Get-Date) -lt $end){ $d=Get-PnpDevice -PresentOnly -InstanceId $id -ErrorAction SilentlyContinue
 if($d -and $d.Status -ne 'OK'){ "$(Get-Date -f HH:mm:ss) boot loader seen"; try{ [Bind]::Run($id,$inf,'Android Bootloader Interface',$true) }catch{ "$_" }; Start-Sleep 3; (Get-PnpDevice -InstanceId $id).Status }
 Start-Sleep -Milliseconds 700 }
