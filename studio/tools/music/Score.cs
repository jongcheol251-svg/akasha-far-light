// 보스 전용 곡을 엮는 틀. 옛 곡(Arrange.cs)과 달리 곡마다 박자, 구성, 길이가 다르다.
//
// 가락 적는 법(ABC 악보를 따랐다). 한 마디는 '|'로 나누고 빈칸은 무시한다. 한 글자가 한 칸(기본 16분음표, unit으로 바꾼다)이다.
//   C D E F G A B   가온 다부터 그 위의 시까지        c d e f g a b   한 옥타브 위
//   '  ,            한 옥타브 올림, 내림(글자 뒤)       ^  _  =         반음 올림, 내림, 제자리(글자 앞). 조표는 저절로 붙는다
//   -  .            앞 음을 끌기(마디를 넘어도 된다), 쉼    ~             한 음 위를 스치고 내려오는 꾸밈(글자 앞)
//   [ACE]           한 칸에 여러 음
// 화음은 이름으로 적는다: Em, Cmaj7은 CM7, 밑음이 다르면 D/F#. 한 마디에 여럿이면 빈칸으로 나눈다.
// 화음은 곡 전체의 시간표(Chords)에 한 번만 적고, 받침 악기는 모두 그 시간표를 읽는다.
using System;
using System.Collections.Generic;
using System.Linq;

class Note
{
    public double At, Len, Vol = 1, Grace; public int[] Midi; public string Word;
    public Note Copy(int[] midi) { return new Note { At = At, Len = Len, Vol = Vol, Midi = midi, Word = Word }; }
}

class Harm
{
    static readonly Dictionary<string, int[]> KIND = new Dictionary<string, int[]> {
        { "", new int[] { 0, 4, 7 } }, { "m", new int[] { 0, 3, 7 } }, { "5", new int[] { 0, 7, 12 } }, { "7", new int[] { 0, 4, 7, 10 } }, { "M7", new int[] { 0, 4, 7, 11 } }, { "m7", new int[] { 0, 3, 7, 10 } }, { "6", new int[] { 0, 4, 7, 9 } }, { "m6", new int[] { 0, 3, 7, 9 } },
        { "add9", new int[] { 0, 4, 7, 14 } }, { "madd9", new int[] { 0, 3, 7, 14 } }, { "M9", new int[] { 0, 4, 7, 11, 14 } }, { "m9", new int[] { 0, 3, 7, 10, 14 } }, { "9", new int[] { 0, 4, 7, 10, 14 } }, { "7b9", new int[] { 0, 4, 7, 10, 13 } }, { "7#9", new int[] { 0, 4, 7, 10, 15 } },
        { "sus", new int[] { 0, 5, 7 } }, { "7sus", new int[] { 0, 5, 7, 10 } }, { "sus2", new int[] { 0, 2, 7 } }, { "m7b5", new int[] { 0, 3, 6, 10 } }, { "dim7", new int[] { 0, 3, 6, 9 } }, { "mM7", new int[] { 0, 3, 7, 11 } } };
    public readonly string Name; public readonly int Root, Low; public readonly int[] Steps; public int[] Voice;

    public static int Pc(string s) { int n = "C.D.EF.G.A.B".IndexOf(s[0]); return s.Length > 1 ? (n + (s[1] == '#' ? 1 : 11)) % 12 : n; }

    public Harm(string name, int shift)
    {
        Name = name; string body = name; int cut = name.IndexOf('/'); string low = null;
        if (cut > 0) { body = name.Substring(0, cut); low = name.Substring(cut + 1); }
        int head = body.Length > 1 && (body[1] == '#' || body[1] == 'b') ? 2 : 1;
        Root = (Pc(body.Substring(0, head)) + shift + 24) % 12; Low = low == null ? Root : (Pc(low) + shift + 24) % 12;
        if (!KIND.TryGetValue(body.Substring(head), out Steps)) throw new Exception("모르는 화음 " + name);
    }

