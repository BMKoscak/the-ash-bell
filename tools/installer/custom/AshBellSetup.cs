// The Ash Bell - custom installer and uninstaller (Blind Dragon Studios).
//
// One borderless, fully custom-drawn window in the game's style: key art, the logo, Cinzel and
// Barlow type, drifting embers, an ember progress bar, a chapter slideshow while files copy, and
// the title theme playing quietly (with a mute button). No Windows wizard pages anywhere.
//
// Build: tools/installer/custom/build.sh <version>  (csc.exe from .NET Framework 4, C# 5)
// The exe holds no game files, only a list of pieces (manifest.txt, written by pack.py). It fetches them
// from the GitHub release over https, four at a time, checks each against its SHA-256, unpacks it straight
// into <file>.part, and renames the files once everything is in. Stopping and starting again picks up at
// the last finished piece. If the data files lie next to the exe they are used instead of the internet.
// The installed copy of this exe is "Uninstall The Ash Bell.exe", which opens in uninstall mode.

using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.IO.Compression;
using System.Net;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

[assembly: AssemblyTitle("The Ash Bell Setup")]
[assembly: AssemblyCompany("Blind Dragon Studios")]
[assembly: AssemblyProduct("The Ash Bell")]
[assembly: AssemblyCopyright("Blind Dragon Studios")]

namespace AshBellSetup
{
    static class App
    {
        public const string Name = "The Ash Bell";
        public const string Publisher = "Blind Dragon Studios";
        public const string ExeName = "TheAshBell.exe";
        public const string UninstallerName = "Uninstall The Ash Bell.exe";
        public static string RegKey = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\TheAshBell";
        public static bool Testing;   // the self-test must never touch a real installation
        public static string Version = "0.0.0";

        [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

        [STAThread]
        static void Main(string[] args)
        {
            try { SetProcessDPIAware(); } catch { }
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Version = ReadResourceText("version.txt").Trim();
            for (int i = 0; i + 1 < args.Length; i++) if (args[i] == "--source") Manifest.Source = args[i + 1];
            Manifest.Load();
            bool uninstall = false;
            foreach (string a in args) if (a == "--uninstall") uninstall = true;
            string self = Assembly.GetExecutingAssembly().Location;
            if (Path.GetFileName(self).Equals(UninstallerName, StringComparison.OrdinalIgnoreCase)) uninstall = true;
            if (uninstall && !args.Contains("--from-temp"))
            {
                // Run from a temp copy so the uninstaller can delete its own folder.
                string tmp = Path.Combine(Path.GetTempPath(), "AshBellUninstall_" + Guid.NewGuid().ToString("N") + ".exe");
                File.Copy(self, tmp, true);
                Process.Start(new ProcessStartInfo(tmp, "--uninstall --from-temp \"" + Path.GetDirectoryName(self) + "\"") { UseShellExecute = false });
                return;
            }
            // Test hooks: --shots <dir> renders every page to PNG; --selftest <dir> installs into
            // <dir> without a window, checks the files, then uninstalls.
            for (int i = 0; i + 1 < args.Length; i++)
            {
                if (args[i] == "--shots") { SetupForm.Shots(args[i + 1]); return; }
                if (args[i] == "--selftest") { Environment.ExitCode = SelfTest(args[i + 1]); return; }
            }
            string uninstallDir = null;
            for (int i = 0; i < args.Length; i++) if (args[i] == "--from-temp" && i + 1 < args.Length) uninstallDir = args[i + 1];
            Application.Run(new SetupForm(uninstall, uninstallDir));
        }

        static int SelfTest(string dir)
        {
            string log = Path.Combine(Path.GetTempPath(), "ashbell_selftest.txt");
            StringBuilder sb = new StringBuilder();
            Testing = true; RegKey += "SelfTest";
            Installer job = new Installer();
            job.Target = dir; job.Desktop = false; job.StartMenu = false;
            sb.AppendLine("required " + Installer.RequiredBytes());
            if (Environment.GetEnvironmentVariable("ASHBELL_CUT") != null)
            {
                // stop part way, then start again as a second run would
                Thread cut = new Thread(delegate () { while (job.Progress < 0.4f && !job.Done) Thread.Sleep(20); job.Cancel = true; });
                cut.Start(); job.RunInstall();
                sb.AppendLine("cut at " + job.Got + " error " + (job.Error ?? "none"));
                job = new Installer(); job.Target = dir; job.Desktop = false; job.StartMenu = false;
            }
            DateTime t0 = DateTime.UtcNow;
            job.RunInstall();
            sb.AppendLine("seconds " + (DateTime.UtcNow - t0).TotalSeconds.ToString("0.0") + " got " + job.Got + " of " + Manifest.Download);
            if (Environment.GetEnvironmentVariable("ASHBELL_KEEP") != null) { File.WriteAllText(log, sb.ToString() + "error " + (job.Error ?? "none")); return job.Error == null ? 0 : 1; }
            sb.AppendLine("install error " + (job.Error ?? "none") + " progress " + job.Progress);
            foreach (string f in Directory.GetFiles(dir, "*", SearchOption.AllDirectories))
                sb.AppendLine("  " + f.Substring(dir.Length) + " " + new FileInfo(f).Length);
            using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RegKey))
                sb.AppendLine("registry " + (k != null ? k.GetValue("DisplayVersion") + " " + k.GetValue("UninstallString") : "missing"));
            Installer un = new Installer();
            un.Target = dir;
            un.RunUninstall();
            sb.AppendLine("uninstall error " + (un.Error ?? "none") + " dir left " + Directory.Exists(dir));
            using (RegistryKey k = Registry.CurrentUser.OpenSubKey(RegKey))
                sb.AppendLine("registry after " + (k != null ? "present" : "removed"));
            File.WriteAllText(log, sb.ToString());
            return job.Error == null && un.Error == null ? 0 : 1;
        }

        static bool Contains(this string[] a, string v) { foreach (string s in a) if (s == v) return true; return false; }

        public static Stream Res(string name)
        {
            return Assembly.GetExecutingAssembly().GetManifestResourceStream(name);
        }

        public static string ReadResourceText(string name)
        {
            using (Stream s = Res(name)) { if (s == null) return ""; using (StreamReader r = new StreamReader(s)) return r.ReadToEnd(); }
        }

        public static byte[] ReadResourceBytes(string name)
        {
            using (Stream s = Res(name)) { if (s == null) return null; MemoryStream m = new MemoryStream(); s.CopyTo(m); return m.ToArray(); }
        }

