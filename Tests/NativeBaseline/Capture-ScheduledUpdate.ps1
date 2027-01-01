# Task 2.1 reference capture. PowerShell Core 7, disposable GitHub-hosted Windows x64 only.
# Reuses Task 1.2 protection and process primitives. No elevation or profile changes.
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
$fixtureDir = Join-Path $skins 'RainMeasureScheduled'
[void](New-Item -ItemType Directory -Path $fixtureDir -Force)
$fixture = Join-Path $PSScriptRoot 'Fixture/Scheduled.ini'
$stagedFixture = Join-Path $fixtureDir 'Scheduled.ini'
$inputFile = Join-Path $PSScriptRoot 'inputs.json'
$inputs = Get-Content -LiteralPath $inputFile -Raw | ConvertFrom-Json
Require ($inputs.schema -eq 1 -and $inputs.config -ceq 'RainMeasureScheduled' -and $inputs.file -ceq 'Scheduled.ini' -and $inputs.timerMilliseconds -eq 2000 -and $inputs.quietMilliseconds -eq 4500 -and $inputs.startupInput -eq 25 -and ($inputs.scheduledInputs -join ',') -ceq '25,25,75,75,25,25' -and $inputs.repeatAfterRefresh) 'Unexpected input manifest.'
Copy-Item -LiteralPath $fixture -Destination $stagedFixture
Assert-NotRedirected $stagedFixture
Require ((Hash $fixture) -ceq (Hash $stagedFixture)) 'Fixture identity mismatch.'
Write-Host "Fixture Scheduled.ini SHA256=$(Hash $stagedFixture)"
Write-Host "Input manifest SHA256=$(Hash $inputFile)"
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
HardwareAcceleration=0
[RainMeasureScheduled]
Active=0
WindowX=64
WindowY=64
AnchorX=0
AnchorY=0
AlwaysOnTop=1
OnHover=0
Draggable=0
SnapEdges=0
ClickThrough=0
KeepOnScreen=1
SavePosition=1
StartHidden=0
AutoSelectScreen=0
Zoom=100
AlphaValue=255
FadeDuration=0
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
    $relevant = @($windows | Where-Object ClassName -in @('DummyRainWClass','RainmeterTrayClass'))
    foreach ($w in $relevant) { Assert-Owner $w.Pid $ownedPid; Require (-not $w.Visible) 'Control or tray window unexpectedly visible.' }
    $skinWindows = @($windows | Where-Object ClassName -eq 'RainmeterMeterWindow')
    foreach ($w in $skinWindows) { Assert-Owner $w.Pid $ownedPid }
    Require ($skinWindows.Count -le 1 -and ($script:allowSkin -or $skinWindows.Count -eq 0)) 'Unexpected or ambiguous skin window.'
    $owned = @($windows | Where-Object Pid -eq $ownedPid)
    Require (@($owned | Where-Object { ($_.Visible -and $_.ClassName -ne 'RainmeterMeterWindow') -or $_.ClassName -eq '#32770' }).Count -eq 0) 'Owned unrelated visible or modal window detected.'
    $skinHandle = if ($skinWindows.Count -eq 1) { $skinWindows[0].Handle } else { [IntPtr]::Zero }
    $ctl = @($relevant | Where-Object ClassName -eq 'DummyRainWClass')
    $tray = @($relevant | Where-Object ClassName -eq 'RainmeterTrayClass')
    Require ($ctl.Count -le 1 -and $tray.Count -le 1) 'Ambiguous control or tray windows.'
    if ($ctl.Count -eq 0 -or $tray.Count -eq 0) { return $null }
    Require ([TargetMessage]::Title($ctl[0].Handle) -ceq 'Rainmeter control window') 'Unexpected control window title.'
    return [pscustomobject]@{Control=$ctl[0].Handle;Tray=$tray[0].Handle;Skin=$skinHandle}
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
    Require (-not ($lines -match '^(ERRO|WARN)\b')) 'Native log reported error or warning.'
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
# Actual visible rows are decoded separately from the trace. Controls use synthetic pixels only.
Add-Type -Path (Join-Path $PSScriptRoot 'VisibleProbe.cs')
function Reject-Visual([scriptblock]$Probe,[string]$Reason) {
    try { & $Probe | Out-Null } catch {
        $cause=$_.Exception
        while ($cause.InnerException) { $cause=$cause.InnerException }
        Require ($cause.Message -ceq $Reason) 'Unexpected visual rejection reason.'
        Write-Host "Negative control PASS: $Reason"
        return
    }
    throw 'Invalid visual evidence accepted.'
}
[uint32[]]$testRow = @((@(0x00ff00)*40) + (@(0x202020)*120))
Require ([VisibleProbe]::Decode($testRow,0x00ff00) -eq 40 -and [VisibleProbe]::DecodeCounter(32) -eq 2) 'Pixel decoder positive control failed.'
[uint32[]]$broken = $testRow.Clone()
$broken[159]=0x00ff00
Reject-Visual { [VisibleProbe]::Decode($broken,0x00ff00) } 'Noncontiguous colored pixel run.'
$broken[0]=0x0000ff
Reject-Visual { [VisibleProbe]::Decode($broken,0x00ff00) } 'Unrecognized fixture pixel color.'
Reject-Visual { [VisibleProbe]::DecodeCounter(17) } 'Counter marks do not decode to whole actions.'