    public bool Has(int midi) { return Steps.Any(s => (Root + s - midi) % 12 == 0); }
    public int Bass(int floor) { int n = Low; while (n < floor) n += 12; return n; }
    public int Tone(int i) { return Voice[((i % Voice.Length) + Voice.Length) % Voice.Length] + 12 * (int)Math.Floor(i / (double)Voice.Length); }

    /// 앞 화음에서 가장 조금 움직이는 자리를 고른다
    public void Settle(int[] before, int center)
    {
        List<int> got = new List<int>();
        foreach (int s in Steps)
        {
            int best = -1; double cost = 1e9;
            for (int n = center - 9; n <= center + 9; n++)
            {
                if ((n - Root - s) % 12 != 0 || got.Contains(n)) continue;
                double c = Math.Abs(n - center) * .35 + (before == null ? 0 : before.Min(b => Math.Abs(b - n))); if (got.Any(g => Math.Abs(g - n) == 1)) c += 4;
                if (c < cost) { cost = c; best = n; }
            }
            if (best > 0) got.Add(best);
        }
        got.Sort(); Voice = got.ToArray();
    }

    /// n보다 아래에 있는 이 화음의 음 가운데 가장 가까운 것
    public int Under(int n, int gap) { for (int k = n - gap; k > n - 24; k--) if (Has(k)) return k; return n - 12; }
}

class Part { public string Name; public int First, Bars; public double Want; }

class Score
{
    public readonly Song S; public readonly string Name; public readonly int Cells, Bars, Pulse; readonly int[] _sign = new int[7]; readonly Harm[] _time; readonly int _center;
    public int Floor = 33; public readonly List<Part> Parts = new List<Part>();
    int _good, _all; readonly List<string> _odd = new List<string>(); readonly Dictionary<string, double> _gain = new Dictionary<string, double>();

    /// sharps는 조표(내림표는 음수), pulse는 박 하나의 칸 수
    public Score(string name, double bpm, int cells, int pulse, int bars, int sharps, int center)
    {
        Name = name; Cells = cells; Bars = bars; Pulse = pulse; _center = center; S = new Song(bpm, cells * bars); _time = new Harm[cells * bars];
        const string UP = "FCGDAEB"; for (int i = 0; i < Math.Abs(sharps); i++) _sign["CDEFGAB".IndexOf(sharps > 0 ? UP[i] : UP[6 - i])] = Math.Sign(sharps);
    }

    public double Secs(double steps) { return steps * S.Beat / 4.0 / Song.SR; }
    // 으뜸 가락과 그것을 함께 연주하는 줄. 묻히지 않았는지 잴 때 쓴다
    readonly HashSet<string> _tunes = new HashSet<string>(); readonly HashSet<List<Note>> _mains = new HashSet<List<Note>>();

    public Harm At(double cell) { int n = _time.Length; Harm h = _time[(((int)Math.Floor(cell + 1e-6)) % n + n) % n]; if (h == null) throw new Exception(Name + ": 화음이 없는 자리 " + cell / Cells); return h; }
    /// want는 드롭(0dB)에 견준 구간의 크기. 구울 때 이 크기로 맞춘다
    public void Section(string name, int first, int bars, double want) { Parts.Add(new Part { Name = name, First = first, Bars = bars, Want = want }); S.Shape.Add(new double[] { first / (double)Bars, (first + bars) / (double)Bars, want }); }

    public void Chords(int first, string text, int shift = 0)
    {
        string[] bars = text.Split('|'); int[] before = null;
        for (int k = 0; k < bars.Length; k++)
        {
            string[] names = bars[k].Split(new char[] { ' ' }, StringSplitOptions.RemoveEmptyEntries);
            for (int j = 0; j < names.Length; j++)
            {
                Harm h = new Harm(names[j], shift); h.Settle(before, _center); before = h.Voice;
                for (int i = Cells * j / names.Length; i < Cells * (j + 1) / names.Length; i++) _time[(first + k) * Cells + i] = h;
            }
        }
    }