        public static Image ResImage(string name)
        {
            byte[] b = ReadResourceBytes(name);
            return b == null ? null : Image.FromStream(new MemoryStream(b));
        }
    }

    // ------------------------------------------------------------------ what to fetch

    class Piece { public int Part; public long At; public int Size; public int Raw; public bool Packed; public string Hash; public long Out; }
    class GameFile { public string Path; public long Size, Start; }

    static class Manifest
    {
        public static string Base = "";
        public static List<string> Parts = new List<string>();
        public static List<GameFile> Files = new List<GameFile>();
        public static List<Piece> Pieces = new List<Piece>();
        public static long Download, Installed;
        public static string Source;     // test hook: another address or a folder

        public static void Load()
        {
            foreach (string line in App.ReadResourceText("manifest.txt").Split('\n'))
            {
                string[] w = line.Split(' ');
                if (w[0] == "base") Base = w[1];
                else if (w[0] == "part") Parts.Add(w[1]);
                else if (w[0] == "file")
                {
                    GameFile f = new GameFile(); f.Size = long.Parse(w[1]); f.Path = line.Substring(6 + w[1].Length); f.Start = Installed;
                    Installed += f.Size; Files.Add(f);
                }
                else if (w[0] == "chunk")
                {
                    Piece p = new Piece();
                    p.Part = int.Parse(w[1]); p.At = long.Parse(w[2]); p.Size = int.Parse(w[3]); p.Raw = int.Parse(w[4]); p.Packed = w[5] == "1"; p.Hash = w[6];
                    p.Out = Pieces.Count == 0 ? 0 : Pieces[Pieces.Count - 1].Out + Pieces[Pieces.Count - 1].Raw;
                    Download += p.Size; Pieces.Add(p);
                }
            }
            if (Source == null)
            {
                string here = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
                bool all = Parts.Count > 0;
                foreach (string n in Parts) if (!File.Exists(Path.Combine(here, n))) all = false;
                Source = all ? here : Base;
            }
        }

        public static bool Local { get { return !Source.StartsWith("http"); } }
    }

    // ------------------------------------------------------------------ install / uninstall work

    class Installer
    {
        public volatile float Progress;
        public volatile string Status = "";
        public volatile bool Done;
        public volatile string Error;
        public string Target;
        public bool Desktop = true, StartMenu = true;

        public static string DefaultDir()
        {
            return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "Programs", App.Publisher, App.Name);
        }

        public static long RequiredBytes() { return Manifest.Installed; }

        public void Fake(double p) { got = (long)(Manifest.Download * p); Speed = 11.4 * 1048576; }   // for the page pictures

        // ---- fetching

        public volatile bool Cancel;
        public volatile bool Waiting;            // no connection just now, trying again
        long got;                                // bytes fetched or already here
        public long Got { get { return Interlocked.Read(ref got); } }
        public double Speed;                     // bytes a second, smoothed
        int next = -1;
        bool[] have;
        FileStream journal;
        readonly object gate = new object();
        string failed;

        string Part(GameFile f) { return Path.Combine(Target, f.Path.Replace('/', Path.DirectorySeparatorChar)) + ".part"; }
        string JournalPath { get { return Path.Combine(Target, "download.part"); } }

        void Prepare()
        {
            string root = Path.GetFullPath(Target).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            Directory.CreateDirectory(Target);
            have = new bool[Manifest.Pieces.Count];
            string tag = "ashbell " + App.Version + " " + Manifest.Pieces.Count + " " + Manifest.Pieces[0].Hash;
            bool good = false;
            if (File.Exists(JournalPath))
            {
                string[] old = File.ReadAllLines(JournalPath);
                good = old.Length > 0 && old[0] == tag;
                foreach (GameFile f in Manifest.Files) if (!File.Exists(Part(f)) || new FileInfo(Part(f)).Length != f.Size) good = false;
                int n;
                if (good) for (int i = 1; i < old.Length; i++) if (int.TryParse(old[i], out n) && n >= 0 && n < have.Length) have[n] = true;
            }
            if (!good)
            {
                long free = FreeSpace(Target);
                if (free >= 0 && free < Manifest.Installed + (200L << 20)) throw new Exception("There is not enough free space on this drive. The Ash Bell needs " + ((Manifest.Installed + (200L << 20)) / 1073741824.0).ToString("0.0") + " GB. Choose another folder in Options.");
                foreach (GameFile f in Manifest.Files)
                {
                    string p = Path.GetFullPath(Part(f));
                    if (!p.StartsWith(root, StringComparison.OrdinalIgnoreCase)) throw new Exception("Bad file name in the list of files.");
                    Directory.CreateDirectory(Path.GetDirectoryName(p));
                    using (FileStream o = new FileStream(p, FileMode.Create, FileAccess.Write)) o.SetLength(f.Size);
                }
                File.WriteAllText(JournalPath, tag + "\n");
            }
            journal = new FileStream(JournalPath, FileMode.Append, FileAccess.Write, FileShare.Read);
            for (int i = 0; i < have.Length; i++) if (have[i]) got += Manifest.Pieces[i].Size;
        }

        static long FreeSpace(string path)
        {
            try { return new DriveInfo(Path.GetPathRoot(Path.GetFullPath(path))).AvailableFreeSpace; } catch { return -1; }
        }

        Stream OpenAt(string part, long from, long to)
        {
            if (Manifest.Local)
            {
                FileStream f = new FileStream(Path.Combine(Manifest.Source, part), FileMode.Open, FileAccess.Read, FileShare.Read);
                f.Position = from; return f;
            }
            HttpWebRequest q = (HttpWebRequest)WebRequest.Create(Manifest.Source + part);
            q.UserAgent = "TheAshBell-Setup/" + App.Version;
            q.Timeout = 20000; q.ReadWriteTimeout = 20000;
            q.AddRange(from, to);
            HttpWebResponse r = (HttpWebResponse)q.GetResponse();
            if (r.StatusCode != HttpStatusCode.PartialContent) { r.Close(); throw new IOException("The server sent the wrong part of the file."); }
            return r.GetResponseStream();
        }

        void Worker()
        {
            byte[] packed = null, raw = null;
            while (!Cancel && failed == null)
            {
                int i = Interlocked.Increment(ref next);
                if (i >= have.Length) return;
                if (have[i]) continue;
                Piece p = Manifest.Pieces[i];
                if (packed == null || packed.Length < p.Size) packed = new byte[Math.Max(p.Size, 17 << 20)];
                int at = 0, tries = 0;
                while (!Cancel && failed == null)
                {
                    int before = at;
                    try
                    {
                        using (Stream s = OpenAt(Manifest.Parts[p.Part], p.At + at, p.At + p.Size - 1))
                            while (at < p.Size && !Cancel)
                            {
                                int n = s.Read(packed, at, Math.Min(1 << 16, p.Size - at));
                                if (n <= 0) throw new IOException("The connection closed early.");
                                at += n; Interlocked.Add(ref got, n); Waiting = false;
                            }
                        if (Cancel) return;
                        string h;
                        using (SHA256 sha = SHA256.Create()) h = BitConverter.ToString(sha.ComputeHash(packed, 0, p.Size)).Replace("-", "").ToLowerInvariant();
                        if (h != p.Hash) { Interlocked.Add(ref got, -at); at = before = 0; throw new InvalidDataException("A piece of the game arrived damaged."); }
                        if (raw == null || raw.Length < p.Raw) raw = new byte[Math.Max(p.Raw, 16 << 20)];
                        if (p.Packed)
                            using (DeflateStream d = new DeflateStream(new MemoryStream(packed, 0, p.Size), CompressionMode.Decompress))
                                for (int k = 0; k < p.Raw; ) { int n = d.Read(raw, k, p.Raw - k); if (n <= 0) throw new InvalidDataException("A piece of the game arrived damaged."); k += n; }
                        try { Put(p, p.Packed ? raw : packed); }
                        catch (Exception ex) { failed = "The game could not be written to this folder. " + ex.Message; return; }
                        lock (gate) { byte[] b = Encoding.ASCII.GetBytes(i + "\n"); journal.Write(b, 0, b.Length); journal.Flush(); }
                        break;
                    }
                    catch (Exception ex)
                    {
                        if (at > before) tries = 0;          // it did move, so the line is alive
                        WebException w = ex as WebException;
                        HttpWebResponse r = w != null ? w.Response as HttpWebResponse : null;
                        if (r != null && r.StatusCode == HttpStatusCode.NotFound) { failed = "The game files could not be found online. This installer may be too old; please download the newest one."; return; }
                        if (++tries > (App.Testing ? 3 : 40)) { failed = "The download stopped: " + ex.Message + " Everything fetched so far is kept. Try again to carry on."; return; }
                        Waiting = true;
                        for (int k = 0; k < Math.Min(tries * 4, 40) && !Cancel; k++) Thread.Sleep(250);
                    }
                }
            }
        }

        // One piece may hold the end of one file and the start of the next.
        void Put(Piece p, byte[] data)
        {
            long a = p.Out, end = p.Out + p.Raw;
            foreach (GameFile f in Manifest.Files)
            {
                long s = Math.Max(a, f.Start), e = Math.Min(end, f.Start + f.Size);
                if (e <= s) continue;
                using (FileStream o = new FileStream(Part(f), FileMode.Open, FileAccess.Write, FileShare.ReadWrite))
                {
                    o.Position = s - f.Start;
                    o.Write(data, (int)(s - p.Out), (int)(e - s));
                }
            }
        }

        public void RunInstall()
        {
            try
            {
                if (Manifest.Pieces.Count == 0) throw new Exception("This installer is damaged. Please download it again.");
                ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072 | (SecurityProtocolType)12288;
                ServicePointManager.DefaultConnectionLimit = 8;
                ServicePointManager.Expect100Continue = false;
                Prepare();
                Thread[] crew = new Thread[4];
                for (int i = 0; i < crew.Length; i++) { crew[i] = new Thread(Worker); crew[i].IsBackground = true; crew[i].Start(); }
                long last = Got; DateTime then = DateTime.UtcNow;
                while (true)
                {
                    bool busy = false;
                    foreach (Thread w in crew) if (w.IsAlive) busy = true;
                    if (!busy) break;
                    Thread.Sleep(100);
                    Progress = (float)((double)Got / Manifest.Download) * 0.98f;
                    double dt = (DateTime.UtcNow - then).TotalSeconds;
                    if (dt >= 0.5)
                    {
                        double now = Math.Max(0, Got - last) / dt;
                        Speed = Speed <= 0 ? now : Speed * 0.88 + now * 0.12;
                        last = Got; then = DateTime.UtcNow;
                    }
                }
                journal.Close();
                if (failed != null) throw new Exception(failed);
                if (Cancel) { Done = true; return; }
                Status = "Putting everything in place";
                foreach (GameFile f in Manifest.Files)
                {
                    string part = Part(f), real = part.Substring(0, part.Length - 5);
                    try { if (File.Exists(real)) { File.SetAttributes(real, FileAttributes.Normal); File.Delete(real); } File.Move(part, real); }
                    catch (Exception) { throw new Exception("Windows would not let go of " + Path.GetFileName(real) + ". Close The Ash Bell if it is running, then try again."); }
                }
                TryDelete(JournalPath);
                Status = "Writing the uninstaller";
                File.Copy(Assembly.GetExecutingAssembly().Location, Path.Combine(Target, App.UninstallerName), true);
                Status = "Creating shortcuts";
                string game = Path.Combine(Target, App.ExeName);
                if (Desktop) Shortcut(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), App.Name + ".lnk"), game);
                if (StartMenu)
                {
                    string dir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), App.Name);
                    Directory.CreateDirectory(dir);
                    Shortcut(Path.Combine(dir, App.Name + ".lnk"), game);
                    Shortcut(Path.Combine(dir, "Uninstall " + App.Name + ".lnk"), Path.Combine(Target, App.UninstallerName));
                }
                Status = "Registering";
                using (RegistryKey k = Registry.CurrentUser.CreateSubKey(App.RegKey))
                {
                    k.SetValue("DisplayName", App.Name);
                    k.SetValue("DisplayVersion", App.Version);
                    k.SetValue("Publisher", App.Publisher);
                    k.SetValue("DisplayIcon", game);
                    k.SetValue("InstallLocation", Target);
                    k.SetValue("UninstallString", "\"" + Path.Combine(Target, App.UninstallerName) + "\"");
                    k.SetValue("URLInfoAbout", "https://blind-dragon-studios.itch.io/the-ash-bell");
                    k.SetValue("NoModify", 1, RegistryValueKind.DWord);
                    k.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                    k.SetValue("EstimatedSize", (int)(DirSize(Target) / 1024), RegistryValueKind.DWord);
                }
                Progress = 1f;
            }
            catch (Exception ex) { Error = ex.Message; }
            finally { if (journal != null) journal.Close(); }
            Done = true;
        }

        public void RunUninstall()
        {
            try
            {
                Status = "Removing shortcuts";
                if (!App.Testing) TryDelete(Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), App.Name + ".lnk"));
                string menu = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), App.Name);
                try { if (!App.Testing && Directory.Exists(menu)) Directory.Delete(menu, true); } catch { }
                Progress = 0.1f;
                if (Target != null && Directory.Exists(Target) && File.Exists(Path.Combine(Target, App.ExeName)))
                {
                    string[] files = Directory.GetFiles(Target, "*", SearchOption.AllDirectories);
                    for (int i = 0; i < files.Length; i++)
                    {
                        Status = Path.GetFileName(files[i]);
                        TryDelete(files[i]);
                        Progress = 0.1f + 0.85f * (i + 1) / Math.Max(1, files.Length);
                    }
                    try { Directory.Delete(Target, true); } catch { }
                    // Remove the empty publisher folder too.
                    try { string parent = Path.GetDirectoryName(Target); if (Directory.GetFileSystemEntries(parent).Length == 0) Directory.Delete(parent); } catch { }
                }
                Registry.CurrentUser.DeleteSubKeyTree(App.RegKey, false);
                Progress = 1f;
            }
            catch (Exception ex) { Error = ex.Message; }
            Done = true;
        }

        static void TryDelete(string f) { try { if (File.Exists(f)) { File.SetAttributes(f, FileAttributes.Normal); File.Delete(f); } } catch { } }

        static long DirSize(string d)
        {
            long s = 0;
            foreach (string f in Directory.GetFiles(d, "*", SearchOption.AllDirectories)) s += new FileInfo(f).Length;
            return s;
        }

        static void Shortcut(string lnk, string target)
        {
            Type t = Type.GetTypeFromProgID("WScript.Shell");
            object shell = Activator.CreateInstance(t);
            object sc = t.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { lnk });
            Type st = sc.GetType();
            st.InvokeMember("TargetPath", BindingFlags.SetProperty, null, sc, new object[] { target });
            st.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, sc, new object[] { Path.GetDirectoryName(target) });
            st.InvokeMember("IconLocation", BindingFlags.SetProperty, null, sc, new object[] { target + ",0" });
            st.InvokeMember("Description", BindingFlags.SetProperty, null, sc, new object[] { App.Name });
            st.InvokeMember("Save", BindingFlags.InvokeMethod, null, sc, null);
            Marshal.FinalReleaseComObject(sc);
            Marshal.FinalReleaseComObject(shell);
        }
    }

    // ------------------------------------------------------------------ music

    static class Music
    {
        [DllImport("winmm.dll", CharSet = CharSet.Unicode)]
        static extern int mciSendString(string cmd, StringBuilder ret, int len, IntPtr cb);
        static string file;
        public static bool Muted;

        public static void Start()
        {
            try
            {
                byte[] b = App.ReadResourceBytes("theme.mp3");
                if (b == null) return;
                file = Path.Combine(Path.GetTempPath(), "ashbell_setup_theme.mp3");
                File.WriteAllBytes(file, b);
                mciSendString("open \"" + file + "\" type mpegvideo alias ashtheme", null, 0, IntPtr.Zero);
                mciSendString("setaudio ashtheme volume to 260", null, 0, IntPtr.Zero);
                mciSendString("play ashtheme repeat", null, 0, IntPtr.Zero);
            }
            catch { }
        }

        public static void SetMuted(bool m)
        {
            Muted = m;
            mciSendString("setaudio ashtheme volume to " + (m ? "0" : "260"), null, 0, IntPtr.Zero);
        }

        public static void Stop()
        {
            try { mciSendString("close ashtheme", null, 0, IntPtr.Zero); if (file != null) File.Delete(file); } catch { }
        }
    }

    // ------------------------------------------------------------------ the window

    class Ember { public float X, Y, VX, VY, Life, Max, Size; }

    class Hit
    {
        public RectangleF R; public Action OnClick; public string Id;
        public Hit(string id, RectangleF r, Action a) { Id = id; R = r; OnClick = a; }
    }

    class SetupForm : Form
    {
        const int W = 1040, H = 600;     // logical size; scaled by DPI
        enum Page { Welcome, Options, Working, Finished, Failed, ConfirmUninstall }
        Page page;
        readonly bool uninstall;
        Installer job = new Installer();
        float scale = 1f;
        PrivateFontCollection fonts = new PrivateFontCollection();
        FontFamily cinzel, barlow, barlowCond;
        Image hero, logo, icon;
        List<Image> slides = new List<Image>();
        string[] slideText = {
            "Chapter I  ·  Dust in Red Hollow",
            "Chapter II  ·  The Red Vein",
            "Chapter III  ·  Lights in Red Hollow",
            "Chapter IV  ·  Cinder Rest",
            "Chapter V  ·  The Choir",
            "Chapter VI  ·  Sandoval's Confession",
            "Chapter VII  ·  Number Nine",
            "Chapter VIII  ·  The Foundry",
            "Chapter IX  ·  Saltwell",
            "Chapter X  ·  The Great Bell" };
        string[] lore = {
            "Six chambers. One bell. Keep your lantern lit.",
            "The Colt is yours. Upgrade it at Wren's bench with cinder-silver.",
            "Listen for three knocks. Mara always answers.",
            "The desert spirits trade stories for silence. Stand still and listen.",
            "Wren's arc lamps burn the dead. The living only squint.",
            "Pistol-whip a swing aside with Q, then empty the cylinder.",
            "Every grave in Red Hollow is in tune." };
        List<Ember> embers = new List<Ember>();
        Random rng = new Random();
        System.Windows.Forms.Timer tick = new System.Windows.Forms.Timer();
        float t;
        List<Hit> hits = new List<Hit>();
        string hover;
        Point dragFrom; bool dragging;
        long required;

        public SetupForm(bool uninstall, string uninstallDir)
        {
            this.uninstall = uninstall;
            Text = uninstall ? "Uninstall The Ash Bell" : "The Ash Bell Setup";
            FormBorderStyle = FormBorderStyle.None;
            StartPosition = FormStartPosition.CenterScreen;
            DoubleBuffered = true;
            SetStyle(ControlStyles.AllPaintingInWmPaint | ControlStyles.OptimizedDoubleBuffer | ControlStyles.UserPaint, true);
            using (Graphics g = CreateGraphics()) scale = g.DpiX / 96f;
            ClientSize = new Size((int)(W * scale), (int)(H * scale));
            BackColor = Color.FromArgb(10, 8, 7);
            try { Icon = new Icon(App.Res("icon.ico")); } catch { }
            LoadFont("Cinzel.ttf"); LoadFont("Barlow-Regular.ttf"); LoadFont("BarlowCondensed-SemiBold.ttf");
            foreach (FontFamily f in fonts.Families)
            {
                if (f.Name.StartsWith("Cinzel")) cinzel = f;
                else if (f.Name.Contains("Condensed")) barlowCond = f;
                else if (f.Name.StartsWith("Barlow")) barlow = f;
            }
            if (cinzel == null) cinzel = FontFamily.GenericSerif;
            if (barlow == null) barlow = FontFamily.GenericSansSerif;
            if (barlowCond == null) barlowCond = barlow;
            hero = App.ResImage("hero.jpg");
            logo = App.ResImage("logo.png");
            icon = App.ResImage("icon.png");
            job.Target = uninstall ? uninstallDir : Installer.DefaultDir();
            page = uninstall ? Page.ConfirmUninstall : Page.Welcome;
            required = Installer.RequiredBytes();
            for (int i = 0; i < 60; i++) embers.Add(NewEmber(true));
            tick.Interval = 33;
            tick.Tick += delegate { Step(0.033f); Invalidate(); };
            tick.Start();
            // The window comes first; the pictures and the music follow it.
            Shown += delegate { ThreadPool.QueueUserWorkItem(delegate { LoadSlides(); }); BeginInvoke((MethodInvoker)Music.Start); };
            FormClosing += delegate (object s, FormClosingEventArgs e) { if (page == Page.Working && !uninstall) job.Cancel = true; };
            FormClosed += delegate { Music.Stop(); };
            MouseDown += OnDown; MouseMove += OnMove; MouseUp += delegate { dragging = false; };
            KeyPreview = true;
            KeyDown += delegate (object s, KeyEventArgs e) { if (e.KeyCode == Keys.Escape && !(page == Page.Working && uninstall)) Close(); };
        }

        void LoadSlides()
        {
            List<Image> l = new List<Image>();
            for (int i = 1; i <= 10; i++) { Image s = App.ResImage("chapter_" + i + ".jpg"); if (s != null) l.Add(s); }
            slides = l;
        }

        void LoadFont(string res)
        {
            byte[] b = App.ReadResourceBytes(res);
            if (b == null) return;
            IntPtr p = Marshal.AllocCoTaskMem(b.Length);
            Marshal.Copy(b, 0, p, b.Length);
            fonts.AddMemoryFont(p, b.Length);
        }

        Ember NewEmber(bool anywhere)
        {
            Ember e = new Ember();
            e.X = (float)rng.NextDouble() * W;
            e.Y = anywhere ? (float)rng.NextDouble() * H : H + 10;
            e.VX = (float)(rng.NextDouble() - 0.5) * 14f;
            e.VY = -12f - (float)rng.NextDouble() * 30f;
            e.Max = 4f + (float)rng.NextDouble() * 6f;
            e.Life = anywhere ? (float)rng.NextDouble() * e.Max : 0f;
            e.Size = 1.2f + (float)rng.NextDouble() * 2.2f;
            return e;
        }

        void Step(float dt)
        {
            t += dt;
            for (int i = 0; i < embers.Count; i++)
            {
                Ember e = embers[i];
                e.Life += dt;
                e.X += (e.VX + (float)Math.Sin(t * 0.7 + i) * 8f) * dt;
                e.Y += e.VY * dt;
                if (e.Life > e.Max || e.Y < -10) embers[i] = NewEmber(false);
            }
            if (page == Page.Working && job.Done)
            {
                page = job.Error != null ? Page.Failed : Page.Finished;
            }
        }

        // ---------------------------------------------------------------- input

        PointF Logical(Point p) { return new PointF(p.X / scale, p.Y / scale); }

        void OnDown(object s, MouseEventArgs e)
        {
            PointF p = Logical(e.Location);
            foreach (Hit h in hits)
                if (h.R.Contains(p)) { h.OnClick(); Invalidate(); return; }
            if (p.Y < 44) { dragging = true; dragFrom = e.Location; }
        }

        void OnMove(object s, MouseEventArgs e)
        {
            if (dragging) { Location = new Point(Location.X + e.X - dragFrom.X, Location.Y + e.Y - dragFrom.Y); return; }
            PointF p = Logical(e.Location);
            string over = null;
            foreach (Hit h in hits) if (h.R.Contains(p)) over = h.Id;
            if (over != hover) { hover = over; Cursor = over != null ? Cursors.Hand : Cursors.Default; }
        }

        // ---------------------------------------------------------------- actions

        void BeginInstall()
        {
            Installer j = new Installer(); j.Target = job.Target; j.Desktop = job.Desktop; j.StartMenu = job.StartMenu; job = j;
            page = Page.Working;
            Thread th = new Thread(job.RunInstall); th.IsBackground = true; th.Start();
        }

        void BeginUninstall()
        {
            page = Page.Working;
            Thread th = new Thread(job.RunUninstall); th.IsBackground = true; th.Start();
        }

        void Browse()
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog())
            {
                d.Description = "Choose where to install The Ash Bell";
                d.SelectedPath = Directory.Exists(job.Target) ? job.Target : Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData);
                if (d.ShowDialog(this) == DialogResult.OK)
                {
                    string p = d.SelectedPath;
                    if (!p.EndsWith(App.Name, StringComparison.OrdinalIgnoreCase)) p = Path.Combine(p, App.Name);
                    job.Target = p;
                }
            }
        }

        void Play()
        {
            try { Process.Start(new ProcessStartInfo(Path.Combine(job.Target, App.ExeName)) { WorkingDirectory = job.Target }); } catch { }
            Close();
        }

        // ---------------------------------------------------------------- painting

        static readonly Color Ink = Color.FromArgb(10, 8, 7);
        static readonly Color Bone = Color.FromArgb(236, 226, 206);
        static readonly Color Dim = Color.FromArgb(168, 154, 134);
        static readonly Color Ember1 = Color.FromArgb(255, 150, 62);
        static readonly Color Ember2 = Color.FromArgb(196, 58, 26);
        static readonly Color Brass = Color.FromArgb(214, 168, 96);

        public static void Shots(string dir)
        {
            Directory.CreateDirectory(dir);
            foreach (bool un in new[] { false, true })
            {
                SetupForm f = new SetupForm(un, un ? @"C:\Users\Player\AppData\Local\Programs\Blind Dragon Studios\The Ash Bell" : null);
                f.LoadSlides();
                f.job.Target = @"C:\Users\Player\AppData\Local\Programs\Blind Dragon Studios\The Ash Bell";
                f.tick.Stop();
                Music.Stop();
                f.required = Installer.RequiredBytes();
                f.scale = 1f;
                Page[] pages = un ? new[] { Page.ConfirmUninstall, Page.Working, Page.Finished } : new[] { Page.Welcome, Page.Options, Page.Working, Page.Finished };
                foreach (Page p in pages)
                {
                    f.page = p;
                    f.job.Progress = 0.62f;
                    f.job.Status = un ? "TheAshBell.pck" : ""; f.job.Fake(0.62);
                    for (int k = 0; k < 90; k++) f.Step(0.033f);
                    f.t = p == Page.Working ? 15.5f : 3f;
                    using (Bitmap b = new Bitmap(W, H))
                    {
                        using (Graphics g = Graphics.FromImage(b)) f.PaintAll(g);
                        b.Save(Path.Combine(dir, (un ? "un_" : "") + p.ToString().ToLower() + ".png"), ImageFormat.Png);
                    }
                }
                f.Dispose();
            }
        }

        protected override void OnPaint(PaintEventArgs pe) { PaintAll(pe.Graphics); }

        void PaintAll(Graphics g)
        {
            g.SmoothingMode = SmoothingMode.AntiAlias;
            g.TextRenderingHint = TextRenderingHint.AntiAliasGridFit;
            g.InterpolationMode = InterpolationMode.HighQualityBicubic;
            g.ScaleTransform(scale, scale);
            hits.Clear();

            DrawBackdrop(g);
            DrawEmbers(g);
            DrawTitleBar(g);
            switch (page)
            {
                case Page.Welcome: DrawWelcome(g); break;
                case Page.Options: DrawOptions(g); break;
                case Page.Working: DrawWorking(g); break;
                case Page.Finished: DrawFinished(g); break;
                case Page.Failed: DrawFailed(g); break;
                case Page.ConfirmUninstall: DrawConfirm(g); break;
            }
            // Thin brass frame round the whole window.
            using (Pen p = new Pen(Color.FromArgb(90, Brass), 1f)) g.DrawRectangle(p, 0.5f, 0.5f, W - 1, H - 1);
        }

        void DrawBackdrop(Graphics g)
        {
            Image bg = hero;
            if (page == Page.Working && slides.Count > 0 && !uninstall)
            {
                // Slow cross-fading chapter slideshow with a gentle push-in.
                float per = 7f;
                int i = (int)(t / per) % slides.Count;
                float f = (t % per) / per;
                DrawKenBurns(g, slides[i], f, 1f);
                if (f > 0.85f) DrawKenBurns(g, slides[(i + 1) % slides.Count], 0f, (f - 0.85f) / 0.15f);
            }
            else if (bg != null) DrawKenBurns(g, bg, (t % 40f) / 40f, 1f);
            // Darken from the left where the text sits, and from the bottom.
            using (LinearGradientBrush lg = new LinearGradientBrush(new RectangleF(0, 0, W, H), Color.FromArgb(235, Ink), Color.FromArgb(30, Ink), 0f))
            {
                ColorBlend cb = new ColorBlend();
                cb.Colors = new[] { Color.FromArgb(240, Ink), Color.FromArgb(190, Ink), Color.FromArgb(40, Ink), Color.FromArgb(70, Ink) };
                cb.Positions = new[] { 0f, 0.38f, 0.75f, 1f };
                lg.InterpolationColors = cb;
                g.FillRectangle(lg, 0, 0, W, H);
            }
            using (LinearGradientBrush lg = new LinearGradientBrush(new RectangleF(0, H * 0.55f, W, H * 0.45f + 1), Color.FromArgb(0, Ink), Color.FromArgb(230, Ink), 90f)) { lg.WrapMode = WrapMode.TileFlipXY;
                g.FillRectangle(lg, 0, H * 0.55f + 1, W, H * 0.45f + 1); }
        }

        void DrawKenBurns(Graphics g, Image img, float f, float alpha)
        {
            float zoom = 1.04f + 0.06f * f;
            float iw = W * zoom, ih = iw * img.Height / img.Width;
            if (ih < H * zoom) { ih = H * zoom; iw = ih * img.Width / img.Height; }
            float x = (W - iw) / 2f - 18f * f, y = (H - ih) / 2f;
            if (alpha >= 0.999f) { g.DrawImage(img, x, y, iw, ih); return; }
            using (ImageAttributes ia = new ImageAttributes())
            {
                ColorMatrix cm = new ColorMatrix(); cm.Matrix33 = alpha;
                ia.SetColorMatrix(cm);
                g.DrawImage(img, new Rectangle((int)x, (int)y, (int)iw, (int)ih), 0, 0, img.Width, img.Height, GraphicsUnit.Pixel, ia);
            }
        }

        void DrawEmbers(Graphics g)
        {
            foreach (Ember e in embers)
            {
                float k = e.Life / e.Max;
                int a = (int)(220 * Math.Sin(Math.PI * Math.Min(1f, k)));
                if (a <= 0) continue;
                using (SolidBrush b = new SolidBrush(Color.FromArgb(Math.Max(0, a / 4), Ember2)))
                    g.FillEllipse(b, e.X - e.Size * 2.5f, e.Y - e.Size * 2.5f, e.Size * 5f, e.Size * 5f);
                using (SolidBrush b = new SolidBrush(Color.FromArgb(a, Ember1)))
                    g.FillEllipse(b, e.X - e.Size / 2f, e.Y - e.Size / 2f, e.Size, e.Size);
            }
        }

        void DrawTitleBar(Graphics g)
        {
            if (icon != null) g.DrawImage(icon, 16, 12, 20, 20);
            Txt(g, (uninstall ? "UNINSTALL  ·  " : "SETUP  ·  ") + "THE ASH BELL  " + App.Version, barlowCond, 9.5f, FontStyle.Regular, Dim, 44, 14, 2.5f);
            // Mute, minimise and close, drawn as glyphs.
            RectangleF mute = new RectangleF(W - 132, 6, 40, 32);
            RectangleF min = new RectangleF(W - 88, 6, 40, 32);
            RectangleF cls = new RectangleF(W - 46, 6, 40, 32);
            if (hover == "mute") Fill(g, mute, Color.FromArgb(40, Bone));
            if (hover == "min") Fill(g, min, Color.FromArgb(40, Bone));
            if (hover == "close") Fill(g, cls, Color.FromArgb(160, Ember2));
            using (Pen p = new Pen(Bone, 1.4f))
            {
                // Speaker glyph
                float cx = mute.X + 14, cy = mute.Y + 16;
                g.DrawPolygon(p, new[] { new PointF(cx, cy - 3), new PointF(cx + 4, cy - 3), new PointF(cx + 9, cy - 7), new PointF(cx + 9, cy + 7), new PointF(cx + 4, cy + 3), new PointF(cx, cy + 3) });
                if (Music.Muted) { g.DrawLine(p, cx + 12, cy - 4, cx + 18, cy + 4); g.DrawLine(p, cx + 18, cy - 4, cx + 12, cy + 4); }
                else { g.DrawArc(p, cx + 8, cy - 5, 7, 10, -60, 120); g.DrawArc(p, cx + 8, cy - 8, 12, 16, -60, 120); }
                g.DrawLine(p, min.X + 14, min.Y + 17, min.X + 26, min.Y + 17);
                g.DrawLine(p, cls.X + 14, cls.Y + 10, cls.X + 26, cls.Y + 22);
                g.DrawLine(p, cls.X + 26, cls.Y + 10, cls.X + 14, cls.Y + 22);
            }
            hits.Add(new Hit("mute", mute, delegate { Music.SetMuted(!Music.Muted); }));
            hits.Add(new Hit("min", min, delegate { WindowState = FormWindowState.Minimized; }));
            hits.Add(new Hit("close", cls, delegate { if (page != Page.Working || !uninstall) Close(); }));
        }

        void DrawLogo(Graphics g, float x, float y, float w)
        {
            if (logo == null) return;
            float h = w * logo.Height / logo.Width;
            g.DrawImage(logo, x, y, w, h);
        }

        void DrawWelcome(Graphics g)
        {
            DrawLogo(g, 56, 70, 360);
            float y = 300;
            Txt(g, "RED HOLLOW, 1891", barlowCond, 11f, FontStyle.Regular, Brass, 60, y, 4f);
            Wrap(g, "The chapel bell rang from beneath the earth, and the dead came back into the street. Ten chapters of an occult western, one revolver, and one bell under all the others.", barlow, 12f, Bone, new RectangleF(60, y + 26, 400, 80));
            string where = Shorten(job.Target, 52);
            Txt(g, "Installs to  " + where, barlow, 9.5f, FontStyle.Regular, Dim, 60, y + 118, 0f);
            Txt(g, (Manifest.Local ? "" : "Downloads " + Gb(Manifest.Download) + "  ·  ") + "Needs " + Gb(required) + " of space  ·  " + Gb(FreeSpace(job.Target)) + " free", barlow, 9.5f, FontStyle.Regular, Dim, 60, y + 138, 0f);
            Button(g, "install", "INSTALL", new RectangleF(60, 488, 220, 56), true, BeginInstall);
            Button(g, "opts", "OPTIONS", new RectangleF(296, 488, 150, 56), false, delegate { page = Page.Options; });
        }

        void DrawOptions(Graphics g)
        {
            DrawLogo(g, 56, 60, 230);
            Txt(g, "INSTALL OPTIONS", cinzel, 22f, FontStyle.Regular, Bone, 60, 220, 1.5f);
            Txt(g, "FOLDER", barlowCond, 10f, FontStyle.Regular, Brass, 60, 274, 3f);
            RectangleF box = new RectangleF(60, 296, 420, 40);
            Fill(g, box, Color.FromArgb(150, 20, 16, 14));
            using (Pen p = new Pen(Color.FromArgb(120, Brass), 1f)) g.DrawRectangle(p, box.X, box.Y, box.Width, box.Height);
            Txt(g, Shorten(job.Target, 50), barlow, 10f, FontStyle.Regular, Bone, box.X + 12, box.Y + 11, 0f);
            Button(g, "browse", "CHANGE", new RectangleF(490, 296, 110, 40), false, Browse);
            Toggle(g, "desk", "Create a desktop shortcut", job.Desktop, 60, 360, delegate { job.Desktop = !job.Desktop; });
            Toggle(g, "menu", "Add to the Start menu", job.StartMenu, 60, 396, delegate { job.StartMenu = !job.StartMenu; });
            Txt(g, "Needs " + Gb(required) + "  ·  " + Gb(FreeSpace(job.Target)) + " free on that drive  ·  No administrator rights needed", barlow, 9.5f, FontStyle.Regular, Dim, 60, 440, 0f);
            Button(g, "install", "INSTALL", new RectangleF(60, 488, 220, 56), true, BeginInstall);
            Button(g, "back", "BACK", new RectangleF(296, 488, 150, 56), false, delegate { page = Page.Welcome; });
        }

        void DrawWorking(Graphics g)
        {
            DrawLogo(g, 56, 60, 250);
            float p = job.Progress;
            if (!uninstall)
            {
                int i = slides.Count > 0 ? (int)(t / 7f) % slides.Count : 0;
                Txt(g, slideText[i % slideText.Length].ToUpper(), barlowCond, 11f, FontStyle.Regular, Brass, 60, 352, 3.5f);
                int li = (int)(t / 7f) % lore.Length;
                Wrap(g, lore[li], cinzel, 15f, Bone, new RectangleF(60, 378, 520, 60));
            }
            else Txt(g, "REMOVING THE ASH BELL", cinzel, 20f, FontStyle.Regular, Bone, 60, 370, 1.5f);
            ProgressBar(g, new RectangleF(60, 470, W - 120, 10), p);
            Txt(g, ((int)(p * 100)).ToString() + "%", barlowCond, 13f, FontStyle.Regular, Bone, 60, 490, 1f);
            string line = job.Status ?? "";
            if (!uninstall && line == "")
            {
                line = Gb(job.Got) + " of " + Gb(Manifest.Download);
                if (job.Waiting) line += "  ·  Waiting for the connection, it will carry on by itself";
                else if (job.Speed > 1000)
                {
                    double left = (Manifest.Download - job.Got) / job.Speed;
                    line += "  ·  " + (job.Speed / 1048576.0).ToString("0.0") + " MB/s  ·  " + (left < 60 ? "less than a minute left" : left < 5400 ? "about " + Math.Ceiling(left / 60).ToString("0") + " min left" : "about " + (left / 3600).ToString("0.0") + " hours left");
                }
            }
            Txt(g, Shorten(line, 100), barlow, 9.5f, FontStyle.Regular, Dim, 118, 494, 0f);
            if (!uninstall) Txt(g, "You can close this window and carry on later. Nothing is lost.", barlow, 9.5f, FontStyle.Regular, Dim, 60, 524, 0f);
        }

        void DrawFinished(Graphics g)
        {
            DrawLogo(g, 56, 70, 360);
            if (uninstall)
            {
                Txt(g, "THE BELL IS SILENT", cinzel, 24f, FontStyle.Regular, Bone, 60, 310, 1.5f);
                Wrap(g, "The Ash Bell has been removed from this computer. Your saves in AppData were left in place, in case you ride back to Red Hollow.", barlow, 12f, Dim, new RectangleF(60, 352, 440, 70));
                Button(g, "close2", "CLOSE", new RectangleF(60, 488, 200, 56), true, Close);
                return;
            }
            Txt(g, "RED HOLLOW IS WAITING", cinzel, 24f, FontStyle.Regular, Bone, 60, 310, 1.5f);
            Wrap(g, "The Ash Bell " + App.Version + " is installed. Keep your lantern lit.", barlow, 12f, Dim, new RectangleF(60, 352, 440, 50));
            Button(g, "play", "PLAY NOW", new RectangleF(60, 488, 240, 56), true, Play);
            Button(g, "close2", "CLOSE", new RectangleF(316, 488, 150, 56), false, Close);
        }

        void DrawFailed(Graphics g)
        {
            DrawLogo(g, 56, 70, 300);
            Txt(g, "SOMETHING WENT WRONG", cinzel, 22f, FontStyle.Regular, Bone, 60, 300, 1.5f);
            Wrap(g, job.Error ?? "", barlow, 11f, Dim, new RectangleF(60, 342, 520, 90));
            Button(g, "again", "TRY AGAIN", new RectangleF(60, 488, 220, 56), true, delegate { if (uninstall) BeginUninstall(); else BeginInstall(); });
            Button(g, "close2", "CLOSE", new RectangleF(296, 488, 150, 56), false, Close);
        }

        void DrawConfirm(Graphics g)
        {
            DrawLogo(g, 56, 70, 360);
            Txt(g, "LEAVE RED HOLLOW?", cinzel, 24f, FontStyle.Regular, Bone, 60, 310, 1.5f);
            Wrap(g, "This removes The Ash Bell from " + Shorten(job.Target ?? "", 60) + " along with its shortcuts. Your saves stay where they are.", barlow, 12f, Dim, new RectangleF(60, 352, 460, 70));
            Button(g, "uninstall", "UNINSTALL", new RectangleF(60, 488, 220, 56), true, BeginUninstall);
            Button(g, "cancel", "CANCEL", new RectangleF(296, 488, 150, 56), false, Close);
        }

        // ---------------------------------------------------------------- widgets

        void Button(Graphics g, string id, string label, RectangleF r, bool primary, Action a)
        {
            bool over = hover == id;
            if (primary)
            {
                float pulse = 0.5f + 0.5f * (float)Math.Sin(t * 2.2f);
                // Glow behind the button.
                for (int k = 3; k >= 1; k--)
                    using (SolidBrush gb = new SolidBrush(Color.FromArgb((int)((over ? 34 : 18) + 10 * pulse) / k, Ember1)))
                        g.FillRectangle(gb, r.X - k * 4, r.Y - k * 4, r.Width + k * 8, r.Height + k * 8);
                using (LinearGradientBrush lg = new LinearGradientBrush(r, over ? Color.FromArgb(255, 176, 84) : Ember1, over ? Color.FromArgb(214, 72, 30) : Ember2, 90f))
                    g.FillRectangle(lg, r);
                using (Pen p = new Pen(Color.FromArgb(200, 255, 220, 160), 1f)) g.DrawRectangle(p, r.X, r.Y, r.Width, r.Height);
                CenterText(g, label, barlowCond, 15f, Color.FromArgb(24, 10, 6), r, 4f);
            }
            else
            {
                Fill(g, r, Color.FromArgb(over ? 90 : 50, 30, 24, 20));
                using (Pen p = new Pen(Color.FromArgb(over ? 230 : 140, Brass), 1f)) g.DrawRectangle(p, r.X, r.Y, r.Width, r.Height);
                CenterText(g, label, barlowCond, 13f, over ? Bone : Dim, r, 3.5f);
            }
            hits.Add(new Hit(id, r, a));
        }

        void Toggle(Graphics g, string id, string label, bool on, float x, float y, Action a)
        {
            RectangleF box = new RectangleF(x, y, 22, 22);
            Fill(g, box, Color.FromArgb(140, 20, 16, 14));
            using (Pen p = new Pen(Color.FromArgb(hover == id ? 240 : 150, Brass), 1f)) g.DrawRectangle(p, box.X, box.Y, box.Width, box.Height);
            if (on) using (SolidBrush b = new SolidBrush(Ember1)) g.FillRectangle(b, box.X + 5, box.Y + 5, 12, 12);
            Txt(g, label, barlow, 11f, FontStyle.Regular, Bone, x + 34, y + 1, 0f);
            hits.Add(new Hit(id, new RectangleF(x, y - 4, 360, 30), a));
        }

        void ProgressBar(Graphics g, RectangleF r, float p)
        {
            Fill(g, r, Color.FromArgb(160, 30, 24, 20));
            using (Pen pen = new Pen(Color.FromArgb(110, Brass), 1f)) g.DrawRectangle(pen, r.X, r.Y, r.Width, r.Height);
            float w = Math.Max(0f, Math.Min(1f, p)) * r.Width;
            if (w < 1) return;
            RectangleF f = new RectangleF(r.X, r.Y, w, r.Height);
            using (LinearGradientBrush lg = new LinearGradientBrush(new RectangleF(r.X, r.Y, r.Width, r.Height), Ember2, Ember1, 0f)) g.FillRectangle(lg, f);
            // A moving shimmer and a hot leading edge.
            float sx = r.X + ((t * 180f) % (w + 120f)) - 120f;
            using (LinearGradientBrush sh = new LinearGradientBrush(new RectangleF(sx, r.Y, 120, r.Height), Color.FromArgb(0, 255, 240, 200), Color.FromArgb(0, 255, 240, 200), 0f))
            {
                ColorBlend cb = new ColorBlend();
                cb.Colors = new[] { Color.FromArgb(0, 255, 240, 200), Color.FromArgb(110, 255, 240, 200), Color.FromArgb(0, 255, 240, 200) };
                cb.Positions = new[] { 0f, 0.5f, 1f };
                sh.InterpolationColors = cb;
                Region old = g.Clip; g.SetClip(f); g.FillRectangle(sh, sx, r.Y, 120, r.Height); g.Clip = old;
            }
            for (int k = 3; k >= 1; k--)
                using (SolidBrush b = new SolidBrush(Color.FromArgb(50 / k, Ember1)))
                    g.FillEllipse(b, r.X + w - 8 * k, r.Y + r.Height / 2 - 8 * k, 16 * k, 16 * k);
        }

        void Fill(Graphics g, RectangleF r, Color c) { using (SolidBrush b = new SolidBrush(c)) g.FillRectangle(b, r); }

        Font F(FontFamily fam, float size, FontStyle st)
        {
            FontStyle use = fam.IsStyleAvailable(st) ? st : FontStyle.Regular;
            return new Font(fam, size, use, GraphicsUnit.Point);
        }

        void Txt(Graphics g, string s, FontFamily fam, float size, FontStyle st, Color c, float x, float y, float tracking)
        {
            using (Font f = F(fam, size, st))
            using (SolidBrush b = new SolidBrush(c))
            {
                if (tracking <= 0f) { g.DrawString(s, f, b, x, y, StringFormat.GenericTypographic); return; }
                float cx = x;
                foreach (char ch in s)
                {
                    string cs = ch.ToString();
                    g.DrawString(cs, f, b, cx, y, StringFormat.GenericTypographic);
                    float w = ch == ' ' ? size * 0.32f : g.MeasureString(cs, f, PointF.Empty, StringFormat.GenericTypographic).Width;
                    cx += w + tracking;
                }
            }
        }

        float Measure(Graphics g, string s, FontFamily fam, float size, float tracking)
        {
            using (Font f = F(fam, size, FontStyle.Regular))
            {
                float w = 0;
                foreach (char ch in s)
                    w += (ch == ' ' ? size * 0.32f : g.MeasureString(ch.ToString(), f, PointF.Empty, StringFormat.GenericTypographic).Width) + tracking;
                return w - tracking;
            }
        }

        void CenterText(Graphics g, string s, FontFamily fam, float size, Color c, RectangleF r, float tracking)
        {
            float w = Measure(g, s, fam, size, tracking);
            float h = size * 1.33f;
            Txt(g, s, fam, size, FontStyle.Regular, c, r.X + (r.Width - w) / 2f, r.Y + (r.Height - h) / 2f + 1f, tracking);
        }

        void Wrap(Graphics g, string s, FontFamily fam, float size, Color c, RectangleF r)
        {
            using (Font f = F(fam, size, FontStyle.Regular))
            using (SolidBrush b = new SolidBrush(c))
            using (StringFormat sf = new StringFormat(StringFormat.GenericTypographic))
            {
                sf.Trimming = StringTrimming.EllipsisWord;
                g.DrawString(s, f, b, r, sf);
            }
        }

        static string Shorten(string s, int n)
        {
            if (s == null || s.Length <= n) return s;
            return s.Substring(0, 12) + "…" + s.Substring(s.Length - (n - 13));
        }

        static string Gb(long b)
        {
            if (b <= 0) return "—";
            return (b / 1073741824.0).ToString("0.0") + " GB";
        }

        static long FreeSpace(string path)
        {
            try { return new DriveInfo(Path.GetPathRoot(Path.GetFullPath(path))).AvailableFreeSpace; } catch { return 0; }
        }
    }
}
