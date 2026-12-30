// 실행기의 화면. 모든 것을 직접 그린다: 왼쪽에 판의 목록, 가운데에 바뀐 점, 아래에 시작 단추
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Drawing.Text;
using System.IO;
using System.Linq;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows.Forms;

[assembly: AssemblyTitle("AKASHA : 먼 빛의 항로 실행기")]
[assembly: AssemblyProduct("AKASHA : 먼 빛의 항로")]
[assembly: AssemblyDescription("새 판을 받아 게임을 켭니다")]

class Window : Form
{
    const int W = 1040, H = 640;
    static readonly Color GOLD = Color.FromArgb(233, 199, 125), TEXT = Color.FromArgb(238, 241, 255), DIM = Color.FromArgb(158, 168, 205), NIGHT = Color.FromArgb(10, 14, 38);
    readonly Core _core; readonly float _dpi; readonly Bitmap _back;
    readonly Font _title, _head, _body, _small, _big;
    readonly List<KeyValuePair<RectangleF, Action>> _spots = new List<KeyValuePair<RectangleF, Action>>();
    readonly System.Windows.Forms.Timer _clock = new System.Windows.Forms.Timer();
    int _shown, _hover = -1, _focus = -1; float _scroll, _tall, _view = 1;
    string _status = "새 판이 있는지 확인하는 중", _wrong = "", _note = ""; double _done = -1; bool _busy = true, _stop, _selfOld;
    Point _grab; bool _dragging;

    [DllImport("user32.dll")] static extern bool SetProcessDPIAware();