    // ---- 악보 읽기 ----

    int Pitch(string s, ref int i, out int above)
    {
        int bend = 0; bool set = false;
        while (s[i] == '^' || s[i] == '_' || s[i] == '=') { bend = s[i] == '^' ? 1 : s[i] == '_' ? -1 : 0; set = true; i++; }
        char ch = s[i]; int letter = "CDEFGAB".IndexOf(char.ToUpper(ch)); if (letter < 0) throw new Exception(Name + ": 모르는 글자 '" + ch + "' " + s);
        int[] whole = { 0, 2, 4, 5, 7, 9, 11 }; int n = 60 + whole[letter] + (set ? bend : _sign[letter]) + (char.IsLower(ch) ? 12 : 0);
        int up = (letter + 1) % 7; above = 60 + whole[up] + _sign[up] + (up == 0 ? 12 : 0) + (char.IsLower(ch) ? 12 : 0) - n; i++;
        while (i < s.Length && (s[i] == '\'' || s[i] == ',')) { n += s[i] == '\'' ? 12 : -12; i++; }
        return n;
    }

    public List<Note> Read(string bars, int first, double unit = 1, int shift = 0)
    {
        List<Note> notes = new List<Note>(); Note now = null; string[] rows = bars.Split('|');
        for (int k = 0; k < rows.Length; k++)
        {
            string s = rows[k].Replace(" ", ""); int i = 0; double cell = 0;
            while (i < s.Length)
            {
                char ch = s[i];
                if (ch == '.') { now = null; i++; }
                else if (ch == '-') { if (now != null) now.Len += unit; i++; }
                else
                {
                    bool grace = false; if (ch == '~') { grace = true; i++; }
                    List<int> midi = new List<int>(); int above;
                    if (s[i] == '[') { i++; while (s[i] != ']') midi.Add(Pitch(s, ref i, out above) + shift); i++; above = 2; } else midi.Add(Pitch(s, ref i, out above) + shift);
                    double at = (first + k) * Cells + cell;
                    now = new Note { At = at, Len = unit, Midi = midi.ToArray(), Grace = grace ? above : 0, Vol = cell % Pulse == 0 ? 1.05 : cell % 2 == 0 ? .96 : .88 }; notes.Add(now);
                }
                cell += unit;
            }
            if (Math.Abs(cell - Cells) > 1e-6) throw new Exception(string.Format("{0}: {1}번째 마디가 {2}칸이다(여야 하는 수 {3}): {4}", Name, first + k, cell / unit, Cells / unit, rows[k]));
        }
        return notes;
    }

    /// 센박의 가락이 화음에 드는지 센다
    void Judge(List<Note> notes)
    {
        foreach (Note n in notes)
            for (double p = Math.Ceiling(n.At / Pulse) * Pulse; p < n.At + n.Len; p += Pulse)
            {
                Harm h = At(p); int top = n.Midi[n.Midi.Length - 1]; _all++; if (h.Has(top)) { _good++; continue; }
                _odd.Add(string.Format("{0}:{1}{2}", (int)(p / Cells) + 1, (int)(p % Cells / Pulse) + 1, h.Steps.Any(s => ((top - h.Root - s) % 12 + 12) % 12 == 1) ? "!" : ""));
            }
    }

    // ---- 연주 ----

    static int Home(string kind) { return kind == "low" || kind == "choirB" || kind == "whale" || kind == "timp" || kind == "organp" ? 48 : kind == "choirT" || kind == "horn" ? 57 : kind == "choirS" || kind == "fue" || kind == "flute2" ? 74 : 67; }

