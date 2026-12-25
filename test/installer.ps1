# Clicks through the setup on Windows: install, update, download, uninstall. Screenshots go to $Shots.
param([string]$Setup = 'dist\KJ-converter-setup.exe', [string]$Version, [string]$Shots = 'dist\shots', [string]$OldSetup, [string]$OldVersion = '1.0.5')
$ErrorActionPreference = 'Stop'
if (-not $Version) { $Version = (Get-Content package.json -Raw | ConvertFrom-Json).version }
$Setup = (Resolve-Path $Setup).Path
New-Item -ItemType Directory -Force $Shots | Out-Null
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System; using System.Text; using System.Collections.Generic; using System.Runtime.InteropServices;
public static class W {
  delegate bool P(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumWindows(P p, IntPtr l);
  [DllImport("user32.dll")] static extern bool EnumChildWindows(IntPtr h, P p, IntPtr l);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessage(IntPtr h, uint m, IntPtr w, IntPtr l);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [StructLayout(LayoutKind.Sequential)] public struct R { public int L, T, Rt, B; }
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out R r);
  static string T(IntPtr h) { var s = new StringBuilder(500); GetWindowText(h, s, 500); return s.ToString(); }
  static string C(IntPtr h) { var s = new StringBuilder(99); GetClassName(h, s, 99); return s.ToString(); }
  public static IntPtr Top(string t) { IntPtr r = IntPtr.Zero; EnumWindows((h, l) => { if (IsWindowVisible(h) && C(h) == "#32770" && T(h).StartsWith(t)) { r = h; return false; } return true; }, IntPtr.Zero); return r; }
  public static List<string> Texts(IntPtr w) { var o = new List<string>(); EnumChildWindows(w, (h, l) => { if (IsWindowVisible(h) && T(h) != "") o.Add(T(h)); return true; }, IntPtr.Zero); return o; }
  public static IntPtr Button(IntPtr w, string t) { IntPtr r = IntPtr.Zero; EnumChildWindows(w, (h, l) => { if (IsWindowVisible(h) && C(h) == "Button" && T(h) == t) { r = h; return false; } return true; }, IntPtr.Zero); return r; }
}
"@
[W]::SetProcessDPIAware() | Out-Null
$key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\KJConverter'
$dir = "$env:LOCALAPPDATA\Programs\KJConverter"
function Until([scriptblock]$Test, [string]$What, [int]$Sec = 120) { $end = (Get-Date).AddSeconds($Sec); while ((Get-Date) -lt $end) { $v = & $Test; if ($v) { return $v }; Start-Sleep -Milliseconds 250 }; Shot 'timeout'; throw "Timed out: $What. On screen: $([string]::Join(' | ', [W]::Texts((Win))))" }
function Win([string]$t = $script:title) { [W]::Top($t) }
function Shot([string]$n) { Start-Sleep -Milliseconds 700; $h = Win; if ($h -eq 0) { return }; [W]::SetForegroundWindow($h) | Out-Null; $r = New-Object W+R; [W]::GetWindowRect($h, [ref]$r) | Out-Null
  $b = New-Object Drawing.Bitmap ($r.Rt - $r.L), ($r.B - $r.T); $g = [Drawing.Graphics]::FromImage($b); $g.CopyFromScreen($r.L, $r.T, 0, 0, $b.Size); $b.Save("$Shots\$n.png"); Write-Host "[$n]" ([string]::Join(' | ', [W]::Texts($h))) }
function See([string]$t, [int]$Sec = 120) { Until { [W]::Texts((Win)) | Where-Object { $_ -like $t } } "text '$t'" $Sec | Out-Null }
function Click([string]$t) { $b = Until { $x = [W]::Button((Win), $t); if ($x -ne 0) { $x } } "button '$t'"; [W]::PostMessage($b, 0xF5, 0, 0) | Out-Null }
function Gone { Until { (Win) -eq 0 } 'setup closing' 30 | Out-Null }
function Open { $script:title = 'KJ converter setup'; Start-Process $Setup; Until { (Win) -ne 0 } 'setup window' | Out-Null }
function Check([bool]$ok, [string]$m) { if (-not $ok) { throw $m }; Write-Host "ok: $m" }

Open; See 'Not installed'; Shot '1-install'; Click 'Install'; Start-Sleep -Milliseconds 900; Shot '2-progress'; See '*is ready'; Shot '3-ready'; Click 'Close'; Gone
Check (Test-Path "$dir\KJConverter.exe") 'program installed'
Check ((Get-ItemProperty $key).DisplayVersion -eq $Version) 'version registered'
Set-ItemProperty $key DisplayVersion '1.0.0'
Open; See 'Update available'; Start-Sleep 4; Shot '4-update'; Click 'Update'; See '*is ready'; [W]::PostMessage((Win), 0x10, 0, 0) | Out-Null; Gone # the window's X
Check ((Get-ItemProperty $key).DisplayVersion -eq $Version) 'updated'
Open; See 'KJ converter is installed'; Start-Sleep 4; Shot '5-installed'
Click 'Uninstall'; See 'Uninstall KJ converter?'; Shot '7-confirm'; Click 'Cancel'; See 'KJ converter is installed'; Click 'Uninstall'; See 'Uninstall KJ converter?'; Click 'Uninstall'; See '*was removed'; Shot '8-removed'; Click 'Close'; Gone
Check (-not (Test-Path $dir)) 'folder removed'; Check (-not (Test-Path $key)) 'registry entry removed'
Start-Process $Setup '/S' -Wait; Check (Test-Path "$dir\Uninstall.exe") 'silent install'
$script:title = 'Uninstall KJ converter'; Start-Process "$dir\Uninstall.exe"; See 'Uninstall KJ converter?'; Shot '9-uninstaller'; Click 'Uninstall'; See '*was removed'; Click 'Close'; Gone
Check (-not (Test-Path "$dir\KJConverter.exe")) 'uninstaller works'

# An older setup and the app itself must both be able to fetch the release that is live on GitHub.
$rel = Invoke-RestMethod "https://api.github.com/repos/lacikj1026/kj-converter/releases/latest" -Headers $(if ($env:GH_TOKEN) { @{ Authorization = "Bearer $env:GH_TOKEN" } } else { @{} })
$live = $rel.tag_name.TrimStart('v')
if (-not $OldSetup -or -not ($rel.assets | Where-Object name -eq 'KJ-converter-setup.exe')) { Write-Host 'Update test skipped.' } else {
  Start-Process $OldSetup '/S' -Wait; Check ((Get-ItemProperty $key).DisplayVersion -eq $OldVersion) 'old version installed'
  $script:title = 'KJ converter setup'; Start-Process $OldSetup; See "Update downloads and installs version $live."; Shot '10-old-setup'; Click 'Update'
  See 'Downloading*' 60; Shot '11-downloading'; See "KJ converter $live is ready" 300; Shot '12-updated'; Click 'Close'; Gone
  Check ((Get-ItemProperty $key).DisplayVersion -eq $live) 'updated from an old setup'
  Start-Process $OldSetup '/S' -Wait
  node test/update.cjs; if ($LASTEXITCODE) { throw 'in-app update failed' }
  See "KJ converter $live is ready" 300; Click 'Close'; Gone
  Check ((Get-ItemProperty $key).DisplayVersion -eq $live) 'updated from inside the app'
}
Write-Host 'All good.'