# Read only the portable INI, parsing the deliberately small authored grammar.
function Read-Settings {
    $map = @{}
    $section = ''
    foreach ($line in Get-Content -LiteralPath $ini) {
        if ($line -match '^\s*$') { continue }
        if ($line -match '^\[([A-Za-z0-9]+)\]$') { $section=$Matches[1]; continue }
        Require ($section -ne '' -and $line -match '^([A-Za-z0-9]+)=(.*)$') 'Unexpected portable INI syntax.'
        $key = "$section/$($Matches[1])"
        Require (-not $map.ContainsKey($key)) 'Duplicate portable INI key.'
        $map[$key] = $Matches[2]
    }
    return $map
}
function Compare-Settings($Before,$After) {
    foreach ($key in @((@($Before.Keys)+@($After.Keys)) | Sort-Object -Unique)) {
        if (-not $Before.ContainsKey($key) -or -not $After.ContainsKey($key) -or $Before[$key] -cne $After[$key]) {
            # Keys originate only in the private authored INI. Do not print values or paths.
            Write-Host "Semantic settings discrepancy: $key"
            throw 'Unexpected semantic portable settings change.'
        }
    }
}
$beforeSettings = Read-Settings
$script:allowSkin=$false
$script:tracePhase='inactive'
$script:records=[Collections.Generic.List[object]]::new()
$script:markers=[Collections.Generic.List[string]]::new()
$script:callbackCount=0
function Emit-Record([System.Collections.IDictionary]$Record) {
    $Record['seq'] = $script:records.Count + 1
    $Record['phase'] = $script:tracePhase
    $entry=[pscustomobject]$Record
    $script:records.Add($entry)
    Write-Host ('RM21_RECORD '+($entry | ConvertTo-Json -Compress -Depth 5))
}
function Read-Trace {
    $log = Join-Path $stage 'Rainmeter.log'
    if (-not (Test-Path -LiteralPath $log)) { return }
    # Keep incomplete last line out until the next read; verify the observed prefix.
    $stream=[IO.File]::Open($log,[IO.FileMode]::Open,[IO.FileAccess]::Read,([IO.FileShare]::ReadWrite -bor [IO.FileShare]::Delete))
    $reader=[IO.StreamReader]::new($stream,[Text.Encoding]::UTF8,$true)
    try { $raw=$reader.ReadToEnd() } finally { $reader.Dispose() }
    $lines=@($raw -split '\r?\n')
    $complete=@()
    if ($lines.Count -gt 1) { $complete=@($lines[0..($lines.Count-2)]) }
    $found=@($complete | Where-Object { $_ -match 'RM21\|' })
    Require ($found.Count -ge $script:markers.Count -and $found.Count -le 300) 'Trace truncated or exceeded finite bound.'
    for ($i=0; $i -lt $found.Count; $i++) {
        $line=$found[$i]
        if ($i -lt $script:markers.Count) {
            Require ($script:markers[$i] -ceq $line) 'Previously observed trace prefix changed.'
            continue
        }
        $pattern='^NOTE \([^)]*\) .*: RM21\|(Fast|Slow|Bar|Skin)\|(update|change|refresh|close)\|(\d+)\|(\d+)\|(\d+)\|(\d+)\|(\d+)$'
        if ($line -notmatch $pattern) {
            $suffix=$line.Substring($line.IndexOf('RM21|'))
            if ($suffix.Length -lt 160 -and $suffix -match '^RM21\|[A-Za-z0-9|\[\]#&_.+ -]+$') { Write-Host "Malformed marker: $suffix" }
            throw 'Malformed callback marker.'
        }
        $script:markers.Add($line)
        $script:callbackCount++
        Emit-Record ([ordered]@{kind='callback'; section=$Matches[1]; action=$Matches[2]; tick=[int]$Matches[3]; step=[int]$Matches[4]; fast=[int]$Matches[5]; slow=[int]$Matches[6]; actions=[int]$Matches[7]})
    }
}
function Find-LastUpdate {
    $found=@($script:records | Where-Object { $_.kind -eq 'callback' -and $_.section -eq 'Skin' -and $_.action -eq 'update' })
    if ($found.Count -eq 0) { return $null }
    return $found[-1]
}
function Get-SkinHandle([bool]$Required) {
    Verify-Target $pair.Tray 'Tray'
    $reply=[TargetMessage]::Copy($pair.Tray,5101,'RainMeasureScheduled')
    Assert-Reply $reply $false
    $windows=Get-Pair
    if ($Required) {
        Require ($reply.Result -ne 0 -and $windows.Skin -ne [IntPtr]::Zero -and $reply.Result -eq [uint64]$windows.Skin.ToInt64()) 'Tray query and enumerated skin handle disagree.'
        Verify-Target $windows.Skin 'Skin'
        return $windows.Skin
    }
    Require ($reply.Result -eq 0 -and $windows.Skin -eq [IntPtr]::Zero) 'Skin not absent from query and enumeration.'
    return [IntPtr]::Zero
}
function Send-Command([string]$Name,[string]$Text) {
    Read-Trace
    Verify-Target $pair.Control 'Control'
    Emit-Record ([ordered]@{kind='command'; command=$Name})
    Assert-Reply ([TargetMessage]::Copy($pair.Control,1,$Text)) $false
}
function Wait-Checkpoint([int]$Step,[bool]$RefreshMarker,[int]$AfterSequence) {
    $timer=[Diagnostics.Stopwatch]::StartNew()
    while ($timer.ElapsedMilliseconds -lt 7000) {
        Check-Protected
        Assert-Process
        $null=Get-Pair
        Read-Trace
        $last=Find-LastUpdate
        if ($last -and $last.seq -gt $AfterSequence) {
            Require ($last.step -le $Step) 'Scheduled update boundary missed.'
            if ($last.step -eq $Step) {
                if (-not $RefreshMarker -or @($script:records | Where-Object { $_.kind -eq 'callback' -and $_.action -eq 'refresh' -and $_.tick -eq $last.tick -and $_.seq -gt $last.seq }).Count -eq 1) {
                    return $last
                }
            }
        }
        Start-Sleep -Milliseconds 35
    }
    throw 'Timed out awaiting actual update boundary.'
}
function Capture-Checkpoint($Boundary) {
    $timer=[Diagnostics.Stopwatch]::StartNew()
    $previous=$null
    $deadline=1350
    while ($timer.ElapsedMilliseconds -lt $deadline) {
        Read-Trace
        Require ((Find-LastUpdate).seq -eq $Boundary.seq) 'Next update arrived before visual checkpoint.'
        $handle=Get-SkinHandle $true
        if (-not [DesktopProbe]::IsWindowVisible($handle)) { Start-Sleep -Milliseconds 50; continue }
        Verify-Target $handle 'Skin'
        $sample=[VisibleProbe]::Capture($handle)
        Read-Trace
        Require ((Find-LastUpdate).seq -eq $Boundary.seq) 'Update interleaved with visible observation.'
        if ($previous -and $previous.BarPixels -eq $sample.BarPixels -and $previous.CounterPixels -eq $sample.CounterPixels -and $previous.X -eq $sample.X -and $previous.Y -eq $sample.Y) {
            Emit-Record ([ordered]@{kind='visual'; boundary=$Boundary.seq; tick=$Boundary.tick; step=$Boundary.step; barPixels=$sample.BarPixels; counterPixels=$sample.CounterPixels; visibleActions=$sample.Counter; x=$sample.X; y=$sample.Y; width=$sample.Width; height=$sample.Height; dpi=$sample.Dpi; displayWidth=$sample.ScreenWidth; displayHeight=$sample.ScreenHeight; settledSamples=2})
            # Compare actual observations only after publishing both. Do not replace discrepant data.
            Require ([Math]::Abs($sample.BarPixels - (160*$Boundary.fast/100)) -le 1 -and $sample.Counter -eq $Boundary.actions) 'Visible frame does not corroborate the actual callback boundary.'
            return
        }
        $previous=$sample
        Start-Sleep -Milliseconds 120
    }
    throw 'Visible fixture did not settle within bounded observation.'
}
function Capture-Phase([int]$AfterSequence,[string]$ScheduledPhase) {
    $initial=Wait-Checkpoint 0 $true $AfterSequence
    Capture-Checkpoint $initial
    Require ($initial.fast -eq $inputs.startupInput) 'Initial input differs from manifest.'
    $script:tracePhase=$ScheduledPhase
    $last=$initial
    for ($step=1;$step -le $inputs.scheduledInputs.Count;$step++) {
        $next=Wait-Checkpoint $step $false $last.seq
        Capture-Checkpoint $next
        Require ($next.fast -eq $inputs.scheduledInputs[$step-1]) 'Scheduled input differs from manifest.'
        $last=$next
    }
    return $last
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
    $phase='inactive ready'
    Verify-Target $pair.Control 'Control'
    Assert-Reply ([TargetMessage]::SendNull($pair.Control)) $false
    $null=Get-SkinHandle $false
    Require ((Read-Settings)['RainMeasureScheduled/Active'] -eq '0') 'Fixture unexpectedly active before activation.'
    Read-Trace
    Require ($script:callbackCount -eq 0) 'Unexpected callbacks before activation.'
    $phase='activation and scheduled inputs'
    $script:allowSkin=$true
    $script:tracePhase='startup'
    Send-Command 'activate' '!ActivateConfig "RainMeasureScheduled" "Scheduled.ini"'
    $activationSeq=$script:records.Count
    $last=Capture-Phase $activationSeq 'scheduled-initial'
    Require ((Read-Settings)['RainMeasureScheduled/Active'] -eq '1') 'Active state not persisted.'
    $phase='refresh and repeated scheduled inputs'
    $script:tracePhase='refresh'
    Send-Command 'refresh' '!Refresh "RainMeasureScheduled"'
    $refreshSeq=$script:records.Count
    $last=Capture-Phase $refreshSeq 'scheduled-refresh'
    $oldHandle=Get-SkinHandle $true
    $phase='explicit unload and destruction'
    $script:tracePhase='unload'
    Send-Command 'unload' '!DeactivateConfig "RainMeasureScheduled"'
    $unloadSeq=$script:records.Count
    $timer=[Diagnostics.Stopwatch]::StartNew()
    $removed=$false
    while ($timer.ElapsedMilliseconds -lt 7000) {
        Check-Protected
        Assert-Process
        Read-Trace
        $windows=Get-Pair
        $closed=@($script:records | Where-Object {$_.kind -eq 'callback' -and $_.action -eq 'close' -and $_.seq -gt $unloadSeq})
        if ($windows.Skin -eq [IntPtr]::Zero -and -not [VisibleProbe]::IsWindow($oldHandle) -and $closed.Count -eq 1) {
            $null=Get-SkinHandle $false
            $removed=$true
            break
        }
        Start-Sleep -Milliseconds 35
    }
    Require $removed 'Completed unload was not observed.'
    Require ((Read-Settings)['RainMeasureScheduled/Active'] -eq '0') 'Inactive state not persisted.'
    Emit-Record ([ordered]@{kind='removal'; closeBoundary=$closed[0].seq; windowDestroyed=$true; trayNull=$true; processAlive=$true})
    $script:allowSkin=$false
    $phase='post unload quiet interval'
    $script:tracePhase='quiet'
    $quietCount=$script:callbackCount
    $quiet=[Diagnostics.Stopwatch]::StartNew()
    $samples=0
    while ($quiet.ElapsedMilliseconds -lt $inputs.quietMilliseconds) {
        Check-Protected
        Assert-Process
        $null=Get-Pair
        Read-Trace
        Require ($script:callbackCount -eq $quietCount) 'Late callback after completed unload.'
        $samples++
        Start-Sleep -Milliseconds 100
    }
    $null=Get-SkinHandle $false
    Emit-Record ([ordered]@{kind='quiet'; durationMs=$quiet.ElapsedMilliseconds; samples=$samples; callbacks=0; processAlive=$true})
    $script:tracePhase='quit'
    Emit-Record ([ordered]@{kind='command'; command='quit'})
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
            Require ($name -in @('Rainmeter.ini')) 'Unexpected modified staged input.'
            Write-Host "Staged modified: $name"
        }
    }
    Read-Trace
    Require ($script:callbackCount -eq $quietCount) 'Late callback after ordinary exit.'
    Compare-Settings $beforeSettings (Read-Settings)
    Write-Host 'Semantic settings and inventory PASS: Active returned to 0; all configured keys unchanged; staged data and fixture unchanged.'
    Write-Host 'SCHEDULED CHARACTERIZATION PASS: capture, lifecycle, ordinary exit and protected scope.'
} catch {
    # Do not publish raw paths, personal identifiers, or profile contents.
    Write-Host "Scheduled failure phase: $phase; $($_.Exception.GetType().Name)"
    $cause=$_.Exception
    while ($cause.InnerException) { $cause=$cause.InnerException }
    if ($cause.Message -match '^[A-Za-z][A-Za-z0-9 ,.:;()/-]+[.!]$') { Write-Host $cause.Message }
    throw 'Scheduled characterization failed; inspect sanitized phase and diagnostic.'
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
