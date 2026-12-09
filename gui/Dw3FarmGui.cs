// GUI for dw3-farm.ps1. Compiles to a single portable exe with build-gui.cmd.
// It starts and stops the PowerShell bot itself, so no .cmd window is needed:
// the bot runs hidden and its console output is mirrored into the activity box.
using System;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.Reflection;
using System.Text;
using System.Windows.Forms;

namespace Dw3FarmGui
{
  static class Program
  {
    [STAThread]
    static void Main()
    {
      Application.EnableVisualStyles();
      Application.SetCompatibleTextRenderingDefault(false);
      Application.Run(new MainForm());
    }
  }

  sealed class MainForm : Form
  {
    private readonly Label lblStatus;
    private readonly Label lblDetail;
    private readonly Label lblLast;
    private readonly Label lblHint;
    private readonly NumericUpDown numStep;
    private readonly NumericUpDown numMinutes;
    private readonly Button btnFarm;
    private readonly Button btnFish;
    private readonly Button btnStop;
    private readonly Button btnFolder;
    private readonly TextBox txtOut;
    private readonly Timer tick;

    private Process bot;
    private DateTime startedAt;
    private bool fishMode;
    private string logPath;

    public MainForm()
    {
      Text = "DW3 Auto Farm";
      ClientSize = new Size(478, 452);
      FormBorderStyle = FormBorderStyle.FixedSingle;
      MaximizeBox = false;
      StartPosition = FormStartPosition.CenterScreen;
      Font = new Font("Segoe UI", 9F);
      BackColor = Color.FromArgb(246, 247, 249);
      FormClosing += OnClosing;

      var lblTitle = new Label();
      lblTitle.Text = "DW3 Auto Farm";
      lblTitle.Font = new Font("Segoe UI", 14F, FontStyle.Bold);
      lblTitle.AutoSize = true;
      lblTitle.Location = new Point(16, 10);
      Controls.Add(lblTitle);

      lblStatus = new Label();
      lblStatus.Text = "\u25CF Berhenti";
      lblStatus.ForeColor = Color.Firebrick;
      lblStatus.Font = new Font("Segoe UI", 10F, FontStyle.Bold);
      lblStatus.AutoSize = true;
      lblStatus.Location = new Point(16, 44);
      Controls.Add(lblStatus);

      lblDetail = new Label();
      lblDetail.Text = "Belum jalan.";
      lblDetail.ForeColor = Color.DimGray;
      lblDetail.AutoSize = true;
      lblDetail.Location = new Point(130, 47);
      Controls.Add(lblDetail);

      var box = new GroupBox();
      box.Text = "Pengaturan";
      box.Location = new Point(16, 74);
      box.Size = new Size(446, 108);
      Controls.Add(box);

      var lblStep = new Label();
      lblStep.Text = "Panjang tap jalan (ms)";
      lblStep.AutoSize = true;
      lblStep.Location = new Point(12, 26);
      box.Controls.Add(lblStep);

      numStep = new NumericUpDown();
      numStep.Minimum = 40;
      numStep.Maximum = 400;
      numStep.Increment = 10;
      numStep.Value = 150;
      numStep.Location = new Point(166, 23);
      numStep.Size = new Size(64, 23);
      box.Controls.Add(numStep);

      var lblStepHint = new Label();
      lblStepHint.Text = "kecil = makin diam di tempat";
      lblStepHint.ForeColor = Color.DimGray;
      lblStepHint.AutoSize = true;
      lblStepHint.Location = new Point(238, 26);
      box.Controls.Add(lblStepHint);

      var lblMin = new Label();
      lblMin.Text = "Durasi (menit, 0 = tanpa batas)";
      lblMin.AutoSize = true;
      lblMin.Location = new Point(12, 58);
      box.Controls.Add(lblMin);

      numMinutes = new NumericUpDown();
      numMinutes.Minimum = 0;
      numMinutes.Maximum = 1440;
      numMinutes.Value = 0;
      numMinutes.Location = new Point(196, 55);
      numMinutes.Size = new Size(64, 23);
      box.Controls.Add(numMinutes);

      lblHint = new Label();
      lblHint.Text = "Mode mancing: karakter harus sudah berdiri di tepi air.";
      lblHint.ForeColor = Color.DimGray;
      lblHint.AutoSize = true;
      lblHint.Location = new Point(12, 84);
      box.Controls.Add(lblHint);

      btnFarm = new Button();
      btnFarm.Text = "Mulai Farm";
      btnFarm.Location = new Point(16, 192);
      btnFarm.Size = new Size(112, 30);
      btnFarm.Click += delegate { StartBot(false); };
      Controls.Add(btnFarm);

      btnFish = new Button();
      btnFish.Text = "Mulai Mancing";
      btnFish.Location = new Point(134, 192);
      btnFish.Size = new Size(120, 30);
      btnFish.Click += delegate { StartBot(true); };
      Controls.Add(btnFish);

      btnStop = new Button();
      btnStop.Text = "Stop";
      btnStop.Location = new Point(260, 192);
      btnStop.Size = new Size(96, 30);
      btnStop.Enabled = false;
      btnStop.Click += delegate { StopBot(); };
      Controls.Add(btnStop);

      btnFolder = new Button();
      btnFolder.Text = "Folder Log";
      btnFolder.Location = new Point(362, 192);
      btnFolder.Size = new Size(100, 30);
      btnFolder.Click += delegate { OpenLogFolder(); };
      Controls.Add(btnFolder);

      var lblAct = new Label();
      lblAct.Text = "Aktivitas bot";
      lblAct.AutoSize = true;
      lblAct.Location = new Point(16, 232);
      Controls.Add(lblAct);

      txtOut = new TextBox();
      txtOut.Multiline = true;
      txtOut.ReadOnly = true;
      txtOut.ScrollBars = ScrollBars.Vertical;
      txtOut.BackColor = Color.White;
      txtOut.Font = new Font("Consolas", 8.25F);
      txtOut.Location = new Point(16, 252);
      txtOut.Size = new Size(446, 158);
      Controls.Add(txtOut);

      lblLast = new Label();
      lblLast.Text = "";
      lblLast.ForeColor = Color.DimGray;
      lblLast.AutoEllipsis = true;
      lblLast.AutoSize = false;
      lblLast.Location = new Point(16, 418);
      lblLast.Size = new Size(446, 18);
      Controls.Add(lblLast);

      tick = new Timer();
      tick.Interval = 1000;
      tick.Tick += delegate { OnTick(); };
      tick.Start();

      LoadSettings();
    }

