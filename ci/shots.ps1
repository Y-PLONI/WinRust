# Disposable runner only: really runs the bar and the desktop in Hebrew, clicks through them and saves pictures.
$ErrorActionPreference = 'Continue'
$repo = Split-Path $PSScriptRoot; $bin = "$repo\target\debug"; $out = "$repo\shots"
New-Item -ItemType Directory -Force $out, 'C:\ProgramData\WinRust' | Out-Null
try { Set-DisplayResolution -Width 1600 -Height 900 -Force } catch { "resolution: $_" }
Set-Content 'C:\ProgramData\WinRust\lang.txt' he -NoNewline
Set-Content 'C:\ProgramData\WinRust\style.txt' win11-light -NoNewline
foreach ($p in 'topbar', 'rust-explorer', 'rust-settings', 'rust-shortcuts', 'wintools', 'photoview', 'wiztree') {
    New-Item -ItemType Directory -Force "C:\Program Files\$p" | Out-Null
    Copy-Item "$bin\$p.exe" "C:\Program Files\$p\" -ErrorAction SilentlyContinue
}
Get-ChildItem $bin -Filter *.exe | ForEach-Object Name | Out-File "$out\binaries.txt"
Add-Type -AssemblyName System.Drawing, System.Windows.Forms
Add-Type @'
using System; using System.Collections.Generic; using System.Runtime.InteropServices; using System.Text;
public static class U {
  [StructLayout(LayoutKind.Sequential)] public struct RECT { public int L, T, R, B; }
  public delegate bool Cb(IntPtr h, IntPtr l);
  [DllImport("user32.dll")] public static extern bool EnumWindows(Cb cb, IntPtr l);
  [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr h, out uint pid);
  [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr h);
  [DllImport("user32.dll")] public static extern bool GetWindowRect(IntPtr h, out RECT r);
  [DllImport("user32.dll")] public static extern int GetWindowLongW(IntPtr h, int i);
  [DllImport("user32.dll", CharSet=CharSet.Unicode)] public static extern int GetClassNameW(IntPtr h, StringBuilder s, int n);
  [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
  [DllImport("user32.dll")] public static extern bool SetCursorPos(int x, int y);
  [DllImport("user32.dll")] public static extern void mouse_event(uint f, int x, int y, uint d, UIntPtr e);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
  [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr h, IntPtr a, int x, int y, int cx, int cy, uint f);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern bool PostMessageW(IntPtr h, uint m, IntPtr w, IntPtr l);
  public static List<IntPtr> Of(uint pid) { var l = new List<IntPtr>(); EnumWindows((h, p) => { uint q; GetWindowThreadProcessId(h, out q); if (q == pid && IsWindowVisible(h)) l.Add(h); return true; }, IntPtr.Zero); return l; }
  public static string Class(IntPtr h) { var s = new StringBuilder(99); GetClassNameW(h, s, 99); return s.ToString(); }
}
'@
[void][U]::SetProcessDPIAware()
$scr = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $ScreenW = $scr.Width; $ScreenH = $scr.Height
"screen ${ScreenW}x$ScreenH" | Tee-Object "$out\log.txt"
function Save-Area($name, $x, $y, $w, $h) {
    try {
        $b = New-Object System.Drawing.Bitmap $w, $h, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb); $g = [System.Drawing.Graphics]::FromImage($b)
        $g.CopyFromScreen($x, $y, 0, 0, $b.Size); $g.Dispose()
        $m = New-Object System.IO.MemoryStream; $b.Save($m, [System.Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
        [IO.File]::WriteAllBytes("$out\$name.png", $m.ToArray())
    } catch { "$name : $($_.Exception.ToString())" | Add-Content "$out\log.txt" }
}
function Save-Screen($name) { Start-Sleep -Milliseconds 900; Save-Area $name 0 0 $ScreenW $ScreenH }
function Click($x, $y, [switch]$right) { [void][U]::SetCursorPos($x, $y); Start-Sleep -Milliseconds 150; if ($right) { [U]::mouse_event(8, 0, 0, 0, [UIntPtr]::Zero); [U]::mouse_event(16, 0, 0, 0, [UIntPtr]::Zero) } else { [U]::mouse_event(2, 0, 0, 0, [UIntPtr]::Zero); [U]::mouse_event(4, 0, 0, 0, [UIntPtr]::Zero) } }
function Key([byte]$k) { [U]::keybd_event($k, 0, 0, [UIntPtr]::Zero); [U]::keybd_event($k, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 300 }
function Describe($name) { Get-Process | Where-Object Name -match '^(topbar|rust-explorer)' | ForEach-Object { $p = $_; foreach ($h in [U]::Of([uint32]$p.Id)) { $r = New-Object U+RECT; [void][U]::GetWindowRect($h, [ref]$r); '{0}: {1} {2} rtl={3} [{4},{5} {6}x{7}]' -f $name, $p.Name, [U]::Class($h), (([U]::GetWindowLongW($h, -20) -band 0x400000) -ne 0), $r.L, $r.T, ($r.R - $r.L), ($r.B - $r.T) } } | Add-Content "$out\log.txt" }

# --- a desktop with things on it
$desk = [Environment]::GetFolderPath('Desktop')
foreach ($n in 'דוח שנתי.txt', 'רשימת קניות.txt', 'תמונות', 'notes.txt', 'מכתב.docx', 'גיבוי 2026.zip') { if ($n -notmatch '\.') { New-Item -ItemType Directory -Force "$desk\$n" | Out-Null } else { Set-Content "$desk\$n" x } }
Save-Screen '00-windows'
Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
Set-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon' AutoRestartShell 0
$ex = Start-Process 'C:\Program Files\rust-explorer\rust-explorer.exe' '--desktop' -PassThru
$tb = Start-Process 'C:\Program Files\topbar\topbar.exe' -PassThru
Start-Sleep 12
Describe start
Save-Screen '01-desktop-and-bar'
$np = Start-Process notepad -PassThru; $cmd = Start-Process cmd -PassThru; Start-Sleep 4
Save-Screen '02-with-windows'
$np, $cmd | ForEach-Object { if (-not $_.HasExited) { Stop-Process -Id $_.Id -Force } }
$np = Start-Process mspaint -PassThru -ErrorAction SilentlyContinue; Start-Sleep 3
$bar = foreach ($h in (Get-Process topbar -ErrorAction SilentlyContinue | ForEach-Object { [U]::Of([uint32]$_.Id) })) { if ([U]::Class($h) -eq 'topbar') { $h } }
$r = New-Object U+RECT; if ($bar) { [void][U]::GetWindowRect(@($bar)[0], [ref]$r) } else { 'no bar window' | Add-Content "$out\log.txt"; $r.L = 0; $r.R = $ScreenW; $r.T = $ScreenH - 48; $r.B = $ScreenH }
$y = [int](($r.T + $r.B) / 2)
Save-Area '03-bar' $r.L $r.T ($r.R - $r.L) ($r.B - $r.T)
# --- along the bar: what opens at each place, and where
function Try-Bar($name, $x, [switch]$right) { Click $x $y -right:$right; Save-Screen $name; Describe $name; Key 27; Key 27; Start-Sleep -Milliseconds 400 }
Try-Bar '10-far-left' ($r.L + 40)
Try-Bar '11-left-120' ($r.L + 130)
Try-Bar '12-left-190' ($r.L + 190)
Try-Bar '13-left-230' ($r.L + 235)
Try-Bar '14-left-270' ($r.L + 275)
Try-Bar '15-clock-menu' ($r.L + 40) -right
Try-Bar '16-bar-menu' ($r.R - 260) -right
Try-Bar '17-far-right' ($r.R - 24)
[void][U]::SetCursorPos($r.L + 40, $y); Save-Screen '18-tip-clock'
foreach ($i in 0..8) { [void][U]::SetCursorPos([int]($r.L + ($r.R - $r.L) / 2 - 160 + 40 * $i), $y); Start-Sleep -Milliseconds 750; Save-Area "19-hover-$i" ($r.L) ($r.T - 330) ($r.R - $r.L) (330 + $r.B - $r.T) }
foreach ($i in 0..5) { Try-Bar "20-middle-$i" ([int]($r.L + ($r.R - $r.L) / 2 + 120 - 44 * $i)) }
Try-Bar '21-app-menu' ([int]($r.L + ($r.R - $r.L) / 2 - 80)) -right
if ($np -and -not $np.HasExited) { Stop-Process -Id $np.Id -Force }
# --- the desktop
Click ($ScreenW - 300) 300 -right; Save-Screen '30-desktop-menu'; Key 27
Click ($ScreenW - 45) 40; Save-Screen '31-first-icon-selected'
Click ($ScreenW - 45) 40 -right; Save-Screen '32-icon-menu'; Key 27
# --- opened from the keyboard, the bar still running
function Hold($mod, [byte]$k) { [U]::keybd_event($mod, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 100; [U]::keybd_event($k, 0, 0, [UIntPtr]::Zero); [U]::keybd_event($k, 0, 2, [UIntPtr]::Zero) }
function Release($mod) { [U]::keybd_event($mod, 0, 2, [UIntPtr]::Zero); Start-Sleep -Milliseconds 300 }
$a = Start-Process notepad -PassThru; $b = Start-Process cmd -PassThru; Start-Sleep 3
Set-Clipboard 'שלום עולם'; Start-Sleep -Milliseconds 500; Set-Clipboard 'Hello 123'
Hold 0x12 0x09; Save-Screen '35-alt-tab'; Describe alt-tab; Release 0x12
# the bar's own messages for Win+V and Win+. : injected key presses do not reach them
[void][U]::PostMessageW(@($bar)[0], 0x8012, [IntPtr]::Zero, [IntPtr]::Zero); Save-Screen '36-clipboard'; Describe clipboard; Key 27
[void][U]::PostMessageW(@($bar)[0], 0x8017, [IntPtr]::Zero, [IntPtr]::Zero); Save-Screen '37-emoji'; Describe emoji; Key 27
Key 0x5B; Save-Screen '38-start'; Describe start-menu; Key 27
# the screenshot overlay (the bar's own message for PrtSc): the capture bar, the selection's buttons, the text overlay
function Snip-Point($x, $y, $flag) { [void][U]::SetCursorPos($x, $y); if ($flag) { [U]::mouse_event($flag, 0, 0, 0, [UIntPtr]::Zero) }; Start-Sleep -Milliseconds 150 }
[void][U]::PostMessageW(@($bar)[0], 0x800D, [IntPtr]::Zero, [IntPtr]::Zero); Start-Sleep 2; Save-Screen '33-snip'; Describe snip
Snip-Point 300 250 2; Snip-Point 500 400 0; Snip-Point 900 550 0; Snip-Point 900 550 4; Start-Sleep 1; Save-Screen '34-snip-selection'
Click 521 582; Start-Sleep 3; Save-Screen '34-snip-text'
Key 27; Key 27; Key 27; Start-Sleep -Milliseconds 500
Key 0xAF; Save-Screen '39-volume-osd'; Describe osd
$a, $b | ForEach-Object { if (-not $_.HasExited) { Stop-Process -Id $_.Id -Force } }
Get-Process notepad, mspaint, SnippingTool, ScreenSketch -ErrorAction SilentlyContinue | Stop-Process -Force
# --- windows of their own
function Shot-App($name, $exe, $arguments, $wait = 4, $click = $null) {
    if (-not (Test-Path $exe)) { "$name missing" | Add-Content "$out\log.txt"; return }
    # the Start menu opened above stays up over every later window unless its process goes
    Get-Process StartMenuExperienceHost, SearchHost -ErrorAction SilentlyContinue | Stop-Process -Force
    $s = @{ FilePath = $exe; PassThru = $true }; if ($arguments) { $s.ArgumentList = $arguments }
    $p = Start-Process @s; Start-Sleep $wait; $n = 0; $at = $null
    foreach ($h in [U]::Of([uint32]$p.Id)) {
        $q = New-Object U+RECT; [void][U]::GetWindowRect($h, [ref]$q); if ($q.R - $q.L -lt 60 -or $q.B - $q.T -lt 24) { continue }
        [void][U]::SetWindowPos($h, [IntPtr](-1), 0, 0, 0, 0, 0x13); Start-Sleep -Milliseconds 500
        $x = [Math]::Max(0, $q.L); $t = [Math]::Max(0, $q.T)
        if (-not $at) { $at = @($q.L, $q.T) }; Save-Area "$name-$n" $x $t ([Math]::Min($ScreenW, $q.R) - $x) ([Math]::Min($ScreenH, $q.B) - $t); $n++
        '{0}-{1}: {2} rtl={3}' -f $name, $n, [U]::Class($h), (([U]::GetWindowLongW($h, -20) -band 0x400000) -ne 0) | Add-Content "$out\log.txt"
    }
    # a click inside the first window shows that the pointer still lands where things are drawn
    if ($click -and $at) { Click ($at[0] + $click[0]) ($at[1] + $click[1]); Save-Screen "$name-click"; Key 27 }
    if (-not $n) { "$name no window, exited=$($p.HasExited)" | Add-Content "$out\log.txt" }
    if (-not $p.HasExited) { Stop-Process -Id $p.Id -Force }
}
$t = 'C:\Program Files\topbar\topbar.exe'
Get-Process topbar -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
foreach ($k in 'settings', 'quick', 'volume', 'mixer', 'wifi', 'bt', 'start', 'menu', 'bar-menu', 'lang', 'month', 'bar') { Shot-App "40-$k" $t "--preview $k" 3 }
# --- extra panels: one on the side and one on the top, beside the main bar at the bottom
$panels = "$env:APPDATA\topbar-panels.txt"
Set-Content $panels 'edge=left enabled=1 start=1 pins=1 windows=1 search=0 tray=1 clock=1 widgets=1', 'edge=top enabled=1 start=1 pins=1 windows=1 search=1 tray=1 clock=1 widgets=1'
$tb = Start-Process $t -PassThru; Start-Sleep 10
Describe panels; Save-Screen '45-extra-panels'
Click 24 24; Save-Screen '46-panel-corner'; Describe panel-corner; Key 27
Click ($ScreenW - 40) 20; Save-Screen '47-top-panel-end'; Describe top-panel-end; Key 27
Get-Process topbar -ErrorAction SilentlyContinue | Stop-Process -Force; Remove-Item $panels; Start-Sleep 1
Get-Process rust-explorer -ErrorAction SilentlyContinue | Stop-Process -Force; Start-Sleep 1
Shot-App '50-explorer' "$bin\rust-explorer.exe" "`"$env:USERPROFILE`"" 4
Shot-App '51-recycle' "$bin\rust-explorer.exe" '--recycle' 3
foreach ($k in 'display', 'sound', 'taskbar', 'personalization', 'about') { Shot-App "52-settings-$k" "$bin\rust-settings.exe" "ms-settings:$k" 3 }
foreach ($k in 'rust-shortcuts', 'photoview', 'wiztree', 'rtaskmgr-win32', 'oxid-settings', 'rusty-lyrics', 'rs-du') { Shot-App "60-$k" "$bin\$k.exe" $null 4 (@{ 'oxid-settings' = @(539, 188) }[$k]) }
foreach ($k in 'notepad', 'calc', 'regedit', 'events', 'devices', 'disks', 'player', 'notify') { Shot-App "61-wintools-$k" "$bin\wintools.exe" $k 3 (@{ 'player' = @(858, 51) }[$k]) }
# --- the installer, its updater and the update notice, none of which install anything by being opened
Shot-App '70-installer' "$bin\plugin-launcher.exe" $null 5 @(459, 702)
Shot-App '71-updater' "$bin\plugin-launcher.exe" '--updater --demo-update' 6
Shot-App '72-notify' "$bin\plugin-launcher.exe" '--debug-notify' 4
# --- the search launcher, opened by its key, with a Hebrew and an English query
Get-Process plugin-launcher -ErrorAction SilentlyContinue | Stop-Process -Force
$rs = Start-Process "$repo\plugins\rust-search\target\debug\rs-launcher.exe" -PassThru; Start-Sleep 5
function Paste($s) { Set-Clipboard $s; Start-Sleep -Milliseconds 300; [U]::keybd_event(0x11, 0, 0, [UIntPtr]::Zero); Key 0x56; [U]::keybd_event(0x11, 0, 2, [UIntPtr]::Zero); Start-Sleep 2 }
Hold 0x12 0x20; Release 0x12; Start-Sleep 2; Save-Screen '80-search-empty'
Paste 'notepad'; Save-Screen '81-search-english'; Key 27
Hold 0x12 0x20; Release 0x12; Start-Sleep 1; Paste 'דוח'; Save-Screen '82-search-hebrew'
if (-not $rs.HasExited) { Stop-Process -Id $rs.Id -Force }
Save-Screen '99-end'
Get-ChildItem $out | Measure-Object | ForEach-Object Count
exit 0
