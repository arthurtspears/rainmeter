// Task 2.1 only. Read desktop pixels in the two verified fixture rows.
// No screenshots, foreground changes, window manipulation or file writes.
using System;
using System.Runtime.InteropServices;

public static class VisibleProbe
{
    [StructLayout(LayoutKind.Sequential)]
    struct Rect { public int Left, Top, Right, Bottom; }
    [StructLayout(LayoutKind.Sequential)]
    struct Point { public int X, Y; public Point(int x, int y) { X=x; Y=y; } }

    [DllImport("user32.dll")] static extern IntPtr SetThreadDpiAwarenessContext(IntPtr context);
    [DllImport("user32.dll")] static extern uint GetDpiForWindow(IntPtr window);
    [DllImport("user32.dll")] static extern bool GetWindowRect(IntPtr window, out Rect bounds);
    [DllImport("user32.dll")] static extern bool IsWindowVisible(IntPtr window);
    [DllImport("user32.dll")] public static extern bool IsWindow(IntPtr window);
    [DllImport("user32.dll")] static extern IntPtr WindowFromPoint(Point point);
    [DllImport("user32.dll")] static extern int GetSystemMetrics(int metric);
    [DllImport("user32.dll")] static extern IntPtr GetDC(IntPtr window);
    [DllImport("user32.dll")] static extern int ReleaseDC(IntPtr window, IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern IntPtr CreateCompatibleBitmap(IntPtr dc, int w, int h);
    [DllImport("gdi32.dll")] static extern IntPtr SelectObject(IntPtr dc, IntPtr obj);
    [DllImport("gdi32.dll")] static extern bool DeleteObject(IntPtr obj);
    [DllImport("gdi32.dll")] static extern bool DeleteDC(IntPtr dc);
    [DllImport("gdi32.dll")] static extern bool BitBlt(IntPtr dest, int x, int y, int w, int h, IntPtr src, int sx, int sy, uint rop);
    [DllImport("gdi32.dll")] static extern uint GetPixel(IntPtr dc, int x, int y);

    public sealed class Sample
    {
        public int X, Y, Width, Height, ScreenWidth, ScreenHeight, BarPixels, CounterPixels, Counter;
        public uint Dpi;
    }

    static void Require(bool ok, string reason)
    {
        if (!ok) throw new InvalidOperationException(reason);
    }

    static bool Near(uint actual, uint expected)
    {
        if (actual == 0xffffffff) return false;
        for (int shift=0; shift<24; shift+=8)
            if (Math.Abs((int)((actual>>shift)&255) - (int)((expected>>shift)&255)) > 3) return false;
        return true;
    }

    public static int Decode(uint[] row, uint fill)
    {
        Require(row.Length == 160, "Incorrect pixel row length.");
        int length=0;
        bool background=false;
        foreach (uint p in row)
        {
            if (Near(p, fill))
            {
                Require(!background, "Noncontiguous colored pixel run.");
                ++length;
            }
            else if (Near(p, 0x202020)) background=true;
            else throw new InvalidOperationException("Unrecognized fixture pixel color.");
        }
        return length;
    }

    public static int DecodeCounter(int pixels)
    {
        Require(pixels >= 0 && pixels <= 160 && pixels % 16 == 0, "Counter marks do not decode to whole actions.");
        return pixels/16;
    }

    static void CheckRowOwner(IntPtr hwnd, int x, int y)
    {
        for (int i=0;i<160;++i)
            Require(WindowFromPoint(new Point(x+i,y)) == hwnd, "Fixture sample row is obstructed or not owned.");
    }

    static uint[] ReadRow(IntPtr hwnd, int x, int y)
    {
        CheckRowOwner(hwnd,x,y);
        IntPtr screen=GetDC(IntPtr.Zero);
        Require(screen != IntPtr.Zero, "Cannot read screen DC.");
        IntPtr mem=IntPtr.Zero, bitmap=IntPtr.Zero, old=IntPtr.Zero;
        try
        {
            mem=CreateCompatibleDC(screen);
            Require(mem != IntPtr.Zero, "Cannot create row DC.");
            bitmap=CreateCompatibleBitmap(screen,160,1);
            Require(bitmap != IntPtr.Zero, "Cannot allocate row bitmap.");
            old=SelectObject(mem,bitmap);
            Require(old != IntPtr.Zero && old != new IntPtr(-1), "Cannot select row bitmap.");
            // SRCCOPY | CAPTUREBLT includes composited layered windows.
            Require(BitBlt(mem,0,0,160,1,screen,x,y,0x40cc0020), "Screen row capture failed.");
            uint[] row=new uint[160];
            for (int i=0;i<row.Length;++i) row[i]=GetPixel(mem,i,0);
            CheckRowOwner(hwnd,x,y);
            return row;
        }
        finally
        {
            if (old != IntPtr.Zero && old != new IntPtr(-1)) SelectObject(mem,old);
            if (bitmap != IntPtr.Zero) DeleteObject(bitmap);
            if (mem != IntPtr.Zero) DeleteDC(mem);
            ReleaseDC(IntPtr.Zero,screen);
        }
    }

    public static Sample Capture(IntPtr hwnd)
    {
        IntPtr previous=SetThreadDpiAwarenessContext(new IntPtr(-4));
        Require(previous != IntPtr.Zero,"Cannot set observer DPI context.");
        try
        {
            Require(IsWindowVisible(hwnd),"Fixture window is not visible.");
            Rect r;
            Require(GetWindowRect(hwnd,out r),"Fixture bounds unavailable.");
            uint dpi=GetDpiForWindow(hwnd);
            int width=r.Right-r.Left, height=r.Bottom-r.Top;
            int sw=GetSystemMetrics(0), sh=GetSystemMetrics(1);
            Require(dpi==96 && width==224 && height==84,"Fixture DPI or geometry differs from the 96 DPI capture contract.");
            Require(r.Left>=0 && r.Top>=0 && r.Right<=sw && r.Bottom<=sh,"Fixture is not wholly on the primary display.");
            int bar=Decode(ReadRow(hwnd,r.Left+16,r.Top+25),0x00ff00);
            int counter=Decode(ReadRow(hwnd,r.Left+16,r.Top+57),0x00ffff);
            Rect after;
            Require(IsWindowVisible(hwnd) && GetWindowRect(hwnd,out after) && after.Left==r.Left && after.Top==r.Top && after.Right==r.Right && after.Bottom==r.Bottom,"Fixture bounds or visibility changed during capture.");
            return new Sample {X=r.Left,Y=r.Top,Width=width,Height=height,ScreenWidth=sw,ScreenHeight=sh,Dpi=dpi,BarPixels=bar,CounterPixels=counter,Counter=DecodeCounter(counter)};
        }
        finally { SetThreadDpiAwarenessContext(previous); }
    }
}