    private bool Running
    {
      get { return bot != null && !bot.HasExited; }
    }

    private string ExeDir
    {
      get { return Path.GetDirectoryName(Application.ExecutablePath); }
    }

    // Prefer the script next to the exe (or one level up when built inside the
    // repo) so editing dw3-farm.ps1 needs no rebuild. Fall back to the copy
    // embedded in this exe, which keeps the exe itself portable on its own.
    private static string ScriptPath()
    {
      string dir = Path.GetDirectoryName(Application.ExecutablePath);
      string[] candidates = new string[]
      {
        Path.Combine(dir, "dw3-farm.ps1"),
        Path.Combine(Path.Combine(dir, ".."), "dw3-farm.ps1")
      };
      foreach (string c in candidates)
      {
        if (File.Exists(c)) return Path.GetFullPath(c);
      }

      Assembly asm = Assembly.GetExecutingAssembly();
      using (Stream s = asm.GetManifestResourceStream("dw3-farm.ps1"))
      {
        if (s == null) return null;
        string tmp = Path.Combine(Path.GetTempPath(), "dw3-auto-farm");
        Directory.CreateDirectory(tmp);
        string p = Path.Combine(tmp, "dw3-farm.ps1");
        using (FileStream f = File.Create(p)) { s.CopyTo(f); }
        return p;
      }
    }

