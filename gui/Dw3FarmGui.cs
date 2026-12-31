// GUI for dw3-farm.ps1. Compiles to one portable exe with build-gui.cmd.
// Art direction: a Digivice field terminal for Digimon World 3 - navy holo
// panels, cyan circuitry, a gold action key, segmented HP/DS meters and a live
// activity console. Everything is drawn by hand so the window reads as one
// screen instead of a pile of stock Windows controls.
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Text;
using System.IO;
using System.Net;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Web.Script.Serialization;
using System.Windows.Forms;

namespace Dw3FarmGui
{
  static class Program
  {
    [DllImport("user32.dll")]
    private static extern bool SetProcessDPIAware();

    [STAThread]
    static void Main()
    {
      try { SetProcessDPIAware(); } catch { }
      Application.EnableVisualStyles();
      Application.SetCompatibleTextRenderingDefault(false);
      Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException);
      Application.ThreadException += delegate(object s, System.Threading.ThreadExceptionEventArgs ev) { MainForm.LogError(ev.Exception); };
      Application.Run(new MainForm());
    }
  }

  // Auto-update feed: only releases whose GitHub title contains "(stable)"
  // qualify, so a newer work-in-progress release never replaces a stable GUI.
  static class Updater
  {
    const string ApiUrl = "https://api.github.com/repos/VorElze/dw3-auto-farm/releases?per_page=30";
    const string AssetName = "dw3-farm-gui.exe";

    public sealed class ReleaseInfo
    {
      public Version Version;
      public string Tag = "";
      public string Url = "";
      public string Digest = "";
      public long Size;
    }

    static Updater()
    {
      try { ServicePointManager.SecurityProtocol = ServicePointManager.SecurityProtocol | (SecurityProtocolType)3072; }
      catch { }
    }

    static string Field(Dictionary<string, object> d, string key)
    {
      object v;
      if (d != null && d.TryGetValue(key, out v) && v != null) return v.ToString();
      return "";
    }

    static bool Flag(Dictionary<string, object> d, string key)
    {
      object v;
      if (d != null && d.TryGetValue(key, out v) && v is bool) return (bool)v;
      return false;
    }

    static HttpWebRequest Request(string url, int timeoutMs)
    {
      HttpWebRequest req = (HttpWebRequest)WebRequest.Create(url);
      req.UserAgent = "dw3-auto-farm-updater";
      req.Timeout = timeoutMs;
      req.ReadWriteTimeout = timeoutMs;
      req.AllowAutoRedirect = true;
      try { req.AutomaticDecompression = DecompressionMethods.GZip | DecompressionMethods.Deflate; }
      catch { }
      return req;
    }

    static string GetText(string url)
    {
      HttpWebRequest req = Request(url, 8000);
      req.Accept = "application/vnd.github+json";
      using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
      using (StreamReader sr = new StreamReader(resp.GetResponseStream(), Encoding.UTF8))
        return sr.ReadToEnd();
    }

    public static ReleaseInfo LatestStable(string current)
    {
      Version cur;
      if (!Version.TryParse(current, out cur)) cur = null;
      JavaScriptSerializer js = new JavaScriptSerializer();
      js.MaxJsonLength = 4 * 1024 * 1024;
      object[] list = js.DeserializeObject(GetText(ApiUrl)) as object[];
      if (list == null) return null;
      ReleaseInfo best = null;
      foreach (object o in list)
      {
        Dictionary<string, object> rel = o as Dictionary<string, object>;
        if (rel == null) continue;
        if (Flag(rel, "draft") || Flag(rel, "prerelease")) continue;
        string title = Field(rel, "name");
        if (title.IndexOf("(stable)", StringComparison.OrdinalIgnoreCase) < 0) continue;
        string tag = Field(rel, "tag_name");
        Version ver;
        if (!Version.TryParse(tag.TrimStart('v', 'V'), out ver)) continue;
        if (cur != null && ver.CompareTo(cur) <= 0) continue;
        object[] assets = rel.ContainsKey("assets") ? rel["assets"] as object[] : null;
        if (assets == null) continue;
        foreach (object ao in assets)
        {
          Dictionary<string, object> asset = ao as Dictionary<string, object>;
          if (asset == null) continue;
          if (!string.Equals(Field(asset, "name"), AssetName, StringComparison.OrdinalIgnoreCase)) continue;
          string url = Field(asset, "browser_download_url");
          if (url.Length == 0) continue;
          ReleaseInfo info = new ReleaseInfo();
          info.Version = ver;
          info.Tag = tag;
          info.Url = url;
          info.Digest = Field(asset, "digest");
          long size;
          if (long.TryParse(Field(asset, "size"), out size)) info.Size = size;
          if (best == null || ver.CompareTo(best.Version) > 0) best = info;
          break;
        }
      }
      return best;
    }

    static string Sha256(string path)
    {
      using (SHA256 sha = SHA256.Create())
      using (FileStream fs = File.OpenRead(path))
      {
        byte[] h = sha.ComputeHash(fs);
        StringBuilder sb = new StringBuilder(h.Length * 2);
        foreach (byte b in h) sb.Append(b.ToString("x2"));
        return sb.ToString();
      }
    }

    static string QuoteArg(string s)
    {
      return "\"" + (s ?? "").Replace("\"", "\\\"") + "\"";
    }

    // Windows 10/11 ships curl.exe. HttpWebRequest on .NET Framework 4 crawls
    // on GitHub's release CDN (measured 10-50 KB/s here, curl 0.6 s), so try
    // curl first and keep the managed request only as a fallback.
    static bool CurlDownload(string url, string path, out string error)
    {
      error = "";
      try
      {
        ProcessStartInfo psi = new ProcessStartInfo("curl.exe",
          "-fsSL --retry 2 --connect-timeout 10 --max-time 75 -o " + QuoteArg(path) + " " + QuoteArg(url));
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.RedirectStandardError = true;
        Process p = new Process();
        p.StartInfo = psi;
        try { p.Start(); }
        catch (Exception ex) { error = ex.Message; return false; }
        string err = p.StandardError.ReadToEnd();
        if (!p.WaitForExit(90000))
        {
          try { p.Kill(); } catch { }
          error = "curl timeout";
          return false;
        }
        if (p.ExitCode != 0)
        {
          error = err.Trim();
          if (error.Length == 0) error = "curl exit " + p.ExitCode;
          return false;
        }
        return File.Exists(path) && new FileInfo(path).Length > 0;
      }
      catch (Exception ex) { error = ex.Message; return false; }
    }

    static void NetDownload(string url, string path)
    {
      HttpWebRequest req = Request(url, 60000);
      req.ReadWriteTimeout = 60000;
      using (HttpWebResponse resp = (HttpWebResponse)req.GetResponse())
      using (Stream src = resp.GetResponseStream())
      using (FileStream dst = new FileStream(path, FileMode.Create, FileAccess.Write, FileShare.None))
      {
        byte[] buf = new byte[65536];
        int n;
        long total = 0;
        while ((n = src.Read(buf, 0, buf.Length)) > 0)
        {
          dst.Write(buf, 0, n);
          total += n;
          if (total > 32L * 1024 * 1024) throw new Exception("ukuran file update terlalu besar");
        }
      }
    }

    public static string DownloadVerified(ReleaseInfo rel, string dest)
    {
      string part = dest + ".part";
      try { if (File.Exists(part)) File.Delete(part); } catch { }
      string curlErr;
      if (!CurlDownload(rel.Url, part, out curlErr))
      {
        try { if (File.Exists(part)) File.Delete(part); } catch { }
        try { NetDownload(rel.Url, part); }
        catch (Exception ex)
        {
          try { if (File.Exists(part)) File.Delete(part); } catch { }
          string msg = ex.Message;
          if (curlErr.Length > 0) msg = curlErr + "; cadangan: " + msg;
          throw new Exception(msg);
        }
      }
      try
      {
        FileInfo fi = new FileInfo(part);
        if (fi.Length < 65536) throw new Exception("file update terlalu kecil");
        if (rel.Size > 0 && fi.Length != rel.Size) throw new Exception("ukuran file update tidak cocok");
        byte[] head = new byte[2];
        using (FileStream fs = File.OpenRead(part))
          if (fs.Read(head, 0, 2) != 2 || head[0] != (byte)'M' || head[1] != (byte)'Z')
            throw new Exception("file update bukan aplikasi Windows");
        string expected = (rel.Digest ?? "").Trim();
        if (expected.StartsWith("sha256:", StringComparison.OrdinalIgnoreCase)) expected = expected.Substring(7);
        if (expected.Length > 0 && !string.Equals(Sha256(part), expected, StringComparison.OrdinalIgnoreCase))
          throw new Exception("checksum file update tidak cocok");
        if (File.Exists(dest)) File.Delete(dest);
        File.Move(part, dest);
        return dest;
      }
      catch
      {
        try { if (File.Exists(part)) File.Delete(part); } catch { }
        throw;
      }
    }

    static bool CanWrite(string dir)
    {
      try
      {
        string probe = Path.Combine(dir, ".dw3-update-test-" + Process.GetCurrentProcess().Id);
        File.WriteAllText(probe, "ok");
        File.Delete(probe);
        return true;
      }
      catch { return false; }
    }

    static string Ps(string s) { return "'" + (s ?? "").Replace("'", "''") + "'"; }

    public static bool LaunchReplaceAndRestart(string downloaded, string target, out string error)
    {
      error = "";
      try
      {
        string dir = Path.GetDirectoryName(target);
        if (!CanWrite(dir)) { error = "folder aplikasi tidak bisa ditulis"; return false; }
        int pid = Process.GetCurrentProcess().Id;
        string script = Path.Combine(Path.GetTempPath(), "dw3-update-" + pid + ".ps1");
        string stage = target + ".new";
        string body =
          "$ErrorActionPreference = 'SilentlyContinue'\r\n" +
          "$oldPid = " + pid + "\r\n" +
          "for ($i = 0; $i -lt 150; $i++) {\r\n" +
          "  if (-not (Get-Process -Id $oldPid -ErrorAction SilentlyContinue)) { break }\r\n" +
          "  Start-Sleep -Milliseconds 200\r\n" +
          "}\r\n" +
          "Start-Sleep -Milliseconds 350\r\n" +
          "$tmp = " + Ps(downloaded) + "\r\n" +
          "$target = " + Ps(target) + "\r\n" +
          "$stage = " + Ps(stage) + "\r\n" +
          "$ok = $false\r\n" +
          "for ($i = 0; $i -lt 60; $i++) {\r\n" +
          "  try {\r\n" +
          "    Copy-Item -LiteralPath $tmp -Destination $stage -Force -ErrorAction Stop\r\n" +
          "    Move-Item -LiteralPath $stage -Destination $target -Force -ErrorAction Stop\r\n" +
          "    $ok = $true\r\n" +
          "    break\r\n" +
          "  } catch { Start-Sleep -Milliseconds 500 }\r\n" +
          "}\r\n" +
          "Remove-Item -LiteralPath $tmp -Force\r\n" +
          "Remove-Item -LiteralPath $stage -Force\r\n" +
          "try { Set-Location -LiteralPath " + Ps(dir) + " } catch { }\r\n" +
          "try { Start-Process -FilePath $target } catch { }\r\n" +
          "try { Remove-Item -LiteralPath $PSCommandPath -Force } catch { }\r\n";
        // BOM: Windows PowerShell 5.1 needs it to read non-ASCII paths.
        File.WriteAllText(script, body, new UTF8Encoding(true));
        ProcessStartInfo psi = new ProcessStartInfo("powershell.exe",
          "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + script + "\"");
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.WorkingDirectory = dir;
        Process.Start(psi);
        return true;
      }
      catch (Exception ex) { error = ex.Message; return false; }
    }
  }

  sealed class MainForm : Form
  {
    const string AppVersion = "2.47";

    // ------------------------------------------------------------------ palette
    static readonly Color Bg0 = Color.FromArgb(5, 9, 18);
    static readonly Color Bg1 = Color.FromArgb(10, 22, 38);
    static readonly Color Panel0 = Color.FromArgb(16, 32, 53);
    static readonly Color Panel1 = Color.FromArgb(9, 18, 31);
    static readonly Color Line = Color.FromArgb(66, 36, 78, 116);
    static readonly Color Cyan = Color.FromArgb(79, 214, 239);
    static readonly Color Gold = Color.FromArgb(242, 193, 78);
    static readonly Color GoldDeep = Color.FromArgb(190, 132, 26);
    static readonly Color Ink = Color.FromArgb(224, 239, 250);
    static readonly Color Muted = Color.FromArgb(114, 145, 173);
    static readonly Color MutedDim = Color.FromArgb(70, 94, 119);
    static readonly Color Green = Color.FromArgb(78, 226, 155);
    static readonly Color Blue = Color.FromArgb(84, 168, 255);
    static readonly Color Red = Color.FromArgb(255, 93, 108);
    static readonly Color Label = Color.FromArgb(92, 132, 166);

    // ----------------------------------------------------------------- geometry
    const float DW = 780f, DH = 512f;
    static readonly RectangleF RStatus = new RectangleF(22, 84, 392, 118);
    static readonly RectangleF RConfig = new RectangleF(22, 214, 392, 150);
    static readonly RectangleF RAction = new RectangleF(22, 378, 392, 56);
    static readonly RectangleF RConsole = new RectangleF(430, 84, 328, 350);
    static readonly RectangleF RConIn = new RectangleF(440, 118, 308, 272);
    static readonly RectangleF RSeg = new RectangleF(38, 246, 360, 30);
    static readonly int[] TradeCounts = { 1, 5, 10, 50, 100, 1000 };
    static readonly RectangleF RSlider = new RectangleF(134, 298, 202, 4);
    static readonly RectangleF RStepMinus = new RectangleF(134, 322, 28, 26);
    static readonly RectangleF RStepPlus = new RectangleF(218, 322, 28, 26);
    static readonly RectangleF RFolder = new RectangleF(440, 398, 104, 26);
    static readonly RectangleF RClose = new RectangleF(734, 20, 24, 24);
    static readonly RectangleF RMin = new RectangleF(704, 20, 24, 24);
    static readonly RectangleF RConfirm = new RectangleF(190, 148, 400, 196);
    static readonly RectangleF RConfirmYes = new RectangleF(206, 292, 176, 36);
    static readonly RectangleF RConfirmNo = new RectangleF(394, 292, 176, 36);

    // --------------------------------------------------------------------- state
    Process bot;
    bool starting;
    bool running;
    bool fish;
    bool lure;
    bool trade;
    bool oasis;
    int tradeCount = 1;
    DateTime startedAt;
    string logPath;
    string notice = "";
    DateTime noticeUntil = DateTime.MinValue;
    string lastEvent = "";
    int hp = -1, ds = -1;
    float shownHp = -1f, shownDs = -1f;
    int encounters, actions;
    bool gameUp;
    bool confirmClose, closeAllowed;
    bool updating;
    bool hotAction, pressAction;
    bool hotFolder, hotClose, hotMin, hotFarm, hotFish, hotLure, hotTrade, hotOasis;
    int hotChip = -1;
    int hotStep = -1;
    bool draggingStep, hotSlider;
    int stepMs = 150, minutes = 0;
    float pulse;
    DateTime t0 = DateTime.Now;
    float S = 1f;
    Bitmap bgCache;
    Timer tick, anim;
    int scrollBack;
    DateTime lastSay = DateTime.Now;
    const int LineH = 14;
    const int MaxLines = 600;

    readonly List<string> conText = new List<string>();
    readonly List<Color> conColor = new List<Color>();
    readonly List<float> conTime = new List<float>();

    Font fTitle, fSub, fBig, fLabel, fBody, fBodyB, fMono, fMonoB, fNum, fBtn, fTag;

    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern IntPtr FindWindow(string cls, string title);
    [DllImport("user32.dll")]
    static extern bool ReleaseCapture();
    [DllImport("user32.dll")]
    static extern IntPtr SendMessage(IntPtr h, int msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll")]
    static extern bool PostMessage(IntPtr h, uint msg, IntPtr w, IntPtr l);
    [DllImport("user32.dll")]
    static extern uint MapVirtualKey(uint code, uint mapType);
    delegate bool EnumWndProc(IntPtr h, IntPtr p);
    [DllImport("user32.dll")]
    static extern bool EnumWindows(EnumWndProc cb, IntPtr p);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int GetWindowText(IntPtr h, StringBuilder s, int n);
    [DllImport("user32.dll")]
    static extern bool RegisterHotKey(IntPtr hWnd, int id, uint fsModifiers, uint vk);
    [DllImport("user32.dll")]
    static extern bool UnregisterHotKey(IntPtr hWnd, int id);
    const int HotKeyId = 0x7A39;
    const int WM_HOTKEY = 0x0312;
    const uint VK_F9 = 0x78;

    protected override void OnHandleCreated(EventArgs e)
    {
      base.OnHandleCreated(e);
      try { RegisterHotKey(Handle, HotKeyId, 0, VK_F9); } catch { }
    }

    protected override void OnHandleDestroyed(EventArgs e)
    {
      try { UnregisterHotKey(Handle, HotKeyId); } catch { }
      base.OnHandleDestroyed(e);
    }

    protected override void WndProc(ref Message m)
    {
      if (m.Msg == WM_HOTKEY && m.WParam.ToInt32() == HotKeyId)
      {
        if (!confirmClose) Toggle();
        return;
      }
      base.WndProc(ref m);
    }

    [DllImport("user32.dll")]
    static extern bool IsWindowVisible(IntPtr h);
    [DllImport("dwmapi.dll")]
    static extern int DwmSetWindowAttribute(IntPtr h, int attr, ref int val, int size);

    public MainForm()
    {
      FormBorderStyle = FormBorderStyle.None;
      StartPosition = FormStartPosition.CenterScreen;
      Text = "DW3 Auto Farm";
      DoubleBuffered = true;
      KeyPreview = true;
      SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer |
               ControlStyles.UserPaint | ControlStyles.ResizeRedraw, true);
      BackColor = Bg0;

      // WinForms falls back to the generic exe icon for borderless forms; use the
      // embedded DW3 mark explicitly so the taskbar button matches the theme.
      try
      {
        using (Stream st = GetType().Assembly.GetManifestResourceStream("dw3-farm.ico"))
          if (st != null) Icon = new Icon(st);
      }
      catch { }

      using (Graphics g = CreateGraphics()) S = Math.Max(1f, g.DpiX / 96f);
      ClientSize = new Size((int)Math.Round(DW * S), (int)Math.Round(DH * S));

      fTitle = Pick(14f, FontStyle.Bold, "Bahnschrift SemiBold", "Segoe UI Semibold", "Segoe UI");
      fSub = Pick(7.4f, FontStyle.Regular, "Bahnschrift", "Segoe UI");
      fBig = Pick(17f, FontStyle.Bold, "Bahnschrift SemiBold", "Segoe UI Semibold", "Segoe UI");
      fLabel = Pick(7.4f, FontStyle.Bold, "Bahnschrift SemiBold", "Segoe UI Semibold", "Segoe UI");
      fBody = Pick(8.6f, FontStyle.Regular, "Segoe UI");
      fBodyB = Pick(8.6f, FontStyle.Bold, "Segoe UI Semibold", "Segoe UI");
      fMono = Pick(8.3f, FontStyle.Regular, "Cascadia Mono", "Consolas");
      fMonoB = Pick(8.3f, FontStyle.Bold, "Cascadia Mono", "Consolas");
      fNum = Pick(11f, FontStyle.Bold, "Cascadia Mono", "Consolas");
      fBtn = Pick(12f, FontStyle.Bold, "Bahnschrift SemiBold", "Segoe UI Semibold", "Segoe UI");
      fTag = Pick(6.6f, FontStyle.Bold, "Bahnschrift SemiBold", "Segoe UI");

      LoadSettings();

      tick = new Timer();
      tick.Interval = 1000;
      tick.Tick += delegate { OnTick(); };
      tick.Start();

      anim = new Timer();
      anim.Interval = 70;
      anim.Tick += delegate { OnAnim(); };
      anim.Start();

      Shown += delegate
      {
        int pref = 2; // DWMWCP_ROUND
        try { DwmSetWindowAttribute(Handle, 33, ref pref, 4); } catch { }
        gameUp = FindWindow(null, "DW3 Online") != IntPtr.Zero;
        StartUpdateCheck();
      };
    }

    // -------------------------------------------------------------------- fonts
    static Font Pick(float size, FontStyle style, params string[] names)
    {
      foreach (string n in names)
      {
        try
        {
          Font f = new Font(n, size, style, GraphicsUnit.Point);
          if (string.Equals(f.FontFamily.Name, n, StringComparison.OrdinalIgnoreCase)) return f;
          f.Dispose();
        }
        catch { }
      }
      return new Font("Segoe UI", size, style, GraphicsUnit.Point);
    }

    bool Busy { get { return bot != null && !bot.HasExited; } }

    // -------------------------------------------------------------------- state
    void OnTick()
    {
      bool was = running;
      running = Busy;
      if (was && !running) OnBotExit();
      gameUp = FindWindow(null, "DW3 Online") != IntPtr.Zero;
      if (running && (DateTime.Now - lastSay).TotalSeconds >= 15)
      {
        TimeSpan et = DateTime.Now - startedAt;
        lastSay = DateTime.Now;
        Say(".. masih berjalan " + et.ToString(@"hh\:mm\:ss") +
            (hp >= 0 ? "  hp=" + hp + "%" : ""), Color.FromArgb(130, MutedDim));
        Invalidate();
      }
      if (notice.Length > 0 && DateTime.Now > noticeUntil) notice = "";
      Invalidate();
    }

    void OnAnim()
    {
      pulse = (float)(((DateTime.Now - t0).TotalMilliseconds % 1500.0) / 1500.0);
      bool need = running || pressAction || draggingStep;
      if (shownHp >= 0 && hp >= 0 && Math.Abs(shownHp - hp) > 0.4f)
      { shownHp += (hp - shownHp) * 0.3f; need = true; }
      if (shownDs >= 0 && ds >= 0 && Math.Abs(shownDs - ds) > 0.4f)
      { shownDs += (ds - shownDs) * 0.3f; need = true; }
      if (need) Invalidate();
    }

    protected override void OnPaintBackground(PaintEventArgs e) { }

    protected override void OnPaint(PaintEventArgs e)
    {
      try { PaintAll(e.Graphics); }
      catch (Exception ex) { LogError(ex); }
    }

    void PaintAll(Graphics g)
    {
      if (bgCache == null || bgCache.Width != ClientSize.Width || bgCache.Height != ClientSize.Height)
        BuildBackground();
      g.DrawImageUnscaled(bgCache, 0, 0);

      g.SmoothingMode = SmoothingMode.AntiAlias;
      g.TextRenderingHint = TextRenderingHint.ClearTypeGridFit;
      g.ScaleTransform(S, S);

      DrawHeader(g);
      DrawStatus(g);
      DrawConfig(g);
      DrawAction(g);
      DrawConsole(g);
      DrawFooter(g);
      if (confirmClose) DrawConfirm(g);
    }

    // ------------------------------------------------------------------- closing
    void RequestClose()
    {
      if (Busy) { confirmClose = true; Invalidate(); return; }
      closeAllowed = true;
      Close();
    }

    protected override void OnFormClosing(FormClosingEventArgs e)
    {
      if (Busy && !closeAllowed) { e.Cancel = true; confirmClose = true; Invalidate(); return; }
      SaveSettings();
      tick.Stop(); anim.Stop();
      if (bgCache != null) bgCache.Dispose();
      base.OnFormClosing(e);
    }

    // ------------------------------------------------------------------ keyboard
    protected override bool ProcessCmdKey(ref Message msg, Keys keyData)
    {
      if (confirmClose)
      {
        if (keyData == Keys.Enter) { StopBot(); closeAllowed = true; Close(); return true; }
        if (keyData == Keys.Escape) { confirmClose = false; Invalidate(); return true; }
        return true;
      }
      if (keyData == Keys.F9) { if (!confirmClose) Toggle(); return true; }
      if (keyData == Keys.Enter) { Toggle(); return true; }
      if (keyData == Keys.Escape) { RequestClose(); return true; }
      if (keyData == Keys.D1 || keyData == Keys.NumPad1) { if (!running) SetMode(0); return true; }
      if (keyData == Keys.D2 || keyData == Keys.NumPad2) { if (!running) SetMode(1); return true; }
      if (keyData == Keys.D3 || keyData == Keys.NumPad3) { if (!running) SetMode(2); return true; }
      if (keyData == Keys.D4 || keyData == Keys.NumPad4) { if (!running) SetMode(3); return true; }
      if (keyData == Keys.D5 || keyData == Keys.NumPad5) { if (!running) SetMode(4); return true; }
      if (keyData == Keys.Left) { if (!running) { SetStep(stepMs - 10); return true; } }
      if (keyData == Keys.Right) { if (!running) { SetStep(stepMs + 10); return true; } }
      return base.ProcessCmdKey(ref msg, keyData);
    }

    // --------------------------------------------------------------------- mouse
    protected override void OnMouseDown(MouseEventArgs e)
    {
      PointF p = new PointF(e.X / S, e.Y / S);
      if (confirmClose)
      {
        if (RConfirmYes.Contains(p)) { StopBot(); closeAllowed = true; Close(); }
        else if (RConfirmNo.Contains(p)) { confirmClose = false; Invalidate(); }
        return;
      }
      if (RClose.Contains(p)) { RequestClose(); return; }
      if (RMin.Contains(p)) { WindowState = FormWindowState.Minimized; return; }
      if (RFolder.Contains(p)) { OpenFolder(); return; }

      if (!running)
      {
        if (trade)
        {
          int ci = ChipAt(p);
          if (ci >= 0) { SetTradeCount(TradeCounts[ci]); return; }
        }
        else
        {
          if (RStepMinus.Contains(p)) { SetStep(stepMs - 10); return; }
          if (RStepPlus.Contains(p)) { SetStep(stepMs + 10); return; }
          RectangleF hit = RSlider;
          hit.Y -= 9; hit.Height += 18;
          if (hit.Contains(p)) { draggingStep = true; SetStepFromX(p.X); return; }
        }
        float segW = RSeg.Width / 5f;
        for (int mode = 0; mode < 5; mode++)
        {
          RectangleF sf = new RectangleF(RSeg.X + mode * segW, RSeg.Y, segW, RSeg.Height);
          if (sf.Contains(p)) { SetMode(mode); return; }
        }
      }

      if (RAction.Contains(p)) { pressAction = true; Invalidate(); return; }
      if (p.Y < 72)
      {
        ReleaseCapture();
        SendMessage(Handle, 0xA1, (IntPtr)2, IntPtr.Zero);
      }
    }

    protected override void OnMouseUp(MouseEventArgs e)
    {
      PointF p = new PointF(e.X / S, e.Y / S);
      if (draggingStep) { draggingStep = false; SaveSettings(); Invalidate(); }
      if (pressAction)
      {
        pressAction = false;
        if (RAction.Contains(p)) Toggle();
        Invalidate();
      }
    }

    protected override void OnMouseMove(MouseEventArgs e)
    {
      PointF p = new PointF(e.X / S, e.Y / S);
      if (draggingStep) { SetStepFromX(p.X); return; }

      bool a = RAction.Contains(p);
      bool f = RFolder.Contains(p);
      bool c = RClose.Contains(p);
      bool m = RMin.Contains(p);
      float segW = RSeg.Width / 5f;
      bool sf = false, sfi = false, sfl = false, sft = false, sfo = false;
      if (!running)
      {
        for (int mode = 0; mode < 5; mode++)
        {
          if (new RectangleF(RSeg.X + mode * segW, RSeg.Y, segW, RSeg.Height).Contains(p))
          {
            if (mode == 0) sf = true;
            else if (mode == 1) sfi = true;
            else if (mode == 2) sfl = true;
            else if (mode == 3) sft = true;
            else sfo = true;
          }
        }
      }
      bool sl = !running && !trade && new RectangleF(RSlider.X - 4, RSlider.Y - 9, RSlider.Width + 8, 18).Contains(p);
      int st = !running && !trade ? (RStepMinus.Contains(p) ? 0 : (RStepPlus.Contains(p) ? 1 : -1)) : -1;
      int chip = !running && trade ? ChipAt(p) : -1;

      if (a != hotAction || f != hotFolder || c != hotClose || m != hotMin || sf != hotFarm ||
          sfi != hotFish || sfl != hotLure || sft != hotTrade || sfo != hotOasis || sl != hotSlider || st != hotStep || chip != hotChip)
      {
        hotAction = a; hotFolder = f; hotClose = c; hotMin = m;
        hotFarm = sf; hotFish = sfi; hotLure = sfl; hotTrade = sft; hotOasis = sfo; hotSlider = sl; hotStep = st; hotChip = chip;
        Cursor = (a || f || c || m || sf || sfi || sfl || sft || sfo || sl || st >= 0 || chip >= 0) ? Cursors.Hand : Cursors.Default;
        Invalidate();
      }
    }

    protected override void OnMouseLeave(EventArgs e)
    {
      if (hotAction || hotFolder || hotClose || hotMin || hotFarm || hotFish || hotLure || hotTrade || hotSlider || hotStep >= 0 || hotChip >= 0)
      {
        hotAction = hotFolder = hotClose = hotMin = hotFarm = hotFish = hotLure = hotTrade = hotSlider = false;
        hotStep = -1; hotChip = -1;
        Cursor = Cursors.Default;
        Invalidate();
      }
      base.OnMouseLeave(e);
    }

    protected override void OnMouseWheel(MouseEventArgs e)
    {
      PointF p = new PointF(e.X / S, e.Y / S);
      if (RConIn.Contains(p))
      {
        int max = Math.Max(0, conText.Count - 4);
        scrollBack += e.Delta > 0 ? 3 : -3;
        if (scrollBack < 0) scrollBack = 0;
        if (scrollBack > max) scrollBack = max;
        Invalidate();
      }
    }

    void SetStepFromX(float x)
    {
      float t = (x - RSlider.X) / RSlider.Width;
      if (t < 0) t = 0; if (t > 1) t = 1;
      SetStep(40 + (int)Math.Round(t * 36) * 10);
    }

    void SetStep(int v)
    {
      if (v < 40) v = 40;
      if (v > 400) v = 400;
      v = (v / 10) * 10;
      if (v == stepMs) return;
      stepMs = v;
      SaveSettings();
      Invalidate();
    }

    // ------------------------------------------------------------------- update
    void SafeUi(Action a)
    {
      try
      {
        if (IsHandleCreated && !IsDisposed) BeginInvoke(a);
      }
      catch { }
    }

    void StartUpdateCheck()
    {
      System.Threading.Thread t = new System.Threading.Thread(delegate()
      {
        Updater.ReleaseInfo rel;
        try { rel = Updater.LatestStable(AppVersion); }
        catch { return; } // offline / rate limit: start normally, silent
        if (rel == null) return;
        SafeUi(delegate
        {
          Say("UPDATE v" + rel.Version + " tersedia, mengunduh...", Cyan);
          Invalidate();
        });
        string tmp = Path.Combine(Path.GetTempPath(), "dw3-auto-farm-update-" + rel.Version + ".exe");
        try { Updater.DownloadVerified(rel, tmp); }
        catch (Exception ex)
        {
          SafeUi(delegate
          {
            Say("UPDATE gagal: " + ex.Message, Red);
            Invalidate();
          });
          return;
        }
        SafeUi(delegate { ApplyUpdate(rel, tmp); });
      });
      t.IsBackground = true;
      t.Start();
    }

    void ApplyUpdate(Updater.ReleaseInfo rel, string tmp)
    {
      if (updating) return;
      if (Busy || starting)
      {
        try { File.Delete(tmp); } catch { }
        Notify("Update v" + rel.Version + " siap - tutup lalu buka GUI lagi");
        return;
      }
      string err;
      if (!Updater.LaunchReplaceAndRestart(tmp, Application.ExecutablePath, out err))
      {
        try { File.Delete(tmp); } catch { }
        Notify("Update v" + rel.Version + " gagal: " + err);
        Say("UPDATE gagal: " + err, Red);
        Invalidate();
        return;
      }
      updating = true;
      Say("UPDATE v" + rel.Version + " siap, restart GUI...", Green);
      Invalidate();
      Refresh();
      System.Threading.Thread.Sleep(300);
      closeAllowed = true;
      Close();
    }

    // ----------------------------------------------------------------------- bot
    static bool ScriptCurrent(string path)
    {
      try
      {
        string ver = null;
        using (StreamReader sr = new StreamReader(path, Encoding.UTF8, true))
        {
          for (int i = 0; i < 600; i++)
          {
            string line = sr.ReadLine();
            if (line == null) break;
            int m = line.IndexOf("$BotVersion", StringComparison.Ordinal);
            if (m < 0) continue;
            int q1 = line.IndexOf('"', m);
            if (q1 >= 0)
            {
              int q2 = line.IndexOf('"', q1 + 1);
              if (q2 > q1) ver = line.Substring(q1 + 1, q2 - q1 - 1).Trim();
            }
            break;
          }
        }
        Version ext, gui;
        if (!Version.TryParse((ver ?? "").TrimStart('v', 'V'), out ext)) return false;
        if (!Version.TryParse(AppVersion, out gui)) return true;
        return ext.CompareTo(gui) >= 0;
      }
      catch { return false; }
    }

    string ScriptPath()
    {
      string dir = Path.GetDirectoryName(Application.ExecutablePath);
      string[] candidates = new string[]
      {
        Path.Combine(dir, "dw3-farm.ps1"),
        Path.Combine(Path.Combine(dir, ".."), "dw3-farm.ps1")
      };
      // An external script is used only when it is at least as new as this GUI.
      // An old ps1 left from an unpacked zip must not shadow the script embedded
      // in an auto-updated exe.
      foreach (string c in candidates) if (File.Exists(c) && ScriptCurrent(c)) return Path.GetFullPath(c);

      Assembly asm = Assembly.GetExecutingAssembly();
      using (Stream s = asm.GetManifestResourceStream("dw3-farm.ps1"))
      {
        if (s == null) return null;
        string tmp = Path.Combine(Path.GetTempPath(), "dw3-auto-farm");
        Directory.CreateDirectory(tmp);
        string p = Path.Combine(tmp, "dw3-farm.ps1");
        using (FileStream f = File.Create(p)) s.CopyTo(f);
        return p;
      }
    }

    void Toggle() { if (updating) return; if (Busy) StopBot(); else StartBot(); }

    void StartBot()
    {
      if (Busy || starting) return;
      if (OtherBotRunning())
      {
        Notify("Bot lain masih jalan. Tutup dulu jendelanya.");
        Say("BATAL: bot lain masih jalan", Red);
        return;
      }
      string script = ScriptPath();
      if (script == null)
      {
        Notify("dw3-farm.ps1 tidak ditemukan di folder exe.");
        return;
      }

      starting = true;
      string dir = Path.GetDirectoryName(script);
      int secs = trade ? 0 : (minutes <= 0 ? 0 : minutes * 60);
      // Logs live in their own folder so the bot folder stays readable.
      string logDir = Path.Combine(dir, "logs");
      try { Directory.CreateDirectory(logDir); } catch { logDir = dir; }
      logPath = Path.Combine(logDir, (trade ? "trade-" : (oasis ? "oasis-" : (fish ? "fish-" : (lure ? "lure-" : "farm-")))) + DateTime.Now.ToString("HHmmss") + ".log");

      StringBuilder a = new StringBuilder();
      a.Append("-NoProfile -ExecutionPolicy Bypass -File \"").Append(script).Append("\"");
      a.Append(" -Seconds ").Append(secs);
      if (trade) a.Append(" -Trade ").Append(tradeCount);
      else a.Append(" -StepMs ").Append(stepMs);
      a.Append(" -LogPath \"").Append(logPath).Append("\"");
      if (!trade)
      {
        if (oasis) a.Append(" -Oasis");
        else if (fish) a.Append(" -Fish");
        else if (lure) a.Append(" -Lure");
      }

      ProcessStartInfo psi = new ProcessStartInfo("powershell.exe", a.ToString());
      psi.UseShellExecute = false;
      psi.CreateNoWindow = true;
      psi.RedirectStandardOutput = true;
      psi.RedirectStandardError = true;
      psi.WorkingDirectory = dir;
      psi.StandardOutputEncoding = Encoding.UTF8;
      psi.StandardErrorEncoding = Encoding.UTF8;

      bot = new Process();
      bot.StartInfo = psi;
      bot.EnableRaisingEvents = true;
      bot.OutputDataReceived += delegate(object s, DataReceivedEventArgs ev) { if (ev.Data != null) BeginInvoke((Action<string>)Feed, ev.Data); };
      bot.ErrorDataReceived += delegate(object s, DataReceivedEventArgs ev) { if (ev.Data != null) BeginInvoke((Action<string>)(x => Feed("ERR " + x)), ev.Data); };

      try
      {
        bot.Start();
        bot.BeginOutputReadLine();
        bot.BeginErrorReadLine();
      }
      catch (Exception ex)
      {
        bot = null; starting = false;
        Notify("Gagal menjalankan PowerShell: " + ex.Message);
        return;
      }

      starting = false;
      startedAt = DateTime.Now;
      running = true;
      hp = ds = -1; shownHp = shownDs = -1;
      encounters = 0; actions = 0;
      lastEvent = "";
      scrollBack = 0;
      lastSay = DateTime.Now;
      conText.Clear(); conColor.Clear(); conTime.Clear();
      Say("menghubungkan ke " + Path.GetFileName(script) + " ...", Cyan);
      if (trade) Say("MODE TRADE  arah kanan x" + tradeCount + "  - buka pasar tab Jual dulu", Gold);
      else Say((oasis ? "MODE OASIS  Mobius Desert" : (fish ? "MODE MANCING" : (lure ? "MODE FARMING 3LURE" : "MODE FARM"))) + "  tap=" + stepMs + "ms  durasi=" +
          (secs == 0 ? "TANPA BATAS" : minutes + " menit"), Gold);
      if (!gameUp) Say("jendela DW3 Online belum terlihat, bot akan menunggu", Red);
      Invalidate();
    }

    // Every virtual key the bot can press. When the process is killed in the
    // middle of a 150 ms field tap the game is left with that direction held
    // down and the character runs off on its own (only minimising the game
    // clears it). A burst of key-ups for the whole set releases that state.
    static readonly int[] BotKeys = {
      0x57, 0x41, 0x53, 0x44,        // W A S D
      0x58, 0x5A, 0x49, 0x20,        // X Z I Space
      0x25, 0x26, 0x27, 0x28,        // Left Up Right Down
      0x1B };                        // Esc (Enter is never posted - v2.26)

    void ReleaseKeys()
    {
      // FindWindow() matches the first window in Z-order, which can be a hidden
      // or stale handle. Posting to every visible window with the game title is
      // safe (anything else ignores the keys) and cannot miss the real one.
      List<IntPtr> targets = new List<IntPtr>();
      EnumWindows(delegate(IntPtr h, IntPtr p)
      {
        if (!IsWindowVisible(h)) return true;
        StringBuilder sb = new StringBuilder(300);
        if (GetWindowText(h, sb, 300) <= 0) return true;
        string t = sb.ToString();
        if (t == "DW3 Online" || t.StartsWith("DW3 Online -") || t.StartsWith("DW3 Online \u2013"))
          if (!targets.Contains(h)) targets.Add(h);
        return true;
      }, IntPtr.Zero);
      if (targets.Count == 0)
      {
        IntPtr g = FindWindow(null, "DW3 Online");
        if (g != IntPtr.Zero) targets.Add(g);
      }

      for (int round = 0; round < 2; round++)
      {
        foreach (IntPtr h in targets)
          foreach (int vk in BotKeys)
          {
            uint sc = MapVirtualKey((uint)vk, 0);
            long lp = 1L | ((long)sc << 16) | (1L << 30) | (1L << 31);
            if (vk >= 0x21 && vk <= 0x28) lp |= (1L << 24); // arrows are extended
            // twice: games that dedupe a repeated key-up still take the last one
            PostMessage(h, 0x0101, (IntPtr)vk, (IntPtr)lp);
            PostMessage(h, 0x0101, (IntPtr)vk, (IntPtr)lp);
          }
        if (round == 0) System.Threading.Thread.Sleep(80);
      }
    }

    void StopBot()
    {
      if (bot == null) return;
      try
      {
        if (!bot.HasExited) { bot.Kill(); bot.WaitForExit(4000); }
      }
      catch { }
      ReleaseKeys();
      Say("bot dihentikan dari terminal", Red);
      running = false;
      shownHp = shownDs = -1;
      bot = null;
      Invalidate();
    }

    void OnBotExit()
    {
      int code = 0;
      try { if (bot != null) code = bot.ExitCode; } catch { }
      if (code == 0) Say("sesi selesai (exit 0)", Green);
      else { Say("bot berhenti tak terduga (exit " + code + ")", Red); Notify("Bot berhenti (exit " + code + "). Lihat log."); }
      ReleaseKeys();
      shownHp = shownDs = -1;
      hp = ds = -1;
      bot = null;
    }

    static bool OtherBotRunning()
    {
      try
      {
        foreach (Process p in Process.GetProcessesByName("powershell"))
        {
          try
          {
            using (System.Management.ManagementObject mo = new System.Management.ManagementObject("Win32_Process.Handle='" + p.Id + "'"))
            {
              object cmd = mo["CommandLine"];
              if (cmd != null && cmd.ToString().IndexOf("dw3-farm.ps1", StringComparison.OrdinalIgnoreCase) >= 0)
                return true;
            }
          }
          catch { }
        }
      }
      catch { }
      return false;
    }

    void OpenFolder()
    {
      try
      {
        string script = ScriptPath();
        string dir = script != null ? Path.GetDirectoryName(script) : Path.GetDirectoryName(Application.ExecutablePath);
        string logDir = Path.Combine(dir, "logs");
        if (logPath != null && File.Exists(logPath))
          Process.Start("explorer.exe", "/select,\"" + logPath + "\"");
        else if (Directory.Exists(logDir))
          Process.Start("explorer.exe", "\"" + logDir + "\"");
        else
          Process.Start("explorer.exe", "\"" + dir + "\"");
      }
      catch { }
    }

    // -------------------------------------------------------------------- console
    void Say(string line, Color c)
    {
      lastSay = DateTime.Now;
      conText.Add(line);
      conColor.Add(c);
      conTime.Add((float)(DateTime.Now - t0).TotalSeconds);
      while (conText.Count > MaxLines)
      {
        conText.RemoveAt(0); conColor.RemoveAt(0); conTime.RemoveAt(0);
        if (scrollBack > 0) scrollBack--;
      }
      if (scrollBack < 3) scrollBack = 0;
    }

    void Feed(string line)
    {
      Color c = Ink;
      if (line.IndexOf("ERR", StringComparison.OrdinalIgnoreCase) >= 0 ||
          line.IndexOf("error", StringComparison.OrdinalIgnoreCase) >= 0) c = Red;
      else if (line.IndexOf("BATTLE", StringComparison.OrdinalIgnoreCase) >= 0) c = Gold;
      else if (line.IndexOf("TRADE", StringComparison.OrdinalIgnoreCase) >= 0) c = Gold;
      else if (line.IndexOf("FISH", StringComparison.OrdinalIgnoreCase) >= 0 ||
               line.IndexOf("LURE", StringComparison.OrdinalIgnoreCase) >= 0) c = Cyan;
      else if (line.IndexOf("heal", StringComparison.OrdinalIgnoreCase) >= 0) c = Green;

      if (line.IndexOf("BATTLE", StringComparison.OrdinalIgnoreCase) >= 0) encounters++;
      if (line.Length > 8 && line[2] == ':' && line[5] == ':' && char.IsDigit(line[0])) { actions++; lastEvent = line; }

      int v;
      if (TryInt(line, "hp2=", out v) && v >= 0) { hp = v; shownHp = shownHp < 0 ? v : shownHp; }
      else if (TryInt(line, "hp=", out v) && v >= 0) { hp = v; shownHp = shownHp < 0 ? v : shownHp; }
      if (TryInt(line, "ds2=", out v) && v >= 0) { ds = v; shownDs = shownDs < 0 ? v : shownDs; }
      else if (TryInt(line, "ds=", out v) && v >= 0) { ds = v; shownDs = shownDs < 0 ? v : shownDs; }

      if (line.IndexOf("hp=-1", StringComparison.OrdinalIgnoreCase) >= 0) hp = -1;
      if (line.IndexOf("ds=-1", StringComparison.OrdinalIgnoreCase) >= 0) ds = -1;

      if (line.Length > 40) line = line.Substring(0, 39) + "\u2026";
      if (line.StartsWith("hwnd=") || line.StartsWith("window=") || line.StartsWith("dw3-auto-farm v")) return;
      Say(line, c);
      Invalidate();
    }

    // The console is fed by stdout; when the bot has nothing to say for a while
    // OnTick drops a quiet heartbeat so the panel never looks frozen.
    static bool TryInt(string s, string key, out int value)
    {
      value = -1;
      int i = s.IndexOf(key, StringComparison.OrdinalIgnoreCase);
      if (i < 0) return false;
      i += key.Length;
      int j = i;
      while (j < s.Length && s[j] >= '0' && s[j] <= '9') j++;
      if (j == i) return false;
      int.TryParse(s.Substring(i, j - i), out value);
      return true;
    }

    void Notify(string text)
    {
      notice = text;
      noticeUntil = DateTime.Now.AddSeconds(8);
      Invalidate();
    }

    // ------------------------------------------------------------------- settings
    void LoadSettings()
    {
      try
      {
        string ini = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "dw3-gui.ini");
        if (!File.Exists(ini)) return;
        foreach (string raw in File.ReadAllLines(ini))
        {
          string[] kv = raw.Split('=');
          if (kv.Length != 2) continue;
          int v;
          if (!int.TryParse(kv[1].Trim(), out v)) continue;
          string k = kv[0].Trim();
          if (k == "StepMs" && v >= 40 && v <= 400) stepMs = v;
          if (k == "Minutes" && v >= 0 && v <= 1440) minutes = v;
          if (k == "Fish") fish = v != 0;
          if (k == "Lure") lure = v != 0;
          if (k == "Trade") trade = v != 0;
          if (k == "Oasis") oasis = v != 0;
          if (k == "TradeCount")
          {
            foreach (int tc in TradeCounts) if (v == tc) tradeCount = v;
          }
        }
        if (oasis) { fish = false; lure = false; trade = false; }
        else if (fish) { lure = false; trade = false; }
        else if (lure) { fish = false; trade = false; }
        else if (trade) { fish = false; lure = false; }
      }
      catch { }
    }

    void SaveSettings()
    {
      try
      {
        string ini = Path.Combine(Path.GetDirectoryName(Application.ExecutablePath), "dw3-gui.ini");
        File.WriteAllText(ini, "StepMs=" + stepMs + "\r\nMinutes=" + minutes + "\r\nFish=" + (fish ? 1 : 0) + "\r\nLure=" + (lure ? 1 : 0) + "\r\nTrade=" + (trade ? 1 : 0) + "\r\nOasis=" + (oasis ? 1 : 0) + "\r\nTradeCount=" + tradeCount + "\r\n");
      }
      catch { }
    }

    // mode: 0 = FARM, 1 = MANCING, 2 = FARMING 3LURE, 3 = TRADE, 4 = OASIS
    void SetMode(int mode)
    {
      fish = mode == 1;
      lure = mode == 2;
      trade = mode == 3;
      oasis = mode == 4;
      SaveSettings();
      Invalidate();
    }

    void SetTradeCount(int v)
    {
      bool ok = false;
      foreach (int tc in TradeCounts) if (tc == v) ok = true;
      if (!ok || v == tradeCount) return;
      tradeCount = v;
      SaveSettings();
      Invalidate();
    }

    // Six quick chips in the KONFIGURASI card: +1, +5, +10 on row 1 and
    // +50, +100, +1000 on row 2.
    static RectangleF TradeChip(int i)
    {
      int col = i % 3, row = i / 3;
      return new RectangleF(38 + col * 118, 300 + row * 28, 112, 24);
    }

    int ChipAt(PointF p)
    {
      for (int i = 0; i < TradeCounts.Length; i++)
        if (TradeChip(i).Contains(p)) return i;
      return -1;
    }

    // ----------------------------------------------------------------- background
    void BuildBackground()
    {
      int w = Math.Max(1, ClientSize.Width), h = Math.Max(1, ClientSize.Height);
      if (bgCache != null) bgCache.Dispose();
      bgCache = new Bitmap(w, h);
      using (Graphics g = Graphics.FromImage(bgCache))
      using (Graphics gg = Graphics.FromImage(bgCache))
      {
        g.SmoothingMode = SmoothingMode.AntiAlias;
        g.ScaleTransform(S, S);

        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(0, 0, DW, DH), Bg1, Bg0, 90f))
          g.FillRectangle(b, 0, 0, DW, DH);

        // cyan bloom behind the emblem, warm bloom behind the action key
        Bloom(g, new PointF(78, 26), 230, Cyan, 26);
        Bloom(g, new PointF(210, 420), 300, Gold, 14);
        Bloom(g, new PointF(560, 210), 330, Cyan, 10);

        // engineering grid
        using (Pen p = new Pen(Color.FromArgb(7, 120, 190, 230), 1f))
        {
          for (float x = 0; x < DW; x += 40) g.DrawLine(p, x, 0, x, DH);
          for (float y = 0; y < DH; y += 40) g.DrawLine(p, 0, y, DW, y);
        }
        // crt scanlines
        using (Pen p = new Pen(Color.FromArgb(10, 0, 0, 0), 1f))
          for (float y = 0; y < DH; y += 3) g.DrawLine(p, 0, y, DW, y);

        // darkened edges
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(0, 0, DW, DH), Color.FromArgb(120, 0, 0, 0), Color.Transparent, 45f))
          g.FillRectangle(b, 0, 0, DW, DH);
      }
    }

    static void Bloom(Graphics g, PointF c, float r, Color col, int alpha)
    {
      using (GraphicsPath p = new GraphicsPath())
      {
        p.AddEllipse(c.X - r, c.Y - r, r * 2, r * 2);
        using (PathGradientBrush b = new PathGradientBrush(p))
        {
          b.CenterColor = Color.FromArgb(alpha, col);
          b.SurroundColors = new Color[] { Color.FromArgb(0, col) };
          g.FillPath(b, p);
        }
      }
    }

    static string lastErr = "";
    internal static void LogError(Exception ex)
    {
      try
      {
        string s = DateTime.Now.ToString("s") + "  " + ex.GetType().Name + ": " + ex.Message +
                   "\r\n" + ex.StackTrace;
        if (s == lastErr) return;
        lastErr = s;
        File.AppendAllText(Path.Combine(Path.GetTempPath(), "dw3-gui-error.log"), s + "\r\n\r\n");
      }
      catch { }
    }

    // ------------------------------------------------------------------- helpers
    static GraphicsPath Round(RectangleF r, float rad)
    {
      float d = Math.Min(rad * 2f, Math.Min(r.Width, r.Height));
      GraphicsPath p = new GraphicsPath();
      p.AddArc(r.X, r.Y, d, d, 180, 90);
      p.AddArc(r.Right - d, r.Y, d, d, 270, 90);
      p.AddArc(r.Right - d, r.Bottom - d, d, d, 0, 90);
      p.AddArc(r.X, r.Bottom - d, d, d, 90, 90);
      p.CloseFigure();
      return p;
    }

    static void FillRound(Graphics g, RectangleF r, float rad, Color c)
    {
      using (GraphicsPath p = Round(r, rad))
      using (SolidBrush b = new SolidBrush(c)) g.FillPath(b, p);
    }

    static void StrokeRound(Graphics g, RectangleF r, float rad, Color c, float w)
    {
      using (GraphicsPath p = Round(r, rad))
      using (Pen pen = new Pen(c, w)) g.DrawPath(pen, p);
    }

    static void Diamond(Graphics g, float cx, float cy, float r, Color c)
    {
      using (SolidBrush b = new SolidBrush(c))
        g.FillPolygon(b, new PointF[] {
          new PointF(cx, cy - r), new PointF(cx + r, cy),
          new PointF(cx, cy + r), new PointF(cx - r, cy) });
    }

    // Infinity is drawn as two rings: the mono face has no U+221E glyph.
    static void InfinityMark(Graphics g, float cx, float cy, float r, Color c)
    {
      using (Pen p = new Pen(c, 1.3f))
      {
        g.DrawEllipse(p, cx - r, cy - r * 0.62f, r * 0.98f, r * 1.24f);
        g.DrawEllipse(p, cx, cy - r * 0.62f, r * 0.98f, r * 1.24f);
      }
    }

    // Alpha from a computed value; nylon-pulse maths can dip under zero and
    // Color.FromArgb throws on that.
    static int Al(float f)
    {
      int v = (int)f;
      return v < 0 ? 0 : (v > 255 ? 255 : v);
    }

    static float Advance(Graphics g, char ch, Font f, float track)
    {
      if (ch == ' ')
      {
        float a = g.MeasureString("A A", f, PointF.Empty, StringFormat.GenericTypographic).Width;
        float b = g.MeasureString("AA", f, PointF.Empty, StringFormat.GenericTypographic).Width;
        return (a - b) + track;
      }
      return g.MeasureString(ch.ToString(), f, PointF.Empty, StringFormat.GenericTypographic).Width + track;
    }

    static float TrackWidth(Graphics g, string s, Font f, float track)
    {
      if (s.Length == 0) return 0;
      float w = 0;
      foreach (char ch in s) w += Advance(g, ch, f, track);
      return w - track;
    }

    static void Txt(Graphics g, string s, Font f, Color c, float x, float y)
    {
      using (SolidBrush b = new SolidBrush(c)) g.DrawString(s, f, b, x, y, StringFormat.GenericTypographic);
    }

    static void TxtR(Graphics g, string s, Font f, Color c, float right, float y)
    {
      float w = g.MeasureString(s, f, PointF.Empty, StringFormat.GenericTypographic).Width;
      Txt(g, s, f, c, right - w, y);
    }

    static void TxtC(Graphics g, string s, Font f, Color c, RectangleF box, float dy)
    {
      float w = g.MeasureString(s, f, PointF.Empty, StringFormat.GenericTypographic).Width;
      float h = f.GetHeight(g);
      Txt(g, s, f, c, box.X + (box.Width - w) / 2f, box.Y + (box.Height - h) / 2f + dy);
    }

    static void TxtT(Graphics g, string s, Font f, Color c, float x, float y, float track)
    {
      using (SolidBrush b = new SolidBrush(c))
      {
        float cx = x;
        foreach (char ch in s)
        {
          string t = ch.ToString();
          g.DrawString(t, f, b, cx, y, StringFormat.GenericTypographic);
          cx += Advance(g, ch, f, track);
        }
      }
    }

    void TxtTR(Graphics g, string s, Font f, Color c, float right, float y, float track)
    {
      TxtT(g, s, f, c, right - TrackWidth(g, s, f, track), y, track);
    }

    void Card(Graphics g, RectangleF r, string label)
    {
      using (GraphicsPath p = Round(r, 12))
      {
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(r.X, r.Y - 3, r.Width, r.Height + 6), Panel0, Panel1, 90f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(Line, 1f)) g.DrawPath(pen, p);
      }
      using (Pen pen = new Pen(Color.FromArgb(24, 150, 215, 255), 1f))
        g.DrawLine(pen, r.X + 16, r.Y + 1.4f, r.Right - 16, r.Y + 1.4f);
      StrokeRound(g, RectangleF.Inflate(r, -5, -5), 9, Color.FromArgb(16, 140, 205, 255), 1f);

      Diamond(g, r.X + 19, r.Y + 17.5f, 3.2f, Gold);
      TxtT(g, label, fLabel, Label, r.X + 28, r.Y + 12, 2.1f);
    }

    // -------------------------------------------------------------------- header
    void DrawHeader(Graphics g)
    {
      using (LinearGradientBrush b = new LinearGradientBrush(
               new RectangleF(0, 0, DW, 96), Color.FromArgb(30, 62, 160, 210), Color.Transparent, 90f))
        g.FillRectangle(b, 0, 0, DW, 96);

      Emblem(g, new PointF(44, 38), 19f);

      TxtT(g, "DIGIMON WORLD ", fTitle, Ink, 74, 13, 2.4f);
      float pw = TrackWidth(g, "DIGIMON WORLD ", fTitle, 2.4f);
      TxtT(g, "3", fTitle, Gold, 74 + pw, 13, 2.4f);
      TxtT(g, "AUTO FARM TERMINAL", fSub, Gold, 75, 39, 2.8f);
      float tw = TrackWidth(g, "AUTO FARM TERMINAL", fSub, 2.8f);
      TxtT(g, "//  DW3 ONLINE", fSub, Color.FromArgb(135, Muted), 75 + tw + 20, 39, 1.5f);

      using (Pen p = new Pen(Color.FromArgb(46, 79, 214, 239), 1f))
        g.DrawLine(p, 22, 71.5f, DW - 22, 71.5f);

      if (running)
      {
        float sw = 170f;
        float x = -sw + (DW + sw * 2f) * pulse;
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(x, 71, sw, 2), Color.Transparent, Color.Transparent, 0f))
        {
          ColorBlend cb = new ColorBlend();
          cb.Colors = new Color[] { Color.FromArgb(0, Cyan), Color.FromArgb(190, Cyan), Color.FromArgb(0, Cyan) };
          cb.Positions = new float[] { 0f, 0.5f, 1f };
          b.InterpolationColors = cb;
          g.FillRectangle(b, x, 71, sw, 2);
        }
      }

      WindowButton(g, RClose, true, hotClose);
      WindowButton(g, RMin, false, hotMin);
    }

    void WindowButton(Graphics g, RectangleF r, bool close, bool hot)
    {
      if (hot) FillRound(g, r, 6, close ? Color.FromArgb(60, 255, 93, 108) : Color.FromArgb(24, 140, 210, 255));
      Color c = close ? (hot ? Red : Color.FromArgb(140, 110, 145, 175)) : Color.FromArgb(150, 110, 145, 175);
      using (Pen p = new Pen(c, 1.4f))
      {
        if (close)
        {
          g.DrawLine(p, r.X + 8, r.Y + 8, r.Right - 8, r.Bottom - 8);
          g.DrawLine(p, r.Right - 8, r.Y + 8, r.X + 8, r.Bottom - 8);
        }
        else g.DrawLine(p, r.X + 7, r.Y + 12, r.Right - 7, r.Y + 12);
      }
    }

    void GhostMark(Graphics g, PointF c, float r)
    {
      using (Pen p = new Pen(Color.FromArgb(15, Cyan), 1.2f)) g.DrawPolygon(p, HexPoints(c, r));
      using (Pen p = new Pen(Color.FromArgb(10, Cyan), 1f))
        g.DrawEllipse(p, c.X - r * 0.46f, c.Y - r * 0.46f, r * 0.92f, r * 0.92f);
      using (SolidBrush b = new SolidBrush(Color.FromArgb(12, Cyan)))
        g.FillPolygon(b, new PointF[] {
          new PointF(c.X, c.Y - r * 0.2f), new PointF(c.X + r * 0.2f, c.Y),
          new PointF(c.X, c.Y + r * 0.2f), new PointF(c.X - r * 0.2f, c.Y) });
    }

    void Emblem(Graphics g, PointF c, float rad)
    {
      PointF[] hex = HexPoints(c, rad);

      Bloom(g, c, rad * 2.2f, Cyan, 34);

      using (GraphicsPath p = new GraphicsPath())
      {
        p.AddPolygon(hex);
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(c.X - rad, c.Y - rad, rad * 2, rad * 2),
                 Color.FromArgb(30, 70, 110), Color.FromArgb(7, 16, 30), 90f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(235, Gold), 1.3f)) g.DrawPath(pen, p);
      }
      using (Pen pen = new Pen(Color.FromArgb(110, Cyan), 1f))
        g.DrawEllipse(pen, c.X - 9.5f, c.Y - 9.5f, 19, 19);
      using (SolidBrush b = new SolidBrush(Cyan)) g.FillPolygon(b, new PointF[] {
        new PointF(c.X, c.Y - 4.6f), new PointF(c.X + 4.6f, c.Y),
        new PointF(c.X, c.Y + 4.6f), new PointF(c.X - 4.6f, c.Y) });
    }

    static PointF[] HexPoints(PointF c, float rad)
    {
      PointF[] hex = new PointF[6];
      for (int i = 0; i < 6; i++)
      {
        double a = Math.PI / 180.0 * (60 * i + 90);
        hex[i] = new PointF(c.X + (float)(rad * Math.Cos(a)), c.Y - (float)(rad * Math.Sin(a)));
      }
      return hex;
    }

    // -------------------------------------------------------------------- status
    void DrawStatus(Graphics g)
    {
      Card(g, RStatus, "STATUS OPERASI");

      // live chip
      RectangleF chip = new RectangleF(RStatus.Right - 68, RStatus.Y + 9, 52, 16);
      FillRound(g, chip, 8, running ? Color.FromArgb(34, Cyan) : Color.FromArgb(18, 120, 150, 180));
      StrokeRound(g, chip, 8, running ? Color.FromArgb(120, Cyan) : Color.FromArgb(50, 120, 150, 180), 1f);
      Diamond(g, chip.X + 10, chip.Y + 8, 2.6f, running ? Cyan : MutedDim);
      TxtT(g, running ? "LIVE" : "IDLE", fTag, running ? Cyan : MutedDim, chip.X + 17, chip.Y + 4, 1.2f);

      // led
      PointF led = new PointF(RStatus.X + 26, RStatus.Y + 45);
      float glow = running ? 0.62f + 0.38f * (float)Math.Sin(pulse * Math.PI * 2) : 0.22f;
      Color lc = running ? ((fish || lure || trade || oasis) ? Gold : Cyan) : Color.FromArgb(90, 120, 155, 185);
      for (int i = 1; i <= 3; i++)
        using (SolidBrush b = new SolidBrush(Color.FromArgb(Al(16 * glow), lc)))
          g.FillEllipse(b, led.X - 6 - i * 3.2f, led.Y - 6 - i * 3.2f, (6 + i * 3.2f) * 2, (6 + i * 3.2f) * 2);
      using (SolidBrush b = new SolidBrush(Color.FromArgb(Al(90 + 165 * glow), lc)))
        g.FillEllipse(b, led.X - 5.2f, led.Y - 5.2f, 10.4f, 10.4f);
      using (SolidBrush b = new SolidBrush(Color.FromArgb(220, 240, 252, 255)))
        g.FillEllipse(b, led.X - 1.8f, led.Y - 1.8f, 3.6f, 3.6f);

      string state = running ? (trade ? "TRADE +" + tradeCount : (oasis ? "OASIS" : (fish ? "MANCING" : (lure ? "FARMING 3LURE" : "FARMING")))) : "STANDBY";
      TxtT(g, state, fBig, running ? Ink : Muted, RStatus.X + 44, RStatus.Y + 28, 1.8f);

      if (running)
      {
        TimeSpan ts = DateTime.Now - startedAt;
        TxtR(g, ts.ToString(@"hh\:mm\:ss"), fNum, Color.FromArgb(190, 205, 225, 242), RStatus.Right - 16, RStatus.Y + 34);
      }

      string sub = running
        ? "PID " + bot.Id + "  \u00B7  " + Path.GetFileName(logPath)
        : "tekan MULAI atau F9 / ENTER untuk menjalankan bot";
      Txt(g, sub, fBody, running ? Muted : Color.FromArgb(150, Muted), RStatus.X + 44, RStatus.Y + 55);

      if (running)
        TxtR(g, actions + " aksi  \u00B7  " + encounters + " enc", fMonoB, Color.FromArgb(200, Muted), RStatus.Right - 16, RStatus.Y + 56);

      Meter(g, RStatus.X + 16, RStatus.Y + 78, RStatus.Width - 32, "HP", shownHp >= 0 ? shownHp : hp,
            Green, Color.FromArgb(34, 168, 116));
      Meter(g, RStatus.X + 16, RStatus.Y + 98, RStatus.Width - 32, "DS", shownDs >= 0 ? shownDs : ds,
            Blue, Color.FromArgb(44, 104, 208));
    }

    void Meter(Graphics g, float x, float y, float w, string tag, float v, Color c1, Color c2)
    {
      TxtT(g, tag, fLabel, Label, x, y - 1.5f, 1.4f);
      RectangleF bar = new RectangleF(x + 28, y, w - 28 - 46, 9);
      using (GraphicsPath p = Round(bar, 4.5f))
      {
        using (SolidBrush b = new SolidBrush(Color.FromArgb(7, 15, 26))) g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(110, 30, 62, 92), 1f)) g.DrawPath(pen, p);
      }

      float val = v < 0 ? 0 : Math.Min(100f, v) / 100f;
      if (val > 0.01f)
      {
        RectangleF fill = bar;
        fill.Inflate(-1.2f, -1.2f);
        fill.Width = Math.Max(2.4f, (bar.Width - 2.4f) * val);
        using (GraphicsPath p = Round(fill, 3.4f))
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(bar.X, bar.Y, Math.Max(4f, bar.Width), bar.Height), c1, c2, 0f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(70, 255, 255, 255), 1f))
          g.DrawLine(pen, fill.X + 2, fill.Y + 1.2f, Math.Max(fill.X + 2.4f, fill.Right - 2), fill.Y + 1.2f);
      }

      using (Pen pen = new Pen(Color.FromArgb(175, 5, 11, 20), 1f))
        for (int i = 1; i < 10; i++)
        {
          float sx = bar.X + bar.Width * i / 10f;
          g.DrawLine(pen, sx, bar.Y + 1.2f, sx, bar.Bottom - 1.2f);
        }

      string s = v < 0 ? "--" : ((int)Math.Round(v)).ToString() + "%";
      TxtR(g, s, fMonoB, v < 0 ? MutedDim : Color.FromArgb(200, 218, 237), x + w, y - 5);
    }

    // -------------------------------------------------------------------- config
    void DrawConfig(Graphics g)
    {
      Card(g, RConfig, "KONFIGURASI");

      float segW = RSeg.Width / 5f;
      using (GraphicsPath p = Round(RSeg, 8))
      {
        using (SolidBrush b = new SolidBrush(Color.FromArgb(130, 6, 14, 25))) g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(55, 45, 95, 135), 1f)) g.DrawPath(pen, p);
      }
      for (int i = 0; i < 5; i++)
      {
        bool on = (i == 0) ? (!fish && !lure && !trade && !oasis) : (i == 1 ? fish : (i == 2 ? lure : (i == 3 ? trade : oasis)));
        bool hov = (i == 0) ? hotFarm : (i == 1 ? hotFish : (i == 2 ? hotLure : (i == 3 ? hotTrade : hotOasis)));
        RectangleF cell = new RectangleF(RSeg.X + i * segW, RSeg.Y, segW, RSeg.Height);
        RectangleF inner = cell;
        inner.Inflate(-3, -3);
        if (on)
        {
          FillRound(g, inner, 6, Color.FromArgb(34, Cyan));
          StrokeRound(g, inner, 6, Color.FromArgb(150, Cyan), 1f);
        }
        else if (hov) FillRound(g, inner, 6, Color.FromArgb(16, 160, 220, 255));
        string s = i == 0 ? "FARM" : (i == 1 ? "MANCING" : (i == 2 ? "3LURE" : (i == 3 ? "TRADE" : "OASIS")));
        Color tc = on ? Cyan : (hov ? Ink : Muted);
        TxtT(g, s, fBodyB, tc, cell.X + (cell.Width - TrackWidth(g, s, fBodyB, 1.6f)) / 2f, cell.Y + 8.5f, 1.6f);
      }

      if (trade) { DrawTradeChoices(g); return; }

      // step row
      TxtT(g, "TAP JALAN", fLabel, Label, RConfig.X + 16, RConfig.Y + 79, 2f);
      float t = (stepMs - 40) / 360f;
      if (t < 0) t = 0; if (t > 1) t = 1;
      RectangleF tr = RSlider;
      FillRound(g, tr, 3, Color.FromArgb(7, 15, 26));
      StrokeRound(g, tr, 3, Color.FromArgb(110, 30, 62, 92), 1f);
      float fx = tr.X + tr.Width * t;
      if (fx > tr.X + 2)
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(tr.X, tr.Y, Math.Max(4f, fx - tr.X), tr.Height), Cyan, Color.FromArgb(38, 132, 168), 0f))
          using (GraphicsPath p = Round(new RectangleF(tr.X, tr.Y, fx - tr.X, tr.Height), 3))
            g.FillPath(b, p);

      bool knobHot = hotSlider || draggingStep;
      if (knobHot) Bloom(g, new PointF(fx, tr.Y + 2), 16, Cyan, 60);
      using (SolidBrush b = new SolidBrush(Color.FromArgb(10, 22, 36))) g.FillEllipse(b, fx - 6, tr.Y - 4, 12, 12);
      using (Pen p = new Pen(knobHot ? Color.FromArgb(255, Cyan) : Color.FromArgb(200, Cyan), 1.6f))
        g.DrawEllipse(p, fx - 6, tr.Y - 4, 12, 12);
      using (SolidBrush b = new SolidBrush(Cyan)) g.FillEllipse(b, fx - 2, tr.Y + 0, 4, 4);

      TxtR(g, stepMs + " ms", fMono, Ink, RConfig.Right - 16, RConfig.Y + 80);

      // duration row
      TxtT(g, "DURASI", fLabel, Label, RConfig.X + 16, RConfig.Y + 113, 2f);
      RectangleF box = new RectangleF(RStepMinus.X, RStepMinus.Y, RStepPlus.Right - RStepMinus.X, RStepMinus.Height);
      FillRound(g, box, 7, Color.FromArgb(7, 15, 26));
      StrokeRound(g, box, 7, Color.FromArgb(90, 30, 62, 92), 1f);
      if (hotStep == 0) FillRound(g, new RectangleF(box.X + 1, box.Y + 1, 27, box.Height - 2), 6, Color.FromArgb(22, 160, 220, 255));
      if (hotStep == 1) FillRound(g, new RectangleF(box.Right - 28, box.Y + 1, 27, box.Height - 2), 6, Color.FromArgb(22, 160, 220, 255));
      using (Pen p = new Pen(Color.FromArgb(120, 40, 80, 112), 1f))
      {
        g.DrawLine(p, box.X + 28.5f, box.Y + 5, box.X + 28.5f, box.Bottom - 5);
        g.DrawLine(p, box.Right - 28.5f, box.Y + 5, box.Right - 28.5f, box.Bottom - 5);
      }
      using (Pen p = new Pen(Muted, 1.4f)) g.DrawLine(p, box.X + 10, box.Y + 13, box.X + 18, box.Y + 13);
      using (Pen p = new Pen(Muted, 1.4f))
      {
        g.DrawLine(p, box.Right - 18, box.Y + 13, box.Right - 10, box.Y + 13);
        g.DrawLine(p, box.Right - 14, box.Y + 9, box.Right - 14, box.Y + 17);
      }
      if (minutes <= 0)
        InfinityMark(g, box.X + box.Width / 2f, box.Y + box.Height / 2f, 6.4f, Gold);
      else
        TxtC(g, minutes.ToString(), fMonoB, Ink,
             new RectangleF(box.X + 28, box.Y, box.Width - 56, box.Height), 0);

      Txt(g, "menit", fBody, MutedDim, box.Right + 10, box.Y + 6);
      TxtR(g, "0 = tanpa batas", fBody, MutedDim, RConfig.Right - 16, box.Y + 6);
    }

    void DrawTradeChoices(Graphics g)
    {
      TxtT(g, "JUMLAH JUAL", fLabel, Label, RConfig.X + 16, RConfig.Y + 68, 2f);
      TxtR(g, "pasar tab Jual  \u00B7  Enter / OK", fBody, MutedDim, RConfig.Right - 16, RConfig.Y + 68);

      for (int i = 0; i < TradeCounts.Length; i++)
      {
        RectangleF chip = TradeChip(i);
        bool on = tradeCount == TradeCounts[i];
        bool hov = hotChip == i && !running;
        if (on)
        {
          FillRound(g, chip, 7, Color.FromArgb(34, Cyan));
          StrokeRound(g, chip, 7, Color.FromArgb(170, Cyan), 1f);
        }
        else if (hov) FillRound(g, chip, 7, Color.FromArgb(18, 160, 220, 255));
        else
        {
          FillRound(g, chip, 7, Color.FromArgb(7, 15, 26));
          StrokeRound(g, chip, 7, Color.FromArgb(85, 30, 62, 92), 1f);
        }
        TxtC(g, "+" + TradeCounts[i], fBodyB, on ? Cyan : (hov ? Ink : Muted), chip, 0);
      }
    }

    // -------------------------------------------------------------------- action
    void DrawAction(Graphics g)
    {
      RectangleF r = RAction;
      if (pressAction) r.Offset(0, 1.5f);

      bool hot = hotAction && !pressAction;
      Color top, bot, edge, fg;
      if (running)
      {
        top = hot ? Color.FromArgb(78, 26, 38) : Color.FromArgb(62, 21, 32);
        bot = Color.FromArgb(34, 12, 20);
        edge = Color.FromArgb(210, Red);
        fg = Color.FromArgb(255, 150, 160);
      }
      else
      {
        top = hot ? Color.FromArgb(255, 216, 124) : Color.FromArgb(247, 203, 99);
        bot = hot ? Color.FromArgb(226, 165, 52) : Color.FromArgb(207, 148, 38);
        edge = Color.FromArgb(255, 231, 174);
        fg = Color.FromArgb(30, 20, 6);
      }

      for (int i = 3; i >= 1; i--)
        StrokeRound(g, RectangleF.Inflate(r, i * 2.2f, i * 2.2f), 12 + i * 2f,
          Color.FromArgb(i == 1 ? 30 : 14, running ? Red : Gold), 1f);

      using (GraphicsPath p = Round(r, 11))
      {
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(r.X, r.Y - 6, r.Width, r.Height + 12), top, bot, 90f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(edge, 1.2f)) g.DrawPath(pen, p);
      }
      using (Pen pen = new Pen(Color.FromArgb(running ? 40 : 130, 255, 255, 255), 1f))
        g.DrawLine(pen, r.X + 20, r.Y + 2.2f, r.Right - 20, r.Y + 2.2f);

      string label = running ? "HENTIKAN BOT" : (trade ? "TAMBAH ITEM +" + tradeCount : (oasis ? "MULAI OASIS" : (fish ? "MULAI MANCING" : (lure ? "MULAI 3LURE" : "MULAI FARM"))));
      float tw = TrackWidth(g, label, fBtn, 2.4f);
      float iconW = 12f, gap = 13f;
      float x0 = r.X + (r.Width - (tw + iconW + gap)) / 2f;
      float cy = r.Y + r.Height / 2f;

      if (running)
      {
        FillRound(g, new RectangleF(x0, cy - 5.5f, 11, 11), 2.5f, fg);
      }
      else
      {
        using (SolidBrush b = new SolidBrush(fg)) g.FillPolygon(b, new PointF[] {
          new PointF(x0, cy - 7), new PointF(x0 + 12, cy), new PointF(x0, cy + 7) });
      }

      TxtT(g, label, fBtn, fg, x0 + iconW + gap, cy - fBtn.GetHeight(g) / 2f - 1.5f, 2.4f);

      if (!trade)
      {
        if (minutes <= 0)
          InfinityMark(g, r.Right - 26, cy, 5.6f, Color.FromArgb(running ? 120 : 150, fg));
        else
          TxtR(g, minutes + "m", fMono, Color.FromArgb(running ? 130 : 150, fg), r.Right - 18, cy - 8);
      }

      string hint = notice.Length > 0 ? notice
        : running ? (trade ? "F9 / ENTER hentikan    \u00B7    bot menekan panah kanan di pasar"
                          : "F9 / ENTER hentikan bot    \u00B7    ESC keluar")
        : trade ? "ENTER / OK = tambah item    \u00B7    panah kanan x" + tradeCount + "    \u00B7    ESC"
        : "F9 / ENTER mulai / stop    \u00B7    1 / 2 / 3 / 4 / 5 mode    \u00B7    ESC keluar";
      TxtC(g, hint, fBody, notice.Length > 0 ? Red : MutedDim,
            new RectangleF(22, 441, 392, 14), 0);
    }

    // ------------------------------------------------------------------- console
    void DrawConsole(Graphics g)
    {
      Card(g, RConsole, "LOG AKTIVITAS");

      PointF dot = new PointF(RConsole.Right - 58, RConsole.Y + 17.5f);
      float gl = running ? 0.55f + 0.45f * (float)Math.Sin(pulse * Math.PI * 2) : 0.25f;
      using (SolidBrush b = new SolidBrush(Color.FromArgb(Al(210 * gl), running ? Cyan : MutedDim)))
        g.FillEllipse(b, dot.X - 2.4f, dot.Y - 2.4f, 4.8f, 4.8f);
      TxtT(g, running ? "STREAM" : "STANDBY", fTag, running ? Cyan : MutedDim, RConsole.Right - 50, RConsole.Y + 13.5f, 1.2f);

      RectangleF inner = RConIn;
      using (GraphicsPath p = Round(inner, 7))
      using (SolidBrush b = new SolidBrush(Color.FromArgb(6, 14, 25))) g.FillPath(b, p);
      StrokeRound(g, inner, 7, Color.FromArgb(95, 30, 68, 100), 1f);
      using (Pen pen = new Pen(Color.FromArgb(30, Cyan), 1f))
        g.DrawLine(pen, inner.X + 8, inner.Y + 1.4f, inner.Right - 8, inner.Y + 1.4f);

      RectangleF clip = inner;
      clip.Inflate(-2, -2);
      using (GraphicsPath cp = Round(clip, 6))
      {
        g.SetClip(cp);
        float x = inner.X + 9;
        int n = conText.Count;
        int visible = (int)((inner.Height - 10) / LineH);

        if (n == 0)
        {
          PointF mid = new PointF(inner.X + inner.Width / 2, inner.Y + inner.Height / 2);
          GhostMark(g, new PointF(mid.X, mid.Y - 16), 46);
          TxtC(g, "menunggu perintah ...", fMono, MutedDim,
               new RectangleF(inner.X, mid.Y + 30, inner.Width, 16), 0);
        }
        else
        {
          int end = n - 1 - scrollBack;
          if (end < 0) end = 0;
          int start = Math.Max(0, end - visible + 1);
          float y = inner.Bottom - 6 - (end - start + 1) * LineH;
          for (int i = start; i <= end; i++)
          {
            string s = conText[i];
            Color c = conColor[i];
            float xx = x;
            if (s.Length > 9 && s[2] == ':' && s[5] == ':')
            {
              string ts = s.Substring(0, 8);
              using (SolidBrush b = new SolidBrush(Color.FromArgb(150, Muted)))
                g.DrawString(ts, fMono, b, xx, y, StringFormat.GenericTypographic);
              xx += TrackWidth(g, ts, fMono, 0) + Advance(g, ' ', fMono, 0) + 2;
              using (SolidBrush b = new SolidBrush(c))
                g.DrawString(s.Substring(9), fMono, b, xx, y, StringFormat.GenericTypographic);
            }
            else
            {
              using (SolidBrush b = new SolidBrush(c))
                g.DrawString(s, fMono, b, xx, y, StringFormat.GenericTypographic);
            }
            y += LineH;
          }
        }

        // fade at the top edge of the stream
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(inner.X, inner.Y, inner.Width, 18),
                 Color.FromArgb(210, 7, 15, 26), Color.Transparent, 90f))
          g.FillRectangle(b, inner.X, inner.Y + 1, inner.Width, 18);

        if (scrollBack > 0 && n > 0)
        {
          RectangleF trk = new RectangleF(inner.Right - 5.5f, inner.Y + 8, 3, inner.Height - 16);
          FillRound(g, trk, 1.5f, Color.FromArgb(50, 60, 100, 135));
          float frac = (float)visible / Math.Max(1, n);
          float th = Math.Max(14f, trk.Height * frac);
          float pos = trk.Y + (trk.Height - th) * ((float)scrollBack / Math.Max(1, n - visible));
          FillRound(g, new RectangleF(trk.X, pos, 3, th), 1.5f, Color.FromArgb(190, Cyan));
        }
        g.ResetClip();
      }

      // folder button
      bool fh = hotFolder;
      if (fh) FillRound(g, RFolder, 6, Color.FromArgb(20, 160, 220, 255));
      StrokeRound(g, RFolder, 6, Color.FromArgb(fh ? 120 : 60, 45, 95, 135), 1f);
      Color ic = fh ? Cyan : Color.FromArgb(170, Muted);
      using (Pen p = new Pen(ic, 1.2f))
      {
        RectangleF f = new RectangleF(RFolder.X + 10, RFolder.Y + 9, 11, 8);
        g.DrawRectangle(p, f.X, f.Y + 1, f.Width, f.Height - 1);
        g.DrawLine(p, f.X, f.Y + 4, f.X + f.Width, f.Y + 4);
        g.DrawLine(p, f.X, f.Y + 1, f.X + 4, f.Y + 1);
      }
      TxtT(g, "FOLDER LOG", fTag, fh ? Cyan : Color.FromArgb(190, Muted), RFolder.X + 27, RFolder.Y + 9, 1.3f);

      TxtR(g, conText.Count + " baris", fMono, MutedDim, RConsole.Right - 14, RConsole.Bottom - 26);
    }

    // --------------------------------------------------------------------- footer
    void DrawFooter(Graphics g)
    {
      using (Pen pen = new Pen(Color.FromArgb(34, 79, 214, 239), 1f))
        g.DrawLine(pen, 22, 470.5f, DW - 22, 470.5f);

      TxtT(g, "DW3 AUTO FARM", fTag, Color.FromArgb(150, Muted), 22, 478, 1.2f);
      float fw = TrackWidth(g, "DW3 AUTO FARM", fTag, 1.2f);
      TxtT(g, "GUI v2.47", fTag, Color.FromArgb(140, Gold), 22 + fw + 18, 478, 1.2f);

      if (lastEvent.Length > 0)
      {
        string s = lastEvent;
        if (s.Length > 54) s = s.Substring(0, 54) + "\u2026";
        TxtC(g, s, fMono, Color.FromArgb(120, Muted), new RectangleF(200, 475, 340, 14), 0);
      }

      Color gc = gameUp ? Green : Color.FromArgb(170, Red);
      Diamond(g, DW - 148, 484, 2.8f, gc);
      TxtT(g, gameUp ? "GAME TERHUBUNG" : "GAME OFFLINE", fTag, gc, DW - 140, 478, 1.4f);
    }

    // -------------------------------------------------------------------- confirm
    void DrawConfirm(Graphics g)
    {
      using (SolidBrush b = new SolidBrush(Color.FromArgb(190, 3, 7, 13)))
        g.FillRectangle(b, 0, 0, DW, DH);

      RectangleF r = RConfirm;
      using (GraphicsPath p = Round(r, 14))
      {
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(r.X, r.Y - 4, r.Width, r.Height + 8),
                 Color.FromArgb(24, 46, 72), Color.FromArgb(9, 18, 31), 90f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(190, Red), 1.2f)) g.DrawPath(pen, p);
      }
      using (Pen pen = new Pen(Color.FromArgb(30, 255, 255, 255), 1f))
        g.DrawLine(pen, r.X + 20, r.Y + 1.4f, r.Right - 20, r.Y + 1.4f);

      Diamond(g, r.X + r.Width / 2f - 74, r.Y + 30, 3.4f, Red);
      TxtT(g, "HENTIKAN BOT?", fTitle, Ink, r.X + r.Width / 2f - 60, r.Y + 21, 2.2f);

      TxtC(g, "Bot sedang berjalan. Menutup terminal akan", fBody, Muted,
           new RectangleF(r.X, r.Y + 56, r.Width, 14), 0);
      TxtC(g, "menghentikan farm dan mengakhiri sesi ini.", fBody, Muted,
           new RectangleF(r.X, r.Y + 73, r.Width, 14), 0);

      Point mp = PointToClient(Cursor.Position);
      PointF m = new PointF(mp.X / S, mp.Y / S);
      bool hy = RConfirmYes.Contains(m), hn = RConfirmNo.Contains(m);

      using (GraphicsPath p = Round(RConfirmYes, 8))
      {
        using (LinearGradientBrush b = new LinearGradientBrush(
                 new RectangleF(RConfirmYes.X, RConfirmYes.Y - 4, RConfirmYes.Width, RConfirmYes.Height + 8),
                 hy ? Color.FromArgb(196, 62, 76) : Color.FromArgb(168, 48, 62), Color.FromArgb(112, 28, 40), 90f))
          g.FillPath(b, p);
        using (Pen pen = new Pen(Color.FromArgb(220, 255, 140, 152), 1f)) g.DrawPath(pen, p);
      }
      float yx = RConfirmYes.X + 48;
      FillRound(g, new RectangleF(yx, RConfirmYes.Y + 14, 9, 9), 2, Color.FromArgb(255, 226, 230));
      TxtT(g, "YA, HENTIKAN", fBodyB, Color.FromArgb(255, 236, 238), yx + 16, RConfirmYes.Y + 11, 1.4f);

      if (hn) FillRound(g, RConfirmNo, 8, Color.FromArgb(18, 160, 220, 255));
      StrokeRound(g, RConfirmNo, 8, Color.FromArgb(hn ? 120 : 70, 60, 110, 150), 1f);
      float nx = RConfirmNo.X + 54;
      using (Pen p = new Pen(Muted, 1.3f))
      {
        g.DrawLine(p, nx, RConfirmNo.Y + 12, nx, RConfirmNo.Y + 24);
        g.DrawLine(p, nx, RConfirmNo.Y + 24, nx + 12, RConfirmNo.Y + 24);
        g.DrawLine(p, nx, RConfirmNo.Y + 12, nx + 12, RConfirmNo.Y + 12);
        g.DrawLine(p, nx + 12, RConfirmNo.Y + 12, nx + 12, RConfirmNo.Y + 24);
      }
      TxtT(g, "BATAL", fBodyB, Ink, nx + 22, RConfirmNo.Y + 11, 1.4f);
    }

  }
}