    /// 악기마다 크기가 다르므로 한 음을 미리 내 보고 같은 크기로 맞춘다
    double Gain(string kind)
    {
        double g; if (_gain.TryGetValue(kind, out g)) return g;
        Clip c; if (Song.Sings(kind)) { Phrase p = new Phrase(); p.Add(0, 1.4, Home(kind), 1, 0, "a"); c = S.Sing(kind, p); } else c = One(kind, Home(kind), .5, 1);
        // 천천히 여는 악기는 다 열린 뒤를 잰다
        double open = !Song.Sings(kind) || kind == "spic" ? .02 : kind == "whale" ? .6 : .2; int from = (int)(open * Song.SR), to = Math.Min(c.Count, (int)((open < .1 ? .26 : open + .5) * Song.SR)); double sum = 0; Fil f = new Fil(); f.Set(180, .7);
        for (int i = 0; i < to; i++) { f.Run((c.L[i] + c.R[i]) * .5); if (i >= from) sum += f.Hp * f.Hp; }
        g = .15 / Math.Max(1e-4, Math.Sqrt(sum / (to - from))); _gain[kind] = g; return g;
    }

    Clip One(string kind, double midi, double secs, double hard) { Clip c = S.Strike(kind, midi, secs, hard); return c ?? S.Tone(kind, midi, secs); }

    public void Play(string kind, List<Note> notes, double vol, double pan = 0, double rev = .2, double dly = 0, double hold = .94, Bus bus = null)
    {
        if (bus == null) bus = S.Lead; vol *= Gain(kind); S.Marking = _mains.Contains(notes); Sound(kind, notes, vol, pan, rev, dly, hold, bus); S.Marking = false;
    }

    void Sound(string kind, List<Note> notes, double vol, double pan, double rev, double dly, double hold, Bus bus)
    {
        if (!Song.Sings(kind))
        {
            foreach (Note n in notes)
                for (int k = 0; k < n.Midi.Length; k++)
                {
                    double v = vol * n.Vol / Math.Sqrt(n.Midi.Length), secs = Secs(n.Len * hold), late = k * .05;
                    if (n.Grace != 0) { S.Lay(bus, n.At - .55, One(kind, n.Midi[k] + n.Grace, .1, .6), .06, .05, v * .6, pan, rev, dly); }
                    Clip c = One(kind, n.Midi[k], secs, n.Vol); if (kind == "piano") S.Lay(bus, n.At + late, c, Math.Max(secs, .12), .16, v, pan, rev, dly); else S.Put(bus, n.At + late, c, v, pan, rev, dly);
                }
            return;
        }
        int voices = notes.Count == 0 ? 0 : notes.Max(n => n.Midi.Length);
        for (int v = 0; v < voices; v++)
        {
            Phrase p = null; double start = 0, end = -1;
            foreach (Note n in notes)
            {
                if (n.Midi.Length <= v) continue;
                if (p == null || n.At > end + .01 || p.From.Count > 40) { if (p != null) S.Put(bus, start, S.Sing(kind, p), vol / Math.Sqrt(voices), pan + (voices > 1 ? .3 * (v % 2 * 2 - 1) : 0), rev, dly); p = new Phrase(); start = n.At; }
                double from = S.T(n.At) - S.T(start), to = S.T(n.At + n.Len) - S.T(start); end = n.At + n.Len;
                p.Add(from, from + (to - from) * hold, n.Midi[v], n.Vol, n.Grace, n.Word);
            }
            if (p != null) S.Put(bus, start, S.Sing(kind, p), vol / Math.Sqrt(voices), pan + (voices > 1 ? .3 * (v % 2 * 2 - 1) : 0), rev, dly);
        }
    }

    /// 가락 한 줄. main이면 화음과 맞는지 센다
    public List<Note> Line(string kind, string bars, int first, double vol, double pan = 0, double rev = .22, double dly = 0, int shift = 0, double unit = 1, double hold = .94, string words = null, bool main = false)
    {
        List<Note> notes = Read(bars, first, unit, shift); if (words != null) Sing(notes, words); if (main) Judge(notes);
        if (main) { _tunes.Add(first + ":" + unit + ":" + bars); _mains.Add(notes); } else if (_tunes.Contains(first + ":" + unit + ":" + bars)) _mains.Add(notes);
        Play(kind, notes, vol, pan, rev, dly, hold); return notes;
    }

