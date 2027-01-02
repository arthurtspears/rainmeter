# Task 2.1 desktop gate, recovered from the qualified Task 1.2 controller.
# No account, service, or profile writes.
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

Add-Type -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
public static class DesktopProbe {
    private delegate bool EnumProc(IntPtr hwnd, IntPtr parameter);
    [StructLayout(LayoutKind.Sequential)]
    private struct Flags { public int Inherit, Reserved; public uint Value; }
    [DllImport("user32.dll", SetLastError=true)] static extern IntPtr GetProcessWindowStation();
    [DllImport("user32.dll", SetLastError=true)] static extern IntPtr GetThreadDesktop(uint thread);
    [DllImport("kernel32.dll")] static extern uint GetCurrentThreadId();
    [DllImport("user32.dll", SetLastError=true)] static extern IntPtr OpenInputDesktop(uint flags, bool inherit, uint access);
    [DllImport("user32.dll", SetLastError=true)] static extern bool CloseDesktop(IntPtr desktop);
    [DllImport("user32.dll", EntryPoint="GetUserObjectInformationW", CharSet=CharSet.Unicode, SetLastError=true)]
    static extern bool GetName(IntPtr handle, int index, StringBuilder text, uint length, out uint needed);
    [DllImport("user32.dll", EntryPoint="GetUserObjectInformationW", SetLastError=true)]
    static extern bool GetFlags(IntPtr handle, int index, out Flags flags, uint length, out uint needed);
    [DllImport("user32.dll", SetLastError=true)] static extern bool EnumDesktopWindows(IntPtr desktop, EnumProc callback, IntPtr parameter);
    [DllImport("user32.dll", SetLastError=true)] static extern bool EnumWindows(EnumProc callback, IntPtr parameter);
    [DllImport("user32.dll", SetLastError=true, CharSet=CharSet.Unicode)] static extern int GetClassName(IntPtr hwnd, StringBuilder name, int size);
    [DllImport("user32.dll")] public static extern bool IsWindowVisible(IntPtr hwnd);
    [DllImport("user32.dll")] public static extern uint GetWindowThreadProcessId(IntPtr hwnd, out uint pid);
    [DllImport("user32.dll")] public static extern IntPtr GetShellWindow();
    [DllImport("kernel32.dll", CharSet=CharSet.Unicode)] static extern IntPtr GetModuleHandle(string name);
    [DllImport("user32.dll", CharSet=CharSet.Unicode, SetLastError=true)] static extern IntPtr CreateWindowEx(uint ex, string cls, string title, uint style, int x, int y, int w, int h, IntPtr parent, IntPtr menu, IntPtr instance, IntPtr param);
    [DllImport("user32.dll", SetLastError=true)] static extern bool DestroyWindow(IntPtr hwnd);
    [DllImport("wtsapi32.dll", SetLastError=true)] static extern bool WTSQuerySessionInformation(IntPtr server, int session, int info, out IntPtr buffer, out uint length);
    [DllImport("wtsapi32.dll")] static extern void WTSFreeMemory(IntPtr buffer);
    private static void Require(bool ok, string stage) {
        if (!ok) throw new InvalidOperationException(stage + " (Win32 " + Marshal.GetLastWin32Error() + ")");
    }
    private static string Name(IntPtr h) {
        StringBuilder b = new StringBuilder(256);
        uint n;
        Require(h != IntPtr.Zero && GetName(h, 2, b, (uint)b.Capacity * 2, out n), "User object name unavailable");
        return b.ToString();
    }
    private static int Wts(int session, int info, bool shortValue) {
        IntPtr b; uint length;
        Require(WTSQuerySessionInformation(IntPtr.Zero, session, info, out b, out length), "WTS query failed");
        try {
            Require(length >= (shortValue ? 2 : 4), "WTS data incomplete");
            return shortValue ? Marshal.ReadInt16(b) : Marshal.ReadInt32(b);
        } finally { WTSFreeMemory(b); }
    }
    public sealed class Window {
        public IntPtr Handle; public uint Pid; public string ClassName; public bool Visible;
    }
    public static Window[] Windows() {
        List<Window> result = new List<Window>();
        EnumProc callback = (h, p) => {
            uint id; GetWindowThreadProcessId(h, out id);
            StringBuilder name = new StringBuilder(256);
            if (GetClassName(h, name, name.Capacity) > 0)
                result.Add(new Window { Handle=h, Pid=id, ClassName=name.ToString(), Visible=IsWindowVisible(h) });
            return true;
        };
        Require(EnumWindows(callback, IntPtr.Zero), "EnumWindows failed");
        return result.ToArray();
    }
    public static string Check() {
        int session = Process.GetCurrentProcess().SessionId;
        IntPtr station = GetProcessWindowStation(), thread = GetThreadDesktop(GetCurrentThreadId());
        string stationName = Name(station), threadName = Name(thread);
        Flags flags; uint n;
        Require(GetFlags(station, 1, out flags, (uint)Marshal.SizeOf<Flags>(), out n), "Window station flags unavailable");
        int state = Wts(session, 8, false), protocol = Wts(session, 16, true);
        Console.WriteLine("Desktop observation: sessionNonzero={0} WTSState={1} protocol={2} stationInteractive={3} stationVisible={4} threadDefault={5}",
            session != 0, state, protocol, stationName == "WinSta0", (flags.Value & 1) != 0, threadName == "Default");
        Require(session != 0 && state == 0 && stationName == "WinSta0" && (flags.Value & 1) != 0 && threadName == "Default",
            "Not an active interactive window station and desktop");
        IntPtr input = OpenInputDesktop(0, false, 0x41);
        Require(input != IntPtr.Zero, "Input desktop inaccessible");
        try {
            bool same = Name(input) == threadName;
            Console.WriteLine("Input desktop matches thread default={0}", same);
            Require(same, "Input desktop differs from thread desktop");
            IntPtr probe = CreateWindowEx(0, "STATIC", "", 0x80000000, 0, 0, 1, 1, IntPtr.Zero, IntPtr.Zero, GetModuleHandle(null), IntPtr.Zero);
            Require(probe != IntPtr.Zero, "Cannot create hidden observer window");
            try {
                uint pid; GetWindowThreadProcessId(probe, out pid);
                bool inInput = false;
                EnumProc callback = (h, p) => { if (h == probe) inInput = true; return true; };
                Require(EnumDesktopWindows(input, callback, IntPtr.Zero), "Cannot enumerate input desktop");
                bool inWindows = Array.Exists(Windows(), w => w.Handle == probe && w.Pid == pid && !w.Visible);
                Require(inInput && inWindows && pid == Process.GetCurrentProcess().Id && !IsWindowVisible(probe), "Cannot identify own hidden window");
                Console.WriteLine("Hidden self-window enumeration PASS; shellWindowPresent={0}", GetShellWindow() != IntPtr.Zero);
            } finally { Require(DestroyWindow(probe), "Cannot destroy owned observer window"); }
        } finally { Require(CloseDesktop(input), "Cannot close input desktop handle"); }
        return protocol == 0 ? "console" : protocol == 2 ? "RDP" : "other-active";
    }
}
'@