    private void StartBot(bool fish)
    {
      if (Running) return;
      if (RunningProcessOutsideGui())
      {
        MessageBox.Show(this,
          "Sudah ada bot dw3-farm.ps1 yang jalan di luar GUI ini.\r\n" +
          "Tutup dulu (Ctrl+C di jendelanya), karena dua bot sekaligus membuat\r\n" +
          "slot perintah meleset.",
          "Bot lain masih jalan", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        return;
      }

      string script = ScriptPath();
      if (script == null)
      {
        MessageBox.Show(this,
          "dw3-farm.ps1 tidak ditemukan di folder exe.\r\n" +
          "Taruh dw3-farm-gui.exe satu folder dengan dw3-farm.ps1.",
          "Skrip tidak ada", MessageBoxButtons.OK, MessageBoxIcon.Error);
        return;
      }

      int minutes = (int)numMinutes.Value;
      int seconds = minutes <= 0 ? 0 : minutes * 60;
      string dir = Path.GetDirectoryName(script);
      logPath = Path.Combine(dir, (fish ? "fish-" : "farm-") + DateTime.Now.ToString("HHmmss") + ".log");

      StringBuilder a = new StringBuilder();
      a.Append("-NoProfile -ExecutionPolicy Bypass -File \"").Append(script).Append("\"");
      a.Append(" -Seconds ").Append(seconds);
      a.Append(" -StepMs ").Append((int)numStep.Value);
      a.Append(" -LogPath \"").Append(logPath).Append("\"");
      if (fish) a.Append(" -Fish");

      ProcessStartInfo psi = new ProcessStartInfo("powershell.exe", a.ToString());
      psi.UseShellExecute = false;
      psi.CreateNoWindow = true;
      psi.RedirectStandardOutput = true;
      psi.RedirectStandardError = true;
      psi.WorkingDirectory = dir;

      bot = new Process();
      bot.StartInfo = psi;
      bot.EnableRaisingEvents = true;
      bot.OutputDataReceived += delegate(object s, DataReceivedEventArgs e) { Append(e.Data); };
      bot.ErrorDataReceived += delegate(object s, DataReceivedEventArgs e) { Append("ERR " + e.Data); };
      bot.Exited += delegate { BeginInvoke((Action)OnBotExit); };

      try
      {
        bot.Start();
        bot.BeginOutputReadLine();
        bot.BeginErrorReadLine();
      }
      catch (Exception ex)
      {
        MessageBox.Show(this, "Gagal menjalankan PowerShell:\r\n" + ex.Message,
          "Gagal start", MessageBoxButtons.OK, MessageBoxIcon.Error);
        bot = null;
        return;
      }

      startedAt = DateTime.Now;
      fishMode = fish;
      txtOut.Clear();
      Append("menjalankan: powershell " + a.ToString());
      SetRunning(true);
    }

    private void StopBot()
    {
      if (bot == null) return;
      try
      {
        if (!bot.HasExited)
        {
          bot.Kill();
          bot.WaitForExit(4000);
        }
      }
      catch { }
      Append("bot dihentikan.");
      SetRunning(false);
      lblDetail.Text = "Berhenti (dihentikan dari GUI).";
    }

    private void OnBotExit()
    {
      int code = -1;
      try { code = bot.ExitCode; } catch { }
      SetRunning(false);
      lblDetail.Text = "Selesai (exit " + code + "). Lihat log: " + Path.GetFileName(logPath);
    }

    private void SetRunning(bool on)
    {
      btnFarm.Enabled = !on;
      btnFish.Enabled = !on;
      numStep.Enabled = !on;
      numMinutes.Enabled = !on;
      btnStop.Enabled = on;
      if (on)
      {
        lblStatus.ForeColor = Color.SeaGreen;
        lblStatus.Text = "\u25CF Jalan (" + (fishMode ? "mancing" : "farm") + ")";
      }
      else
      {
        lblStatus.ForeColor = Color.Firebrick;
        lblStatus.Text = "\u25CF Berhenti";
        bot = null;
      }
    }

    private void OnTick()
    {
      if (Running)
      {
        TimeSpan t = DateTime.Now - startedAt;
        lblDetail.Text = "PID " + bot.Id + "  \u00B7  " + t.ToString(@"hh\:mm\:ss") +
          "  \u00B7  " + Path.GetFileName(logPath);
        LastLogLine();
      }
    }

    private void LastLogLine()
    {
      if (logPath == null) return;
      try
      {
        if (!File.Exists(logPath)) return;
        using (FileStream fs = new FileStream(logPath, FileMode.Open, FileAccess.Read, FileShare.ReadWrite))
        using (StreamReader sr = new StreamReader(fs))
        {
          string line, last = null;
          while ((line = sr.ReadLine()) != null)
          {
            if (line.Length > 0) last = line;
          }
          if (last != null && last.StartsWith("time,") == false)
          {
            lblLast.Text = last;
          }
        }
      }
      catch { }
    }

    private void Append(string line)
    {
      if (line == null) return;
      if (IsDisposed) return;
      if (InvokeRequired) { BeginInvoke((Action<string>)Append, line); return; }
      txtOut.AppendText(line + "\r\n");
      if (txtOut.Lines.Length > 400)
      {
        string[] keep = txtOut.Lines;
        txtOut.Lines = null;
        txtOut.Lines = keep;
        int drop = keep.Length - 400;
        string[] slice = new string[keep.Length - drop];
        Array.Copy(keep, drop, slice, 0, slice.Length);
        txtOut.Lines = slice;
      }
      txtOut.SelectionStart = txtOut.TextLength;
      txtOut.ScrollToCaret();
    }

    private void OpenLogFolder()
    {
      try
      {
        string dir = ExeDir;
        string script = ScriptPath();
        if (script != null) dir = Path.GetDirectoryName(script);
        if (logPath != null && File.Exists(logPath))
          Process.Start("explorer.exe", "/select,\"" + logPath + "\"");
        else
          Process.Start("explorer.exe", "\"" + dir + "\"");
      }
      catch { }
    }

    private static bool RunningProcessOutsideGui()
    {
      try
      {
        foreach (Process p in Process.GetProcessesByName("powershell"))
        {
          try
          {
            string cmd = GetCommandLine(p.Id);
            if (cmd != null && cmd.IndexOf("dw3-farm.ps1", StringComparison.OrdinalIgnoreCase) >= 0)
              return true;
          }
          catch { }
        }
      }
      catch { }
      return false;
    }

    // WMI keeps the full command line of another process; Process.MainModule
    // does not expose arguments and throws for processes we cannot open.
    private static string GetCommandLine(int pid)
    {
      try
      {
        using (System.Management.ManagementObject mo = new System.Management.ManagementObject(
          "Win32_Process.Handle='" + pid + "'"))
        {
          if (mo["CommandLine"] == null) return null;
          return mo["CommandLine"].ToString();
        }
      }
      catch { return null; }
    }

    private void LoadSettings()
    {
      try
      {
        string ini = Path.Combine(ExeDir, "dw3-gui.ini");
        if (!File.Exists(ini)) return;
        foreach (string raw in File.ReadAllLines(ini))
        {
          string[] kv = raw.Split('=');
          if (kv.Length != 2) continue;
          int v;
          if (!int.TryParse(kv[1].Trim(), out v)) continue;
          if (kv[0].Trim() == "StepMs" && v >= 40 && v <= 400) numStep.Value = v;
          if (kv[0].Trim() == "Minutes" && v >= 0 && v <= 1440) numMinutes.Value = v;
        }
      }
      catch { }
    }

    private void SaveSettings()
    {
      try
      {
        string ini = Path.Combine(ExeDir, "dw3-gui.ini");
        File.WriteAllText(ini, "StepMs=" + (int)numStep.Value + "\r\nMinutes=" + (int)numMinutes.Value + "\r\n");
      }
      catch { }
    }

    private void OnClosing(object sender, FormClosingEventArgs e)
    {
      SaveSettings();
      tick.Stop();
      if (Running)
      {
        DialogResult r = MessageBox.Show(this,
          "Bot masih jalan. Hentikan dan tutup?",
          "DW3 Auto Farm", MessageBoxButtons.YesNo, MessageBoxIcon.Question);
        if (r != DialogResult.Yes) { e.Cancel = true; tick.Start(); return; }
        StopBot();
      }
    }
  }
}