    static void Sing(List<Note> notes, string words) { string[] w = words.Split(new char[] { ' ', '-' }, StringSplitOptions.RemoveEmptyEntries); for (int i = 0; i < notes.Count; i++) notes[i].Word = w[i % w.Length]; }

    /// 가락 아래에 화음의 음으로 둘째 줄을 만든다
    public List<Note> Below(List<Note> notes, int gap) { return notes.Select(n => n.Copy(new int[] { At(n.At).Under(n.Midi[n.Midi.Length - 1], gap) })).ToList(); }

    /// 네 성부 합창. 맨 위 줄만 적으면 나머지 성부는 화음에서 고른다
    public void Choir(string bars, int first, string words, double vol, double rev = .5, double unit = 1, int shift = 0, bool main = true, double hold = .96)
    {
        List<Note> top = Read(bars, first, unit, shift); Sing(top, words); if (main) Judge(top);
        List<Note> alto = new List<Note>(), tenor = new List<Note>(), bass = new List<Note>(); int lastT = 57;
        foreach (Note n in top)
        {
            Harm h = At(n.At); int a = h.Under(n.Midi[0], 3); while (a > 72) a = h.Under(a, 1); int t = -1; double cost = 1e9;
            for (int k = 48; k <= 67; k++) { if (!h.Has(k) || k >= a) continue; double c = Math.Abs(k - lastT) + (k % 12 == a % 12 || k % 12 == n.Midi[0] % 12 ? 3 : 0); if (c < cost) { cost = c; t = k; } }
            if (t < 0) t = a - 12; lastT = t; alto.Add(n.Copy(new int[] { a })); tenor.Add(n.Copy(new int[] { t })); bass.Add(n.Copy(new int[] { h.Bass(39) }));
        }
        if (main) _mains.Add(top); Play("choirS", top, vol, -.3, rev, 0, hold); Play("choirA", alto, vol * .8, .3, rev, 0, hold); Play("choirT", tenor, vol * .8, -.12, rev, 0, hold); Play("choirB", bass, vol * .9, .12, rev, 0, hold);
    }

    // ---- 받침 ----

    static int Long(string row, int i) { int n = 1; while (i + n < row.Length && row[i + n] == '-') n++; return n; }

    void Each(int first, int bars, string[] rows, Action<double, char, int, int> go)
    {
        for (int k = 0; k < bars; k++)
        {
            string row = rows[k % rows.Length]; if (row.Length != Cells) throw new Exception(Name + ": 줄의 칸 수가 " + row.Length + ": " + row);
            for (int i = 0; i < Cells; i++) if (row[i] != '.' && row[i] != '-') go((first + k) * Cells + i, row[i], Long(row, i), k);
        }
    }

    /// 퓨처 베이스의 두꺼운 화음. x 끊어 치기, w 8분으로 출렁, v 셋잇단, u 16분, W 4분, 6 점4분
    public void Stab(int first, int bars, string[] rows, double vol, double open, double growl, double low = .42)
    {
        Each(first, bars, rows, (at, ch, n, k) =>
        {
            Harm h = At(at); double wob = ch == 'w' ? 2 : ch == 'v' ? 4 / 3.0 : ch == 'u' ? 1 : ch == 'W' ? 4 : ch == '6' ? 6 : 0, secs = Secs(n * (wob > 0 ? 1 : .86));
            List<int> notes = new List<int>(h.Voice); notes.Add(h.Voice[0] + 12); if (h.Voice.Length > 1) notes.Add(h.Voice[1] + 12);
            S.Put(S.Music, at, S.Super(notes.ToArray(), secs, wob, open), vol, 0, .16, 0);
            if (growl > 0) S.Put(S.Music, at, S.Growl(h.Bass(Floor) + 12, secs, wob > 0 ? wob : 2, k % 4 == 3 ? 1 : .6), growl, 0, .05, 0);
            if (low > 0) S.Put(S.Music, at, S.Bass(h.Bass(Floor), secs, .45, ch == 'x' ? 5 : 0), low, 0, 0, 0);
        });
    }

