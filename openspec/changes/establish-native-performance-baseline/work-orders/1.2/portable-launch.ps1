# Temporary Task 1.2 observer. Run only on the verified disposable desktop.
param([Parameter(Mandatory)][string]$NativeRoot)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. "$PSScriptRoot/desktop-probe.ps1"

Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Threading;
using System.Text;
using System.Runtime.InteropServices;
using Microsoft.Win32;
public static class TargetMessage {
    [StructLayout(LayoutKind.Sequential)]
    struct CopyData { public UIntPtr Data; public uint Bytes; public IntPtr Buffer; }
    [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern int GetWindowText(IntPtr hwnd, StringBuilder text, int length);
    [DllImport("user32.dll", EntryPoint="SendMessageTimeoutW", SetLastError=true)]
    static extern IntPtr Send(IntPtr h, uint msg, UIntPtr w, IntPtr l, uint flags, uint timeout, out UIntPtr result);
    public static string Title(IntPtr h) {
        StringBuilder s = new StringBuilder(256);
        GetWindowText(h, s, s.Capacity);
        return s.ToString();
    }
    public sealed class Reply {
        public bool Delivered; public ulong Result;
    }
    public static Reply SendNull(IntPtr h) { return Call(h, 0, IntPtr.Zero); }
    static Reply Call(IntPtr h, uint msg, IntPtr payload) {
        UIntPtr result;
        IntPtr success = Send(h, msg, UIntPtr.Zero, payload, 0x22, 2000, out result);
        return new Reply { Delivered = success != IntPtr.Zero, Result = result.ToUInt64() };
    }
    public static Reply Copy(IntPtr h, uint id, string text) {
        IntPtr data = Marshal.StringToHGlobalUni(text);
        IntPtr cds = Marshal.AllocHGlobal(Marshal.SizeOf<CopyData>());
        try {
            Marshal.StructureToPtr(new CopyData { Data=(UIntPtr)id, Bytes=(uint)((text.Length+1)*2), Buffer=data }, cds, false);
            return Call(h, 0x004a, cds);
        } finally { Marshal.FreeHGlobal(cds); Marshal.FreeHGlobal(data); }
    }
}
// Watch an absent protected directory via its nearest existing ancestor. Any creation,
// deletion, rename or change at the first missing component is conservative failure.
// Record notification errors independently of path filtering. No profile writes.
public sealed class ProtectedDirectory : IDisposable {
    readonly FileSystemWatcher watch;
    readonly string target;
    int events, errors;
    public int Events { get { return Volatile.Read(ref events); } }
    public int Errors { get { return Volatile.Read(ref errors); } }
    public ProtectedDirectory(string path) {
        if (Directory.Exists(path) || File.Exists(path)) throw new InvalidOperationException("Protected path exists");
        string first = Path.GetFullPath(path), parent = Path.GetDirectoryName(first);
        while (!Directory.Exists(parent)) { first = parent; parent = Path.GetDirectoryName(first); }
        target = first;
        watch = new FileSystemWatcher(parent);
        watch.IncludeSubdirectories = false;
        watch.NotifyFilter = NotifyFilters.FileName | NotifyFilters.DirectoryName | NotifyFilters.LastWrite | NotifyFilters.Attributes | NotifyFilters.Size;
        watch.InternalBufferSize = 65536;
        watch.Created += Change; watch.Deleted += Change; watch.Changed += Change;
        watch.Renamed += (s,e) => { Observe(e.FullPath); Observe(e.OldFullPath); };
        watch.Error += (s,e) => Interlocked.Increment(ref errors);
        watch.EnableRaisingEvents = true;
        if (File.Exists(first) || Directory.Exists(first)) throw new InvalidOperationException("Protected path appeared while arming monitor");
    }
    void Change(object s, FileSystemEventArgs e) { Observe(e.FullPath); }
    void Observe(string path) { if (String.Equals(path,target,StringComparison.OrdinalIgnoreCase)) Interlocked.Increment(ref events); }
    public void Dispose() { watch.Dispose(); }
}
public sealed class RegistryNames : IDisposable {
    [DllImport("advapi32.dll")]
    static extern int RegNotifyChangeKeyValue(IntPtr key, bool subtree, uint filter, IntPtr evt, bool async);
    readonly RegistryKey key;
    readonly EventWaitHandle signal = new EventWaitHandle(false, EventResetMode.ManualReset);
    public RegistryNames(RegistryKey parent) {
        key=parent;
        // Direct subkey-name changes, thread agnostic. Single notification is sufficient:
        // any signal invalidates qualification, including transient create/delete.
        int status=RegNotifyChangeKeyValue(key.Handle.DangerousGetHandle(), false, 0x10000001, signal.SafeWaitHandle.DangerousGetHandle(), true);
        if (status != 0) throw new InvalidOperationException("Registry notification setup failed: "+status);
    }
    public bool Changed { get { return signal.WaitOne(0); } }
    public void Dispose() { key.Dispose(); signal.Dispose(); }
}
'@

function Require([bool]$Ok, [string]$Message) { if (-not $Ok) { throw $Message } }
function Assert-Owner([int]$ObservedPid, [int]$ExpectedPid) { Require ($ObservedPid -eq $ExpectedPid) 'Wrong window or process owner.' }
function Assert-Reply($Reply, [bool]$ExpectNull) {
    Require $Reply.Delivered 'Target message not delivered.'
    if ($ExpectNull) { Require ($Reply.Result -eq 0) 'Active skin query returned a window.' }
}
function Assert-NoSkin([string[]]$Classes) { Require (-not ($Classes -contains 'RainmeterMeterWindow')) 'Active skin window detected.' }
function Assert-Exit([bool]$Exited, [int]$Code, [bool]$Forced) { Require ($Exited -and $Code -eq 0 -and -not $Forced) 'Not an ordinary zero-code exit.' }
function Reject([scriptblock]$Action,[string]$Expected) {
    try { & $Action } catch {
        if ($_.Exception.Message -ne $Expected) { throw }
        Write-Host "Negative control PASS: $Expected"
        return
    }
    throw "Negative control accepted invalid evidence: $Expected"
}
Reject { Assert-Owner 10 20 } 'Wrong window or process owner.'
Reject { Assert-Reply ([pscustomobject]@{Delivered=$false;Result=0}) $true } 'Target message not delivered.'
Reject { Assert-Reply ([pscustomobject]@{Delivered=$true;Result=1}) $true } 'Active skin query returned a window.'
Reject { Assert-NoSkin @('RainmeterMeterWindow') } 'Active skin window detected.'
Reject { Assert-Exit $true 7 $false } 'Not an ordinary zero-code exit.'
Reject { Assert-Exit $true 0 $true } 'Not an ordinary zero-code exit.'
Assert-Reply ([pscustomobject]@{Delivered=$true;Result=0}) $true

function SamePath([string]$A,[string]$B) {
    return [string]::Equals([IO.Path]::GetFullPath($A).TrimEnd('\'),[IO.Path]::GetFullPath($B).TrimEnd('\'),[StringComparison]::OrdinalIgnoreCase)
}
function Hash([string]$Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash }
function Get-ProtectedPaths {
    foreach ($name in 'ApplicationData','LocalApplicationData','MyDocuments') {
        Join-Path ([Environment]::GetFolderPath($name,'DoNotVerify')) 'Rainmeter'
    }
    Join-Path ([Environment]::GetFolderPath('UserProfile','DoNotVerify')) 'AppData/LocalLow/Rainmeter'
}
$profile = [IO.Path]::GetFullPath([Environment]::GetFolderPath('UserProfile','DoNotVerify')).TrimEnd('\')
$stage = Join-Path $env:RUNNER_TEMP ('rainmeasure-desktop-' + [guid]::NewGuid().ToString('N'))
Assert-NotRedirected $stage
Require (-not ($stage.StartsWith($profile+'\',[StringComparison]::OrdinalIgnoreCase))) 'Staging is inside the current profile.'
$allProfiles = @(Get-CimInstance Win32_UserProfile | Where-Object LocalPath)
foreach ($entry in $allProfiles) {
    $prefix = [IO.Path]::GetFullPath($entry.LocalPath).TrimEnd('\')+'\'
    Require (-not $stage.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) 'Staging is inside a registered profile.'
}
Require (-not (Test-Path -LiteralPath $stage)) 'Staging already exists.'
[void](New-Item -ItemType Directory -Path $stage)
$control = Join-Path $stage 'watch-sentinel'
$sentinelWatch = [ProtectedDirectory]::new($control)
try {
    [void](New-Item -ItemType Directory -Path $control)
    Remove-Item -LiteralPath $control
    $deadline = [Diagnostics.Stopwatch]::StartNew()
    while ($sentinelWatch.Events -eq 0 -and $deadline.ElapsedMilliseconds -lt 3000) { Start-Sleep -Milliseconds 50 }
    Require ($sentinelWatch.Events -gt 0 -and $sentinelWatch.Errors -eq 0 -and -not (Test-Path -LiteralPath $control)) 'Transient file observation control failed.'
    Write-Host 'Negative control PASS: transient create/delete detected despite absent final snapshot.'
} finally { $sentinelWatch.Dispose() }
$exe = Join-Path $stage 'Rainmeter.exe'
$dll = Join-Path $stage 'Rainmeter.dll'
$hashes = @{}
foreach ($path in $exe,$dll) {
    $name = [IO.Path]::GetFileName($path)
    $src = Join-Path $NativeRoot "BuildOut/Release64/$name"
    Assert-NotRedirected $src
    $hashes[$name] = Hash $src
    Copy-Item -LiteralPath $src -Destination $path
    Assert-NotRedirected $path
    Require ((Hash $path) -ceq $hashes[$name]) 'Staged binary hash mismatch.'
    Write-Host "Staged $name SHA256=$($hashes[$name])"
}
$skins = Join-Path $stage 'Skins'
$clockDir = Join-Path $skins 'illustro/Clock'
[void](New-Item -ItemType Directory -Path $clockDir -Force)
$stock = Join-Path $NativeRoot 'Build/Skins/illustro/Clock/Clock.ini'
Copy-Item -LiteralPath $stock -Destination $clockDir
Write-Host "Inactive stock Clock.ini SHA256=$(Hash $stock)"
$langs = Join-Path $stage 'Languages'
pwsh -NoProfile -NonInteractive -File (Join-Path $NativeRoot 'Build/GenerateLanguages.ps1') -Locale en -RuntimeOnly -OutputDirectory $langs *> (Join-Path $env:RUNNER_TEMP 'language-generation.log')
Require ($LASTEXITCODE -eq 0) 'English runtime language generation failed.'
$language = Join-Path $langs '1033.rmlang'
Require ((Test-Path -LiteralPath $language -PathType Leaf) -and (Get-Item -LiteralPath $language).Length -gt 0) 'English resource missing.'
Write-Host "English 1033.rmlang SHA256=$(Hash $language)"
$ini = Join-Path $stage 'Rainmeter.ini'
$data = Join-Path $stage 'Rainmeter.data'
@"
[Rainmeter]
SkinPath=$skins
Language=1033
Logging=1
DisableAutoUpdate=1
[illustro\Clock]
Active=0
"@ | Set-Content -LiteralPath $ini -Encoding unicode
'[Rainmeter]' | Set-Content -LiteralPath $data -Encoding unicode
function Inventory {
    $result = @{}
    foreach ($item in Get-ChildItem -LiteralPath $stage -Recurse -Force) {
        Assert-NotRedirected $item.FullName
        $rel = [IO.Path]::GetRelativePath($stage,$item.FullName)
        $result[$rel] = if ($item.PSIsContainer) { 'DIR' } else { Hash $item.FullName }
    }
    return $result
}
$before = Inventory
# Reconfirm gate after native build and staging, before arming observation and launch.
Test-OwnedDesktop
$paths = @(Get-ProtectedPaths)
$watchers = @()
$registry = @()
$process = $null
$phase = 'arm protected state observation'
$forced = $false
$ownedPid = 0
$creation = $null
$session = [Diagnostics.Process]::GetCurrentProcess().SessionId
function Check-Protected {
    foreach ($monitor in $watchers) { Require ($monitor.Events -eq 0 -and $monitor.Errors -eq 0) 'Protected file path changed or observer failed.' }
    foreach ($monitor in $registry) { Require (-not $monitor.Changed) 'Protected registry parent name change observed.' }
    foreach ($path in $paths) { Require (-not (Test-Path -LiteralPath $path)) 'Protected path appeared.' }
    foreach ($key in 'Software/Classes/.rmskin','Software/Classes/Rainmeter.SkinInstaller','Software/Rainmeter') {
        Require (-not (Test-Path -LiteralPath ('HKCU:\'+$key.Replace('/','\')))) 'Protected registry key appeared.'
    }
}
function Assert-Process {
    Require ($null -ne $process -and -not $process.HasExited) 'Owned process unexpectedly exited.'
    $process.Refresh()
    Require ($process.Id -eq $ownedPid -and $process.StartTime -eq $creation -and $process.SessionId -eq $session -and $process.Handle -ne [IntPtr]::Zero) 'Owned process identity changed.'
    Require (SamePath $process.MainModule.FileName $exe) 'Owned image path mismatch.'
    $matches = @($process.Modules | Where-Object ModuleName -eq 'Rainmeter.dll')
    Require ($matches.Count -eq 1 -and (SamePath $matches[0].FileName $dll)) 'Loaded Rainmeter DLL is missing or wrong.'
    $all = @([Diagnostics.Process]::GetProcessesByName('Rainmeter'))
    try { Require ($all.Count -eq 1 -and $all[0].Id -eq $ownedPid) 'Ambiguous Rainmeter process population.' }
    finally { foreach ($p in $all) { $p.Dispose() } }
}
function Get-Pair {
    $windows = @([DesktopProbe]::Windows())
    Assert-NoSkin @($windows.ClassName)
    $relevant = @($windows | Where-Object ClassName -in @('DummyRainWClass','RainmeterTrayClass'))
    foreach ($w in $relevant) { Assert-Owner $w.Pid $ownedPid; Require (-not $w.Visible) 'Control or tray window unexpectedly visible.' }
    $owned = @($windows | Where-Object Pid -eq $ownedPid)
    Require (@($owned | Where-Object { $_.Visible -or $_.ClassName -eq '#32770' }).Count -eq 0) 'Owned visible or modal window detected.'
    $ctl = @($relevant | Where-Object ClassName -eq 'DummyRainWClass')
    $tray = @($relevant | Where-Object ClassName -eq 'RainmeterTrayClass')
    Require ($ctl.Count -le 1 -and $tray.Count -le 1) 'Ambiguous control or tray windows.'
    if ($ctl.Count -eq 0 -or $tray.Count -eq 0) { return $null }
    Require ([TargetMessage]::Title($ctl[0].Handle) -ceq 'Rainmeter control window') 'Unexpected control window title.'
    return [pscustomobject]@{Control=$ctl[0].Handle;Tray=$tray[0].Handle}
}
function Verify-Target([IntPtr]$Handle,[string]$Kind) {
    Assert-Process
    $pair = Get-Pair
    Require ($null -ne $pair -and $pair.$Kind -eq $Handle) 'Target window identity changed.'
    [uint32]$observed = 0
    Require ([DesktopProbe]::GetWindowThreadProcessId($Handle,[ref]$observed) -ne 0) 'Window owner lookup failed.'
    Assert-Owner $observed $ownedPid
}
function Check-Log([bool]$Required) {
    $log = Join-Path $stage 'Rainmeter.log'
    if (-not (Test-Path -LiteralPath $log)) { Require (-not $Required) 'Startup log absent.'; return $false }
    $lines = @(Get-Content -LiteralPath $log -Encoding utf8)
    Require (-not ($lines -match '^(ERRO|WARN)\b|Refreshing skin|Deactivating skin|Activating skin')) 'Native log reported error, warning or skin activity.'
    $expected = [ordered]@{Path=$stage;SkinPath=$skins;SettingsPath=$stage;IniFile=$ini}
    $complete = $true
    foreach ($key in $expected.Keys) {
        $pattern = ': '+[regex]::Escape($key)+': (.+)$'
        $found = @($lines | Where-Object { $_ -match $pattern })
        if ($found.Count -eq 0) { $complete=$false; continue }
        Require ($found.Count -eq 1) 'Duplicate startup path log.'
        [void]($found[0] -match $pattern)
        Require (SamePath $Matches[1] $expected[$key]) "Unexpected effective $key."
    }
    $complete = $complete -and [bool]($lines -match ': Language: English.*\(1033\)$') -and [bool]($lines -match ': Build commit: 638f0309')
    if ($Required) { Require $complete 'Startup log identity, paths or language incomplete.' }
    return $complete
}
try {
    foreach ($path in $paths) { $watchers += [ProtectedDirectory]::new($path) }
    foreach ($key in 'Software','Software\Classes') {
        $parent=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($key,$false)
        Require ($null -ne $parent) 'Protected registry parent missing.'
        $registry += [RegistryNames]::new($parent)
    }
    Check-Protected
    $phase = 'launch and wait for initialization'
    $process = Start-Process -FilePath $exe -WorkingDirectory $stage -PassThru
    $ownedPid = $process.Id
    $creation = $process.StartTime
    Require ($process.Handle -ne [IntPtr]::Zero -and $process.SessionId -eq $session) 'Launch handle or session invalid.'
    $timer = [Diagnostics.Stopwatch]::StartNew()
    $pair = $null
    while ($timer.ElapsedMilliseconds -lt 30000) {
        Require (-not $process.HasExited) 'Native process exited during startup.'
        Check-Protected
        $pair = Get-Pair
        $logReady = Check-Log $false
        if ($pair -and $logReady) { break }
        Start-Sleep -Milliseconds 100
    }
    Require ($null -ne $pair -and $logReady) 'Initialization deadline expired.'
    Assert-Process
    Require ((Hash $process.MainModule.FileName) -ceq $hashes['Rainmeter.exe']) 'Loaded EXE hash mismatch.'
    $module = @($process.Modules | Where-Object ModuleName -eq 'Rainmeter.dll')[0]
    Require ((Hash $module.FileName) -ceq $hashes['Rainmeter.dll']) 'Loaded DLL hash mismatch.'
    Write-Host 'Owned handle, creation time, PID, session, image and loaded DLL verified; actual startup paths and English language match staged configuration.'
    Write-Host "Loaded Rainmeter.exe SHA256=$($hashes['Rainmeter.exe']); Rainmeter.dll SHA256=$($hashes['Rainmeter.dll'])"
    $phase = 'steady observation'
    Verify-Target $pair.Control 'Control'
    Assert-Reply ([TargetMessage]::SendNull($pair.Control)) $false
    Verify-Target $pair.Tray 'Tray'
    Assert-Reply ([TargetMessage]::SendNull($pair.Tray)) $false
    $steady = [Diagnostics.Stopwatch]::StartNew()
    $samples = 0
    while ($steady.ElapsedMilliseconds -lt 5000) {
        Check-Protected
        $now = Get-Pair
        Require ($null -ne $now -and $now.Control -eq $pair.Control -and $now.Tray -eq $pair.Tray) 'Owned window pair changed during observation.'
        Require (Check-Log $true) 'Startup log no longer valid.'
        $samples++
        Start-Sleep -Milliseconds 100
    }
    Verify-Target $pair.Tray 'Tray'
    Assert-Reply ([TargetMessage]::Copy($pair.Tray,5101,'illustro\Clock')) $true
    Verify-Target $pair.Control 'Control'
    Assert-Reply ([TargetMessage]::SendNull($pair.Control)) $false
    Write-Host "Steady observation PASS: durationMs=$($steady.ElapsedMilliseconds) samples=$samples; zero visible/modal or meter windows, successful null skin query, responsive control/tray."
    $phase = 'targeted ordinary quit'
    Verify-Target $pair.Control 'Control'
    Assert-Reply ([TargetMessage]::Copy($pair.Control,1,'!Quit')) $false
    Require ($process.WaitForExit(15000)) 'Ordinary quit timed out.'
    Assert-Exit $process.HasExited $process.ExitCode $forced
    $left = @([Diagnostics.Process]::GetProcessesByName('Rainmeter'))
    try { Require ($left.Count -eq 0) 'Rainmeter process remained after exit.' }
    finally { foreach ($p in $left) { $p.Dispose() } }
    Require (@([DesktopProbe]::Windows() | Where-Object { $_.Pid -eq $ownedPid -or $_.ClassName -in @('DummyRainWClass','RainmeterTrayClass','RainmeterMeterWindow') }).Count -eq 0) 'Owned or relevant windows remained after exit.'
    Write-Host 'Ordinary exit PASS: targeted WM_COPYDATA delivered; process exit code 0; no remaining process or windows.'
    $phase = 'post-exit profile and staged state'
    Start-Sleep -Milliseconds 1500
    Check-Protected
    Write-Host 'Protected profile observation PASS: four absent paths watched; zero relevant events/errors; two registry parent name notifications unsignaled; all protected paths/keys still absent.'
    Require (Check-Log $true) 'Final startup log invalid.'
    $after=Inventory
    foreach ($name in @((@($before.Keys) + @($after.Keys)) | Sort-Object -Unique)) {
        if (-not $before.ContainsKey($name)) {
            Require ($name -in @('Rainmeter.log','Rainmeter.stats','Skins\@Vault','Skins\@Vault\Plugins','Layouts','Plugins','Addons')) 'Unexpected generated staged item.'
            Write-Host "Staged generated: $name"
        } elseif (-not $after.ContainsKey($name)) {
            throw 'Staged input removed.'
        } elseif ($before[$name] -cne $after[$name]) {
            Require ($name -in @('Rainmeter.ini','Rainmeter.data')) 'Unexpected modified staged input.'
            Write-Host "Staged modified: $name"
        }
    }
    Require ((Get-Content -LiteralPath $ini -Raw) -match '(?m)^Active=0\r?$') 'Inactive config changed.'
    Write-Host 'PORTABLE DESKTOP QUALIFICATION PASS: instance, settings, zero loaded skins, ordinary exit and protected scope.'
} catch {
    # Do not publish raw paths, personal identifiers, or profile contents.
    Write-Host "Portable failure phase: $phase; $($_.Exception.GetType().Name)"
    if ($_.Exception.Message -match '^[A-Za-z][A-Za-z0-9 ,.:;()/-]+[.!]$') { Write-Host $_.Exception.Message }
    throw 'Portable desktop qualification failed; inspect sanitized phase and diagnostic.'
} finally {
    if ($process) {
        if (-not $process.HasExited) {
            # Cleanup only through the captured handle/creation identity, never a name or broadcast.
            if ($process.Id -eq $ownedPid -and $process.StartTime -eq $creation -and $process.SessionId -eq $session -and $process.Handle -ne [IntPtr]::Zero -and (SamePath $process.MainModule.FileName $exe)) {
                $forced=$true
                $process.Kill()
                [void]$process.WaitForExit(5000)
                Write-Host "Failure cleanup: forced owned process exit=$($process.HasExited); never a passing exit."
            } else { Write-Host 'Failure cleanup: ownership ambiguous; no command or kill sent; disposable VM teardown required.' }
        }
        $process.Dispose()
    }
    foreach ($monitor in $watchers) { $monitor.Dispose() }
    foreach ($monitor in $registry) { $monitor.Dispose() }
    Write-Host 'Task-owned staging and raw build/observation logs remain runner-local for disposable VM teardown; no upload.'
}