    public Window(Core core, float dpi)
    {
        _core = core; _dpi = dpi;
        Text = "AKASHA : 먼 빛의 항로"; FormBorderStyle = FormBorderStyle.None; StartPosition = FormStartPosition.CenterScreen;
        ClientSize = new Size((int)(W * dpi), (int)(H * dpi)); DoubleBuffered = true; BackColor = NIGHT; KeyPreview = true;
        string face = new InstalledFontCollection().Families.Any(f => f.Name == "맑은 고딕" || f.Name == "Malgun Gothic") ? "Malgun Gothic" : "Segoe UI";
        _title = new Font(face, 38, FontStyle.Bold, GraphicsUnit.Pixel); _big = new Font(face, 24, FontStyle.Bold, GraphicsUnit.Pixel); _head = new Font(face, 19, FontStyle.Bold, GraphicsUnit.Pixel);
        _body = new Font(face, 16, FontStyle.Regular, GraphicsUnit.Pixel); _small = new Font(face, 14, FontStyle.Regular, GraphicsUnit.Pixel);
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("back.jpg")) if (s != null) using (Image i = Image.FromStream(s)) _back = new Bitmap(i);
        try { Icon = Icon.ExtractAssociatedIcon(Assembly.GetExecutingAssembly().Location); } catch (Exception) { }
        _clock.Interval = 50; _clock.Tick += delegate { if (_busy) Invalidate(); };
        Shown += delegate { _clock.Start(); Begin(); };
    }

    // ---- 하는 일 ----

    void Work(Action job, Action after)
    {
        _busy = true; _stop = false; _wrong = _note = ""; Invalidate();
        Thread t = new Thread(() =>
        {
            Exception bad = null;
            try { job(); } catch (Exception e) { bad = e; }
            if (IsDisposed) return;
            try { BeginInvoke((Action)(() => { _busy = false; _done = -1; if (bad != null) _wrong = Plain(bad); after(); Invalidate(); })); } catch (InvalidOperationException) { }
        });
        t.IsBackground = true; t.Start();
    }

    static string Plain(Exception e)
    {
        if (e is System.Net.WebException) return "인터넷에서 받지 못했습니다. 연결을 확인하고 다시 눌러 주세요.";
        if (e is UnauthorizedAccessException) return "이 폴더에 쓸 수 없습니다. 게임이 켜져 있으면 끄고 다시 눌러 주세요.";
        return e.Message;
    }

    bool Say(string what, double part) { _status = what; _done = part; return !_stop; }

    void Begin()
    {
        _status = "새 판이 있는지 확인하는 중";
        Work(() => { _core.Check(); _selfOld = _core.SelfOld; }, () => { _shown = 0; _scroll = 0; if (AutoGo) { AutoGo = false; Go(); } if (AutoChoose) { AutoChoose = false; BeginInvoke((Action)Choose); } });
    }

    /// 시험용(-go): 창을 띄운 채로 큰 단추를 한 번 누른 것처럼 한다
    public bool AutoGo, AutoChoose;

    bool Fresh { get { return _core.Latest != null && _core.Installed() == _core.Latest.Tag; } }

    void Go()
    {
        if (_busy) return;
        string have = _core.Installed();
        if (_core.Latest == null && have == "") { Begin(); return; }
        if (Fresh || _core.Latest == null) { Play(have); return; }
        Release r = _core.Latest;
        Work(() => _core.Install(r, Say), () => { });
    }

    void Play(string tag)
    {
        string exe = _core.GameOf(tag);
        if (exe == null) return;
        // 처음 켤 때는 백신 검사로 창이 늦게 뜬다. 게임의 창이 보일 때까지 실행기가 안내를 띄워 둔다
        bool shown = false;
        Work(() =>
        {
            Say("게임을 켜는 중입니다. 처음에는 조금 걸릴 수 있습니다.", -1);
            Process game;
            try { game = Process.Start(new ProcessStartInfo(exe) { WorkingDirectory = Path.GetDirectoryName(exe), UseShellExecute = false }); }
            catch (Exception) { throw new InvalidOperationException("게임을 켜지 못했습니다. 백신이 막았는지 확인해 주세요."); }
            for (int i = 0; i < 600 && !game.HasExited && !shown; i++) { Thread.Sleep(100); game.Refresh(); shown = !game.HasExited && game.MainWindowHandle != IntPtr.Zero; }
            if (!shown && game.HasExited && game.ExitCode != 0) throw new InvalidOperationException("게임이 바로 꺼졌습니다. 다시 한 번 눌러 주세요.");
        }, () => { if (_wrong == "") Close(); });
    }

    /// 게임을 둘 폴더를 고른다. 받아 둔 게임은 함께 옮긴다
    void Choose()
    {
        if (_busy) return;
        string start = Directory.Exists(_core.Home) ? Path.GetDirectoryName(_core.Home.TrimEnd('\\')) : null;
        string got = Folder.Pick(Handle, "게임을 둘 폴더를 고르세요. 그 안에 AKASHA-game 폴더를 만듭니다", "여기에 두기", start ?? _core.Home);
        if (got != null) MoveTo(got);
    }

    public void MoveTo(string folder)
    {
        bool moved = false; string old = _core.Home;
        Work(() => { Say("설치 위치를 바꾸는 중", -1); moved = _core.MoveTo(folder, Say); }, () => { if (_wrong == "") _note = moved ? "게임을 새 위치로 옮겼습니다." : old == _core.Home ? "이미 그 위치에 있습니다." : "설치 위치를 바꿨습니다."; });
    }

    void Renew() { Work(() => _core.RenewSelf(Say), () => { if (_wrong == "") { Process.Start(Application.ExecutablePath); Close(); } }); }

    // ---- 그리기 ----

    protected override void OnPaint(PaintEventArgs e) { Draw(e.Graphics); }

    public void Draw(Graphics g)
    {
        _spots.Clear();
        g.ScaleTransform(_dpi, _dpi); g.SmoothingMode = SmoothingMode.AntiAlias; g.TextRenderingHint = TextRenderingHint.AntiAlias; g.InterpolationMode = InterpolationMode.HighQualityBicubic;
        if (_back != null) g.DrawImage(_back, new RectangleF(0, 0, W, H));
        using (LinearGradientBrush b = new LinearGradientBrush(new Rectangle(0, 0, W, H), Color.FromArgb(70, NIGHT), Color.FromArgb(215, NIGHT), 90f)) g.FillRectangle(b, 0, 0, W, H);
        using (Pen p = new Pen(Color.FromArgb(150, GOLD))) g.DrawRectangle(p, 7.5f, 7.5f, W - 16, H - 16);
        foreach (PointF c in new PointF[] { new PointF(8, 8), new PointF(W - 8, 8), new PointF(8, H - 8), new PointF(W - 8, H - 8) }) Star(g, c, 9, GOLD);
        Write(g, "AKASHA", _title, GOLD, 40, 26); Write(g, "먼 빛의 항로", _big, TEXT, 214, 40);
        Button(g, new RectangleF(W - 56, 20, 32, 32), "×", _big, Close, false);
        Button(g, new RectangleF(W - 92, 20, 32, 32), "–", _big, () => WindowState = FormWindowState.Minimized, false);
        List(g); Notes(g); Foot(g);
    }

    void List(Graphics g)
    {
        Write(g, "나온 판", _small, DIM, 42, 92);
        for (int i = 0; i < Math.Min(_core.Releases.Count, 9); i++)
        {
            Release r = _core.Releases[i]; int at = i; RectangleF box = new RectangleF(38, 116 + i * 44, 186, 38);
            bool now = i == _shown;
            using (Brush b = new SolidBrush(now ? Color.FromArgb(120, 233, 199, 125) : Color.FromArgb(Hot(box) ? 90 : 46, 120, 140, 210))) g.FillRectangle(b, box);
            Write(g, r.Number + "번째 파일", now ? _head : _body, TEXT, box.X + 12, box.Y + (now ? 6 : 8));
            if (i == 0) Write(g, "새 판", _small, GOLD, box.Right - 48, box.Y + 9);
            else if (r.Date.Length == 10) Write(g, r.Date.Substring(5).Replace('-', '.'), _small, DIM, box.Right - 48, box.Y + 9);
            Spot(g, box, () => { _shown = at; _scroll = 0; });
        }
    }

    void Notes(Graphics g)
    {
        RectangleF box = new RectangleF(244, 92, W - 282, 410);
        using (Brush b = new SolidBrush(Color.FromArgb(176, 14, 20, 54))) g.FillRectangle(b, box);
        using (Pen p = new Pen(Color.FromArgb(90, GOLD))) g.DrawRectangle(p, box.X, box.Y, box.Width, box.Height);
        if (_core.Releases.Count == 0) { Write(g, _busy ? "바뀐 점을 불러오는 중입니다." : "바뀐 점을 불러오지 못했습니다. 인터넷 연결을 확인해 주세요.", _body, DIM, box.X + 24, box.Y + 24); return; }
        Release r = _core.Releases[Math.Min(_shown, _core.Releases.Count - 1)];
        GraphicsState keep = g.Save();
        g.SetClip(new RectangleF(box.X + 1, box.Y + 8, box.Width - 2, box.Height - 16));
        float y = box.Y + 18 - _scroll, wide = box.Width - 66, top = y;
        Write(g, r.Number + "번째 파일에서 바뀐 점", _big, GOLD, box.X + 24, y); if (r.Date != "") Write(g, r.Date.Replace('-', '.'), _small, DIM, box.Right - 110, y + 10);
        y += 44;
        foreach (string raw in Core.Lines(r.Notes))
        {
            string s = raw;
            if (s == "") { y += 8; continue; }
            bool head = s.StartsWith("#") || s.StartsWith("["), dot = s.StartsWith("- ");
            if (head) { s = s.TrimStart('#', ' ').Replace("[이번에 바뀐 것]", "").Trim('[', ']', ' '); if (s == "" || s == r.Number + "번째 파일") continue; y += 6; }
            if (dot) { s = s.Substring(2); Star(g, new PointF(box.X + 32, y + 12), 5, GOLD); }
            float x = box.X + (dot ? 46 : 24), room = wide - (dot ? 22 : 0);
            foreach (string line in Wrap(g, s, head ? _head : _body, room)) { Write(g, line, head ? _head : _body, head ? GOLD : TEXT, x, y); y += head ? 28 : 25; }
            y += 5;
        }
        _tall = y - top + 20; _view = box.Height - 16;
        g.Restore(keep);
        if (_tall > _view)
        {
            float h = Math.Max(40, _view * _view / _tall), at = box.Y + 8 + (_view - h) * _scroll / (_tall - _view);
            using (Brush b = new SolidBrush(Color.FromArgb(150, GOLD))) g.FillRectangle(b, box.Right - 8, at, 4, h);
        }
    }

    void Foot(Graphics g)
    {
        string have = _core.Installed(); Release r = _core.Latest;
        string state = _busy ? _status : _wrong != "" ? _wrong : _note != "" ? _note : _core.Lost != "" ? "정해 둔 설치 위치를 열 수 없습니다. 드라이브가 빠져 있는지 확인해 주세요." : _core.Offline ? (have == "" ? "인터넷에 이어지지 않았습니다." : "새 판을 확인하지 못했습니다. 받아 둔 게임은 할 수 있습니다.")
            : Fresh ? "가장 새 판입니다." : r == null ? "" : have == "" ? "처음이시군요. 게임을 받아 주세요." : string.Format("새 판이 나왔습니다. {0}번째 → {1}번째", have.Substring(9), r.Number);
        Write(g, state, _head, !_busy && (_wrong != "" || _core.Lost != "" && _note == "") ? Color.FromArgb(255, 170, 150) : TEXT, 42, _busy ? 520 : 510);
        if (_busy)
        {
            RectangleF bar = new RectangleF(42, 556, 640, 12);
            using (Brush b = new SolidBrush(Color.FromArgb(90, 120, 140, 210))) g.FillRectangle(b, bar);
            float w = _done >= 0 ? (float)(bar.Width * _done) : 120, x = _done >= 0 ? bar.X : bar.X + (float)((Environment.TickCount % 1600) / 1600.0 * (bar.Width - 120));
            if (w > 1) { using (LinearGradientBrush b = new LinearGradientBrush(new RectangleF(x - 1, bar.Y, w + 2, bar.Height), Color.FromArgb(120, 200, 255), GOLD, 0f)) g.FillRectangle(b, x, bar.Y, w, bar.Height); Star(g, new PointF(x + w, bar.Y + 6), 10, Color.White); }
        }
        else
        {
            Write(g, (r != null && r.Size > 0 && !Fresh ? string.Format("받을 크기 {0:0}MB   ", r.Size / 1048576.0) : "") + "하던 저장은 새 판에서도 그대로 이어집니다.", _small, DIM, 42, 558);
            long free = Core.Free(_core.Home); string left = free >= 0 ? string.Format("   (남은 공간 {0:0.#}GB)", free / 1073741824.0) : "";
            Write(g, "설치 위치  " + Short(g, _core.Home, _small, 560 - Wide(g, left, _small)) + left, _small, TEXT, 42, 537);
            float x = 38;
            Action<string, float, Action> small = (text, wide, act) => { Button(g, new RectangleF(x, 582, wide, 32), text, _small, act, false); x += wide + 8; };
            small("설치 위치 바꾸기", 130, Choose);
            small("폴더 열기", 88, () => Process.Start("explorer.exe", "\"" + _core.Home + "\""));
            small("다시 확인", 88, Begin);
            if (_selfOld) small("실행기도 새것으로", 142, Renew);
            if (have != "" && !Fresh && r != null) small("예전 판으로 시작", 136, () => Play(have));
        }
        RectangleF go = new RectangleF(W - 330, 526, 292, 84);
        if (_busy && _done >= 0 && _done < .93) Button(g, go, "멈추기", _big, () => _stop = true, false);
        else if (!_busy) Button(g, go, Fresh || (r == null || _core.Offline) && have != "" ? "게임 시작" : r == null ? "다시 확인" : have == "" ? "게임 받기" : "새 판 받기", _title, _core.Offline && have != "" ? (Action)(() => Play(have)) : Go, true);
    }

    bool Hot(RectangleF box) { return _hover == _spots.Count || _focus == _spots.Count; }

    void Spot(Graphics g, RectangleF box, Action act)
    {
        if (_focus == _spots.Count) using (Pen p = new Pen(GOLD, 2)) g.DrawRectangle(p, box.X, box.Y, box.Width, box.Height);
        _spots.Add(new KeyValuePair<RectangleF, Action>(box, act));
    }

    void Button(Graphics g, RectangleF box, string text, Font font, Action act, bool gold)
    {
        bool hot = Hot(box);
        if (gold) using (LinearGradientBrush b = new LinearGradientBrush(box, hot ? Color.FromArgb(255, 226, 160) : Color.FromArgb(240, 206, 132), hot ? Color.FromArgb(236, 180, 96) : Color.FromArgb(202, 150, 76), 90f)) g.FillRectangle(b, box);
        else using (Brush b = new SolidBrush(Color.FromArgb(hot ? 130 : 60, 120, 140, 210))) g.FillRectangle(b, box);
        using (Pen p = new Pen(Color.FromArgb(gold ? 255 : 110, gold ? Color.White : GOLD))) g.DrawRectangle(p, box.X, box.Y, box.Width, box.Height);
        using (StringFormat f = new StringFormat { Alignment = StringAlignment.Center, LineAlignment = StringAlignment.Center }) using (Brush b = new SolidBrush(gold ? Color.FromArgb(48, 30, 12) : TEXT)) g.DrawString(text, font, b, box, f);
        Spot(g, box, act);
    }

    static void Star(Graphics g, PointF c, float r, Color color)
    {
        PointF[] p = new PointF[8];
        for (int i = 0; i < 8; i++) { double a = i * Math.PI / 4 - Math.PI / 2; float l = i % 2 == 0 ? r : r * .3f; p[i] = new PointF(c.X + (float)Math.Cos(a) * l, c.Y + (float)Math.Sin(a) * l); }
        using (Brush b = new SolidBrush(color)) g.FillPolygon(b, p);
    }

    static void Write(Graphics g, string s, Font f, Color c, float x, float y)
    {
        using (Brush b = new SolidBrush(Color.FromArgb(150, 0, 0, 20))) g.DrawString(s, f, b, x + 1, y + 1, StringFormat.GenericTypographic);
        using (Brush b = new SolidBrush(c)) g.DrawString(s, f, b, x, y, StringFormat.GenericTypographic);
    }

    static float Wide(Graphics g, string s, Font f) { return g.MeasureString(s, f, 9999, StringFormat.GenericTypographic).Width; }

    /// 긴 경로는 가운데를 줄인다. 드라이브와 마지막 폴더가 보이게
    static string Short(Graphics g, string s, Font f, float room)
    {
        if (Wide(g, s, f) <= room) return s;
        string tail = s.Substring(3);
        while (tail.Length > 12 && Wide(g, s.Substring(0, 3) + "…" + tail, f) > room) tail = tail.Substring(1);
        return s.Substring(0, 3) + "…" + tail;
    }

    /// 낱말 사이에서만 줄을 바꾼다
    static List<string> Wrap(Graphics g, string s, Font f, float room)
    {
        List<string> all = new List<string>(); string line = "";
        foreach (string word in s.Split(' '))
        {
            string next = line == "" ? word : line + " " + word;
            if (line != "" && g.MeasureString(next, f, 9999, StringFormat.GenericTypographic).Width > room) { all.Add(line); line = word; } else line = next;
        }
        all.Add(line);
        return all;
    }

    // ---- 조작 ----

    int At(Point p) { PointF q = new PointF(p.X / _dpi, p.Y / _dpi); return _spots.FindIndex(s => s.Key.Contains(q)); }

    protected override void OnMouseMove(MouseEventArgs e)
    {
        if (_dragging) { Location = new Point(Location.X + e.X - _grab.X, Location.Y + e.Y - _grab.Y); return; }
        int now = At(e.Location);
        if (now != _hover) { _hover = now; Cursor = now >= 0 ? Cursors.Hand : Cursors.Default; Invalidate(); }
    }

    protected override void OnMouseDown(MouseEventArgs e)
    {
        if (e.Button != MouseButtons.Left) return;
        int at = At(e.Location); _focus = -1;
        if (at >= 0) { _spots[at].Value(); if (!IsDisposed) Invalidate(); }
        else if (e.Y < 84 * _dpi) { _dragging = true; _grab = e.Location; }
    }

    protected override void OnMouseUp(MouseEventArgs e) { _dragging = false; }
    protected override void OnMouseWheel(MouseEventArgs e) { Roll(-e.Delta * .6f); }
    void Roll(float by) { _scroll = Math.Max(0, Math.Min(Math.Max(0, _tall - _view), _scroll + by)); Invalidate(); }

    protected override bool ProcessCmdKey(ref Message m, Keys key)
    {
        switch (key)
        {
            case Keys.Escape: Close(); return true;
            case Keys.Enter: if (_focus >= 0 && _focus < _spots.Count) _spots[_focus].Value(); else Go(); Invalidate(); return true;
            case Keys.Tab: _focus = (_focus + 1) % Math.Max(1, _spots.Count); Invalidate(); return true;
            case Keys.Tab | Keys.Shift: _focus = (_focus <= 0 ? _spots.Count : _focus) - 1; Invalidate(); return true;
            case Keys.Down: Roll(40); return true;
            case Keys.Up: Roll(-40); return true;
        }
        return base.ProcessCmdKey(ref m, key);
    }

    protected override void OnFormClosing(FormClosingEventArgs e) { _stop = true; base.OnFormClosing(e); }

    // ---- 시작 ----

    static string Arg(string[] a, string name) { int i = Array.IndexOf(a, name); return i >= 0 && i + 1 < a.Length ? a[i + 1] : null; }

    /// 시험용: -home 폴더, -config 설치 위치를 적는 파일, -move 폴더(설치 위치 바꾸기), -choose(폴더 고르는 창 열기), -source 배포 목록의 주소, -auto(화면 없이 받아 풀기), -renew(실행기도 바꾸기), -shot 그림 파일
    [STAThread]
    static int Main(string[] args)
    {
        SetProcessDPIAware(); Core.ForgetOld();
        Core core = new Core(Arg(args, "-home"), Arg(args, "-config"));
        string source = Arg(args, "-source"), shot = Arg(args, "-shot");
        if (source != null) core.Api = core.Web = source.TrimEnd('/');
        if (args.Contains("-auto"))
        {
            string log = Path.Combine(core.Home, "auto.log");
            try
            {
                string to = Arg(args, "-move");
                if (to != null)
                {
                    double last = 0; int halt = args.Contains("-halt") ? 2 : int.MaxValue, said = 0; bool moved = false;
                    try { moved = core.MoveTo(to, (a, b) => { last = b; return ++said < halt; }); } finally { log = Path.Combine(core.Home, "auto.log"); File.WriteAllText(log, ""); }
                    File.WriteAllText(log, string.Format("옮김 {0}  자리 {1}  받은 판 '{2}'\r\n", moved, core.Home, core.Installed())); return 0;
                }
                core.Check(); File.WriteAllText(log, string.Format("목록 {0}  새 판 {1}  받은 판 '{2}'  끊김 {3}  실행기 낡음 {4}\r\n", core.Releases.Count, core.Latest == null ? "" : core.Latest.Tag, core.Installed(), core.Offline, core.SelfOld));
                if (core.Latest != null && core.Installed() != core.Latest.Tag) core.Install(core.Latest, (a, b) => true);
                if (args.Contains("-renew") && core.SelfOld) { core.RenewSelf((a, b) => true); File.AppendAllText(log, "실행기를 바꿈\r\n"); }
                File.AppendAllText(log, "준비된 판 '" + core.Installed() + "'\r\n"); return 0;
            }
            catch (Exception e) { File.AppendAllText(log, "실패 " + e.GetType().Name + ": " + e.Message + "\r\n"); return 1; }
        }
        Application.EnableVisualStyles();
        if (shot != null)
        {
            core.Check();
            Window w = new Window(core, 1.25f) { _busy = args.Contains("-busy"), _done = .43, _status = "받는 중  64 / 150MB  약 2분 남음" }; w._selfOld = args.Contains("-old");
            using (Bitmap b = new Bitmap(w.ClientSize.Width, w.ClientSize.Height)) { using (Graphics g = Graphics.FromImage(b)) w.Draw(g); b.Save(shot, ImageFormat.Png); }
            return 0;
        }
        float dpi; using (Graphics g = Graphics.FromHwnd(IntPtr.Zero)) dpi = g.DpiX / 96f;
        Rectangle room = Screen.PrimaryScreen.WorkingArea;
        Application.Run(new Window(core, Math.Min(dpi, Math.Min(room.Width / (float)W, room.Height / (float)H))) { AutoGo = args.Contains("-go"), AutoChoose = args.Contains("-choose") });
        return 0;
    }
}