    /// 낮은음. x 밑음, o 옥타브 위, 5 다섯째
    public void Low(int first, int bars, string[] rows, double vol, double grit) { Each(first, bars, rows, (at, ch, n, k) => S.Put(S.Music, at, S.Bass(At(at).Bass(Floor) + (ch == 'o' ? 12 : ch == '5' ? 7 : 0), Secs(n * .9), grit, ch == 'o' ? 2 : 0), vol, 0, 0, 0)); }

    /// 밑음을 다른 악기로. x 밑음, o 옥타브 위, 5 다섯째
    public void Root(string kind, int first, int bars, string[] rows, double vol, int floor, double pan = 0, double rev = .2, Bus bus = null)
    {
        List<Note> notes = new List<Note>(); Each(first, bars, rows, (at, ch, n, k) => notes.Add(new Note { At = at, Len = n, Midi = new int[] { At(at).Bass(floor) + (ch == 'o' ? 12 : ch == '5' ? 7 : 0) }, Vol = 1 })); Play(kind, notes, vol, pan, rev, 0, .9, bus ?? S.Music);
    }

    /// 화음을 한 악기로 친다. o는 여리게
    public void Comp(string kind, int first, int bars, string[] rows, double vol, double pan = 0, double rev = .18, int up = 0, Bus bus = null)
    {
        List<Note> notes = new List<Note>(); Each(first, bars, rows, (at, ch, n, k) => notes.Add(new Note { At = at, Len = n, Midi = At(at).Voice.Select(v => v + up).ToArray(), Vol = ch == 'o' ? .62 : 1 })); Play(kind, notes, vol, pan, rev, 0, .9, bus ?? S.Music);
    }

    public void Arp(string kind, int first, int bars, int[] steps, double every, int up, double vol, double wide = .4, double rev = .2, double dly = .15, double hold = .9, int cycle = 0)
    {
        List<Note> left = new List<Note>(), right = new List<Note>(); int total = (int)Math.Round(bars * Cells / every);
        for (int n = 0; n < total; n++)
        {
            int p = steps[(cycle > 0 ? n % cycle : n) % steps.Length]; if (p < 0) continue; double at = first * Cells + n * every;
            (Song.Sings(kind) || n / 2 % 2 == 0 ? left : right).Add(new Note { At = at, Len = every, Midi = new int[] { At(at).Tone(p) + up }, Vol = at % Pulse < .01 ? 1 : .76 });
        }
        Play(kind, left, vol, Song.Sings(kind) ? wide : -wide, rev, dly, hold); Play(kind, right, vol, wide, rev, dly, hold);
    }

    /// 길게 까는 화음. 같은 화음이 이어지면 한 번에 낸다. kind가 soft, choir, glass면 옛 깔개를, 아니면 그 악기를 쓴다
    public void Pad(string kind, int first, int bars, double vol, double open = .5, double rev = .3, int up = 0)
    {
        int from = first * Cells, stop = (first + bars) * Cells; List<Note> notes = new List<Note>();
        while (from < stop)
        {
            Harm h = At(from); int to = from + 1; while (to < stop && At(to) == h) to++;
            if (kind == "soft" || kind == "choir" || kind == "glass") S.Put(S.Music, from, S.Pad(h.Voice.Select(v => v + up).ToArray(), Secs(to - from), kind, open), vol, 0, rev, 0);
            else notes.Add(new Note { At = from, Len = to - from, Midi = h.Voice.Select(v => v + up).ToArray() });
            from = to;
        }
        if (notes.Count > 0) Play(kind, notes, vol, 0, rev, 0, 1, S.Music);
    }

