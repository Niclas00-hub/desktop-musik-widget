# Fallback for the "Aura" style: measures how loud Spotify's output device is right now, in 14 frequency bands,
# and prints only those levels. No audio is stored or sent anywhere. Ends together with the widget.
$ErrorActionPreference = 'Stop'
$code = @'
using System;
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;
namespace AuraSound {
  [ComImport, Guid("BCDE0395-E52F-467C-8E3D-C4579291692E")] class MMDeviceEnumerator { }
  [ComImport, Guid("A95664D2-9614-4F35-A746-DE8DB63617E6"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceEnumerator { [PreserveSig] int EnumAudioEndpoints(int flow, int mask, out IMMDeviceCollection list); [PreserveSig] int GetDefaultAudioEndpoint(int flow, int role, out IMMDevice dev); }
  [ComImport, Guid("0BD7A1BE-7A1A-44DB-8397-CC5392387B5E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDeviceCollection { [PreserveSig] int GetCount(out uint n); [PreserveSig] int Item(uint i, out IMMDevice dev); }
  [ComImport, Guid("D666063F-1587-4E43-81F1-B948E807363F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IMMDevice { [PreserveSig] int Activate(ref Guid iid, int ctx, IntPtr p, [MarshalAs(UnmanagedType.IUnknown)] out object o); [PreserveSig] int OpenPropertyStore(int access, out IntPtr store); [PreserveSig] int GetId([MarshalAs(UnmanagedType.LPWStr)] out string id); }
  [ComImport, Guid("77AA99A0-1BD6-484F-8BC7-2C654C9A9B6F"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionManager2 { [PreserveSig] int GetAudioSessionControl(IntPtr g, int f, out IntPtr c); [PreserveSig] int GetSimpleAudioVolume(IntPtr g, int f, out IntPtr v); [PreserveSig] int GetSessionEnumerator(out IAudioSessionEnumerator e); }
  [ComImport, Guid("E2F5BB11-0570-40CA-ACDD-3AA01277DEE8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionEnumerator { [PreserveSig] int GetCount(out int n); [PreserveSig] int GetSession(int i, [MarshalAs(UnmanagedType.IUnknown)] out object s); }
  [ComImport, Guid("BFB7FF88-7239-4FC9-8FA2-07C950BE9C6D"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioSessionControl2 {
    [PreserveSig] int GetState(out int s); [PreserveSig] int GetDisplayName(out IntPtr p); [PreserveSig] int SetDisplayName(IntPtr p, IntPtr g); [PreserveSig] int GetIconPath(out IntPtr p); [PreserveSig] int SetIconPath(IntPtr p, IntPtr g);
    [PreserveSig] int GetGroupingParam(out Guid g); [PreserveSig] int SetGroupingParam(IntPtr a, IntPtr b); [PreserveSig] int Register(IntPtr p); [PreserveSig] int Unregister(IntPtr p);
    [PreserveSig] int GetSessionIdentifier(out IntPtr p); [PreserveSig] int GetSessionInstanceIdentifier(out IntPtr p); [PreserveSig] int GetProcessId(out uint pid);
  }
  [ComImport, Guid("1CB9AD4C-DBFA-4C32-B178-C2F568A703B2"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioClient {
    [PreserveSig] int Initialize(int share, int flags, long dur, long period, IntPtr fmt, IntPtr session); [PreserveSig] int GetBufferSize(out uint n); [PreserveSig] int GetStreamLatency(out long l); [PreserveSig] int GetCurrentPadding(out uint n);
    [PreserveSig] int IsFormatSupported(int share, IntPtr fmt, out IntPtr near); [PreserveSig] int GetMixFormat(out IntPtr fmt); [PreserveSig] int GetDevicePeriod(out long a, out long b);
    [PreserveSig] int Start(); [PreserveSig] int Stop(); [PreserveSig] int Reset(); [PreserveSig] int SetEventHandle(IntPtr h); [PreserveSig] int GetService(ref Guid iid, [MarshalAs(UnmanagedType.IUnknown)] out object o);
  }
  [ComImport, Guid("C8ADBD64-E71E-48A0-A4DE-185C395CD317"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IAudioCaptureClient { [PreserveSig] int GetBuffer(out IntPtr data, out uint frames, out uint flags, out ulong pos, out ulong qpc); [PreserveSig] int ReleaseBuffer(uint frames); [PreserveSig] int GetNextPacketSize(out uint n); }

  public static class Meter {
    const int N = 2048, B = 14; static float[] ring = new float[N]; static int at = 0;
    static void Ok(int hr, string what) { if (hr < 0) throw new Exception(what + " 0x" + hr.ToString("X8")); }
    static void Say(string s) { Console.Out.WriteLine(s); Console.Out.Flush(); }
    static void Free(object o) { if (o != null && Marshal.IsComObject(o)) Marshal.ReleaseComObject(o); }
    static bool Plays(IMMDevice d) {   // does Spotify play on this device right now?
      object o = null; IAudioSessionEnumerator e = null; Guid iid = typeof(IAudioSessionManager2).GUID;
      try {
        if (d.Activate(ref iid, 23, IntPtr.Zero, out o) < 0 || ((IAudioSessionManager2)o).GetSessionEnumerator(out e) < 0) return false;
        int n; e.GetCount(out n);
        for (int i = 0; i < n; i++) {
          object s = null;
          try { if (e.GetSession(i, out s) < 0) continue; IAudioSessionControl2 c = (IAudioSessionControl2)s; int st; uint pid; c.GetState(out st); if (st != 1 || c.GetProcessId(out pid) < 0 || pid == 0) continue; using (Process p = Process.GetProcessById((int)pid)) { if (p.ProcessName.Equals("Spotify", StringComparison.OrdinalIgnoreCase)) return true; } }
          catch { } finally { Free(s); }
        }
      } catch { } finally { Free(e); Free(o); }
      return false;
    }
    static IMMDevice Pick(IMMDeviceEnumerator en, out string id, out bool spotify) {
      IMMDeviceCollection list; IMMDevice d; id = ""; spotify = false;
      if (en.EnumAudioEndpoints(0, 1, out list) >= 0) { uint n; list.GetCount(out n); for (uint i = 0; i < n; i++) { if (list.Item(i, out d) < 0) continue; if (Plays(d)) { d.GetId(out id); spotify = true; Free(list); return d; } Free(d); } Free(list); }
      Ok(en.GetDefaultAudioEndpoint(0, 1, out d), "device"); d.GetId(out id); return d;
    }
    public static void Push(float v) { ring[at] = v; at = (at + 1) % N; }
    // Levels per band as two hex digits, 00 = -100 dB, ff = 0 dB
    public static string Bands(int rate) {
      double[] re = new double[N], im = new double[N];
      for (int i = 0; i < N; i++) re[i] = ring[(at + i) % N] * (.5 - .5 * Math.Cos(2 * Math.PI * i / N));
      for (int i = 1, j = 0; i < N; i++) { int bit = N >> 1; for (; (j & bit) != 0; bit >>= 1) j ^= bit; j ^= bit; if (i < j) { double t = re[i]; re[i] = re[j]; re[j] = t; } }
      for (int len = 2; len <= N; len <<= 1) {
        double a = -2 * Math.PI / len, wr = Math.Cos(a), wi = Math.Sin(a);
        for (int i = 0; i < N; i += len) { double cr = 1, ci = 0; for (int k = 0; k < len / 2; k++) { int p = i + k, q = p + len / 2; double xr = re[q] * cr - im[q] * ci, xi = re[q] * ci + im[q] * cr; re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi; double nr = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = nr; } }
      }
      StringBuilder sb = new StringBuilder("l"); double hz = (double)rate / N;
      for (int b = 0; b < B; b++) {
        int lo = Math.Max(1, (int)Math.Floor(45 * Math.Pow(180, (double)b / B) / hz)), hi = Math.Min(N / 2, Math.Max(lo + 1, (int)Math.Ceiling(45 * Math.Pow(180, (double)(b + 1) / B) / hz))); double e = 0;
        for (int k = lo; k < hi; k++) e += re[k] * re[k] + im[k] * im[k];
        double db = 20 * Math.Log10(Math.Sqrt(e) * 4 / N + 1e-9); sb.Append(((int)Math.Max(0, Math.Min(255, (db + 100) * 2.55))).ToString("x2"));
      }
      return sb.ToString();
    }
    static void Listen(IMMDeviceEnumerator en) {
      string id, now; bool sp; IMMDevice dev = Pick(en, out id, out sp); object o = null, co = null; IAudioClient ac = null; IntPtr fmt = IntPtr.Zero;
      try {
        Guid iid = typeof(IAudioClient).GUID; Ok(dev.Activate(ref iid, 23, IntPtr.Zero, out o), "activate"); ac = (IAudioClient)o; Ok(ac.GetMixFormat(out fmt), "format");
        int ch = Marshal.ReadInt16(fmt, 2), rate = Marshal.ReadInt32(fmt, 4), bits = Marshal.ReadInt16(fmt, 14);
        Ok(ac.Initialize(0, 0x20000, 2000000, 0, fmt, IntPtr.Zero), "loopback"); iid = typeof(IAudioCaptureClient).GUID; Ok(ac.GetService(ref iid, out co), "capture"); IAudioCaptureClient cc = (IAudioCaptureClient)co; Ok(ac.Start(), "start");
        Say("d" + (sp ? "spotify" : "default")); float[] f = new float[0]; short[] h = new short[0]; Stopwatch sw = Stopwatch.StartNew(); long check = 4000, got = 0;
        while (true) {
          Thread.Sleep(28); uint n; Ok(cc.GetNextPacketSize(out n), "packet");
          while (n > 0) {
            IntPtr data; uint frames, flags; ulong a, b; Ok(cc.GetBuffer(out data, out frames, out flags, out a, out b), "buffer"); int len = (int)frames * ch; bool quiet = (flags & 2) != 0;
            if (!quiet && bits == 32) { if (f.Length < len) f = new float[len]; Marshal.Copy(data, f, 0, len); } else if (!quiet && bits == 16) { if (h.Length < len) h = new short[len]; Marshal.Copy(data, h, 0, len); } else quiet = true;
            for (int i = 0; i < frames; i++) { float v = 0; if (!quiet) for (int c = 0; c < Math.Min(ch, 2); c++) v += bits == 32 ? f[i * ch + c] : h[i * ch + c] / 32768f; Push(v / Math.Min(ch, 2)); }
            cc.ReleaseBuffer(frames); got = sw.ElapsedMilliseconds; Ok(cc.GetNextPacketSize(out n), "packet");
          }
          if (sw.ElapsedMilliseconds - got > 90) for (int i = 0; i < 1400; i++) Push(0);   // nothing is playing on this device
          Say(Bands(rate));
          if (sw.ElapsedMilliseconds > check) { check = sw.ElapsedMilliseconds + 4000; bool s2; Free(Pick(en, out now, out s2)); if (now != id && (s2 || !sp)) return; }
        }
      } finally { if (ac != null) ac.Stop(); if (fmt != IntPtr.Zero) Marshal.FreeCoTaskMem(fmt); Free(co); Free(o); Free(dev); }
    }
    static void Loop() {
      int bad = 0;
      while (true) {
        try { Listen((IMMDeviceEnumerator)new MMDeviceEnumerator()); bad = 0; }
        catch (Exception e) { Say("e" + e.Message.Replace("\n", " ").Replace("\r", " ")); if (++bad > 5) Environment.Exit(1); Thread.Sleep(1500); }
      }
    }
    public static void Run() { Thread t = new Thread(Loop); t.IsBackground = true; t.SetApartmentState(ApartmentState.MTA); t.Start(); while (Console.In.ReadLine() != null) { } }
  }
}
'@
#INIT
try { Add-Type -TypeDefinition $code } catch { [Console]::Out.WriteLine('e' + ([string]$_).Split("`n")[0]); exit 1 }
#END
[AuraSound.Meter]::Run()