function Assert-NotRedirected([string]$Path) {
    if (-not [IO.Path]::IsPathFullyQualified($Path)) { throw 'Unqualified known folder.' }
    $current = [IO.Path]::GetFullPath($Path)
    while ($current) {
        if (Test-Path -LiteralPath $current) {
            $item = Get-Item -LiteralPath $current -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Reparse point in protected or staging path.' }
        }
        $parent = [IO.Path]::GetDirectoryName($current)
        if (-not $parent -or $parent -eq $current) { break }
        $current = $parent
    }
}

function Test-OwnedDesktop {
    if ($env:RUNNER_ENVIRONMENT -cne 'github-hosted' -or $env:RUNNER_OS -cne 'Windows' -or
        $env:RUNNER_ARCH -cne 'X64' -or -not [Environment]::Is64BitProcess -or
        [Runtime.InteropServices.RuntimeInformation]::OSArchitecture -ne 'X64') { throw 'Not the authorized GitHub-hosted Windows x64 runner.' }
    $os = Get-CimInstance Win32_OperatingSystem
    Write-Host "Provider=github-hosted OS=$($os.Caption) version=$($os.Version) ImageOS=$env:ImageOS ImageVersion=$env:ImageVersion PS=$($PSVersionTable.PSVersion)"
    $sessionType = [DesktopProbe]::Check()
    Write-Host "Interactive session type=$sessionType"
    $who = [Security.Principal.WindowsIdentity]::GetCurrent()
    try {
        $profile = [Environment]::GetFolderPath('UserProfile', 'DoNotVerify')
        $wmiProfile = @(Get-CimInstance Win32_UserProfile -Filter ("SID='{0}'" -f $who.User.Value))
        if ($wmiProfile.Count -ne 1 -or -not $wmiProfile[0].Loaded -or $wmiProfile[0].Special -or
            -not [string]::Equals([IO.Path]::GetFullPath($wmiProfile[0].LocalPath), [IO.Path]::GetFullPath($profile), [StringComparison]::OrdinalIgnoreCase)) {
            throw 'Current disposable profile provenance unresolved.'
        }
    } finally { $who.Dispose() }
    Assert-NotRedirected $profile
    $prefix = [IO.Path]::GetFullPath($profile).TrimEnd('\') + '\'
    $folders = @(
        [Environment]::GetFolderPath('ApplicationData','DoNotVerify')
        [Environment]::GetFolderPath('LocalApplicationData','DoNotVerify')
        [Environment]::GetFolderPath('MyDocuments','DoNotVerify')
    )
    foreach ($path in $folders) {
        Assert-NotRedirected $path
        if (-not [IO.Path]::GetFullPath($path).StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) { throw 'Known folder outside disposable profile.' }
        if (Test-Path -LiteralPath (Join-Path $path 'Rainmeter')) { throw 'Existing Rainmeter state in protected profile.' }
    }
    $localLow = Join-Path $profile 'AppData/LocalLow'
    Assert-NotRedirected $localLow
    if (Test-Path -LiteralPath (Join-Path $localLow 'Rainmeter')) { throw 'Existing local-low Rainmeter state.' }
    foreach ($key in 'Software/Classes/.rmskin','Software/Classes/Rainmeter.SkinInstaller','Software/Rainmeter') {
        $regPath = 'HKCU:\' + $key.Replace('/','\')
        if (Test-Path -LiteralPath $regPath) { throw 'Existing Rainmeter per-user association or application registry state.' }
    }
    $processes = @([Diagnostics.Process]::GetProcessesByName('Rainmeter'))
    try { if ($processes.Count -ne 0) { throw 'Existing Rainmeter process.' } }
    finally { foreach ($p in $processes) { $p.Dispose() } }
    $windows = @([DesktopProbe]::Windows() | Where-Object { $_.ClassName -in @('DummyRainWClass','RainmeterTrayClass','RainmeterMeterWindow') })
    if ($windows.Count -ne 0) { throw 'Existing Rainmeter control, tray or skin window.' }
    Write-Host 'PROFILE PREFLIGHT PASS: current loaded non-special profile, known folders contained and not redirected; protected paths and keys absent; no Rainmeter processes or windows.'
}

Test-OwnedDesktop
Write-Host 'DESKTOP PREFLIGHT PASS: provider-isolated machine, active interactive desktop, hidden-window observation, clean profile/instance baseline.'