    /// 파워코드. x 울리게, m 손날로 막아서
    public void Power(int first, int bars, string[] rows, double vol, int floor = 40)
    {
        Dictionary<string, Clip> seen = new Dictionary<string, Clip>();
        Each(first, bars, rows, (at, ch, n, k) =>
        {
            int midi = At(at).Bass(floor); string key = midi + ":" + ch + n; Clip c;
            if (!seen.TryGetValue(key, out c)) { c = S.Power(midi, Secs(ch == 'm' ? .9 : n * .94), ch == 'm'); seen[key] = c; }
            S.Put(S.Music, at, c, vol * (ch == 'm' ? .9 : 1), 0, .07, 0);
        });
    }

    // ---- 북 ----

    /// x 세게, o 여리게, r 둘로, t 셋으로 쪼개기
    public void Drum(string kind, int first, int bars, string[] rows, double vol, double pan = 0)
    {
        Each(first, bars, rows, (at, ch, n, k) => { int c = ch == 'r' ? 2 : ch == 't' ? 3 : 1; double side = kind == "hat" || kind == "tamb" ? (at % 4 == 2 ? .25 : -.12) : pan; for (int j = 0; j < c; j++) S.Tap(at + j / (double)c, kind, vol * (ch == 'o' ? .5 : 1) * (c > 1 ? .7 + .12 * j : 1), side); });
    }

    /// 큰북과 함께 화음이 숨을 쉰다
    public void Kick(string kind, int first, int bars, string[] rows, double vol, double depth) { Drum(kind, first, bars, rows, vol); Each(first, bars, rows, (at, ch, n, k) => { if (ch == 'x') S.Pump(at, depth); }); }

    public void Timp(int first, int bars, string[] rows, double vol) { Root("timp", first, bars, rows, vol, 38, .15, .35, S.Drum); }

    public void Roll(string kind, double at, double steps, double every, double from, double to, double pan = 0) { int n = (int)(steps / every); for (int i = 0; i < n; i++) S.Tap(at + i * every, kind, (from + (to - from) * i / n) * (i % 2 == 0 ? 1 : .8), pan); }
    public void TimpRoll(double at, double steps, double from, double to) { int n = (int)(steps * 2), m = At(at).Bass(38); double g = Gain("timp"); for (int i = 0; i < n; i++) S.Put(S.Drum, at + i * .5, S.Strike("timp", m, 1, .6), g * (from + (to - from) * i / n), .15, .3, 0); }

    /// 차오르기: 화음이 밝아지고 북이 잘게 쪼개지다가 마지막 박이 빈다
    public void Rise(int first, int bars, string snare, double vol, double super)
    {
        int all = bars * Cells, stop = all - Pulse;
        for (int i = 0; i < stop;) { double u = i / (double)all; int every = u < .5 ? 4 : u < .75 ? 2 : 1; S.Tap(first * Cells + i, snare, vol * (.35 + .65 * u), 0); i += every; }
        for (int i = 0; i < stop && super > 0; i += u2(i, all)) { double u = i / (double)all; int n = u2(i, all); Harm h = At(first * Cells + i); S.Put(S.Music, first * Cells + i, S.Super(h.Voice, Secs(n * .8), 0, .14 + .7 * u), super * (.4 + .6 * u), 0, .25, 0); }
        S.Sweep(first * Cells, stop, .45, false); S.Tap((first + bars) * Cells - 1.6 / Secs(1), "swell", .32, 0);
    }
    static int u2(int i, int all) { return i < all / 2 ? 4 : 2; }

    public static string[] R(params string[] rows) { return rows; }

    public void Report(string path)
    {
        Console.WriteLine(string.Format("   센박이 화음에 드는 비율 {0:0}% ({1}/{2})  벗어난 자리(마디:박, !는 반음 부딪힘): {3}", _all == 0 ? 0 : 100.0 * _good / _all, _good, _all, string.Join(" ", _odd.ToArray())));
    }

    /// 한 마디에 들릴 음들. 구운 소리에서 화음이 맞는지 볼 때 쓴다
    public Harm[] Timeline { get { return _time; } }
}
