// 악보(Tunes.cs)를 곡으로 엮는다. 한 곡은 32마디다.
//   싸울 때: 터지는 곳(8) → 달리는 곳(8) → 숨 고르기(4)와 차오르기(4) → 다시 터지는 곳(8)
//   평소: 같은 화음과 같은 길이. 언제 넘어가도 어긋나지 않는다
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Threading.Tasks;

class Chord
{
    public int Root, Bass; public int[] Steps, Voice;
    static readonly int[] SCALE = { 0, 2, 4, 5, 7, 9, 11 };
    static readonly Dictionary<string, int[]> KIND = new Dictionary<string, int[]> {
        { "", new int[] { 0, 4, 7 } }, { "add9", new int[] { 0, 4, 7, 14 } }, { "M7", new int[] { 0, 4, 7, 11 } }, { "M9", new int[] { 0, 4, 7, 11, 14 } },
        { "m7", new int[] { 0, 3, 7, 10 } }, { "m9", new int[] { 0, 3, 7, 10, 14 } }, { "m6", new int[] { 0, 3, 7, 9 } }, { "-7", new int[] { 0, 4, 7, 10 } },
        { "-9", new int[] { 0, 4, 7, 10, 14 } }, { "sus", new int[] { 0, 5, 7, 10 } } };

    public Chord(string text, int key)
    {
        Root = key + SCALE[text[0] - '1']; Steps = KIND[text.Substring(1)];
        while (Root > key + 6) Root -= 12;
        Bass = Root; while (Bass > 45) Bass -= 12; while (Bass < 33) Bass += 12;
        Voice = Steps.Select(s => Root + s).ToArray();
    }

    /// 앞 화음에서 가장 조금 움직이는 자리로 음을 옮긴다. 손이 튀지 않아 화음이 매끄럽게 이어진다
    public void Lead(int[] before, int center)
    {
        List<int> got = new List<int>();
        foreach (int s in Steps)
        {
            int pc = (Root + s) % 12, best = -99; double cost = 1e9;
            for (int n = center - 9; n <= center + 9; n++)
            {
                if (n % 12 != pc || got.Contains(n)) continue;
                double c = Math.Abs(n - center) * .35 + (before == null ? 0 : before.Min(b => Math.Abs(b - n)));
                if (got.Any(g => Math.Abs(g - n) == 1)) c += 4;
                if (c < cost) { cost = c; best = n; }
            }
            if (best > 0) got.Add(best);
        }
        got.Sort(); Voice = got.ToArray();
    }

    public int Tone(int i) { return Voice[i % Voice.Length] + 12 * (i / Voice.Length); }
}

/// 지역마다의 악기
class Band
{
    public string Top, Under, Quiet, Arp, Comp, Pad, Chop, Snare, Extra; public string[] ExtraRow; public double Gloss;
    public static Band Of(string name)
    {
        Band b = new Band();
        switch (name)
        {
            case "neon": b.Set("chip25", "saw", "box", "chip12", "keys", "soft", "voice", "snare", "snap", 1, "....o.......o...", "..o.......o..o.."); break;
            case "sea": b.Set("chip50", "steel", "steel", "marimba", "steel", "soft", "flute", "clap", "shaker", .9, "x.oxx.oxx.oxx.ox", "x.oxx.oxx.oxx.ox"); break;
            case "wild": b.Set("flute", "chip50", "kalimba", "kalimba", "marimba", "choir", "voice", "snare", "wood", .85, "x..x..x.o..x..o.", "x.x..x..x.x..xo."); break;
            case "koto": b.Set("koto", "chip25", "koto", "koto", "harp", "glass", "flute", "clap", "tsuzumi", .95, "x......o..x.....", "x..o..x...x.o.o."); break;
            case "star": b.Set("saw", "chip12", "bell", "bell", "keys", "choir", "voice", "snare", "rim", .9, "...o......o.....", "..o..o....o..o.."); break;
            default: b.Set("keys", "box", "box", "harp", "keys", "soft", "flute", "snap", "shaker", .5, "..o...o...o...o.", "..o...o...o...o."); break;
        }
        return b;
    }
    void Set(string top, string under, string quiet, string arp, string comp, string pad, string chop, string snare, string extra, double gloss, string r1, string r2)
    { Top = top; Under = under; Quiet = quiet; Arp = arp; Comp = comp; Pad = pad; Chop = chop; Snare = snare; Extra = extra; Gloss = gloss; ExtraRow = new string[] { r1, r2 }; }
}

class Maker
{
    readonly Tune t; readonly Band b; readonly Song s; readonly List<Chord[]> ca, cb;
    // 화음을 치는 자리. x 끊어 치기, w 8분음표로 출렁, v 셋잇단으로 출렁, u 16분음표로 출렁, - 끌기
    static readonly string[] STAB = { "x--x--x-w-------", "x--x--x-x-u-----", "x--x--x-v-------", "x-x--x--w---u---" };
    static readonly string[] STAB2 = { "w-------x--x--x-", "x--x--u---x-x---", "v-------x--x--u-", "x--x--x-x-x-u---" };
    static readonly int[] MAJOR = { 0, 2, 4, 5, 7, 9, 11 };

    Maker(Tune tune) { t = tune; b = Band.Of(t.Band); s = new Song(t.Bpm, 32, t.Swing); ca = Read(t.ChordsA); cb = Read(t.ChordsB); }

    List<Chord[]> Read(string text)
    {
        List<Chord[]> bars = new List<Chord[]>(); int[] before = null;
        foreach (string bar in text.Split('|'))
        {
            Chord[] c = bar.Split(' ').Select(x => new Chord(x, t.Key)).ToArray();
            foreach (Chord one in c) { one.Lead(before, 65); before = one.Voice; }
            bars.Add(c);
        }
        return bars;
    }

    static Chord At(Chord[] bar, int step) { return bar[bar.Length == 1 ? 0 : step < 8 ? 0 : 1]; }

    int Note(char c)
    {
        if (c >= '1' && c <= '7') return t.Key + MAJOR[c - '1'];
        if (c >= 'A' && c <= 'G') return t.Key + 12 + MAJOR[c - 'A'];
        if (c >= 'a' && c <= 'g') return t.Key - 12 + MAJOR[c - 'a'];
        return -1;
    }

    double Secs(double steps) { return steps * s.Beat / 4.0 / Song.SR; }

    /// 가락 한 줄. echo만큼 메아리가 붙는다
    void Melody(string[] bars, int first, int from, int count, string tone, int shift, double vol, double pan, double rev, double dly, double hold)
    {
        for (int k = from; k < from + count; k++)
            for (int i = 0; i < 16; i++)
            {
                int n = Note(bars[k][i]); if (n < 0) continue;
                int long_ = 1; while (i + long_ < 16 && bars[k][i + long_] == '-') long_++;
                double accent = i % 8 == 0 ? 1.06 : i % 4 == 0 ? 1 : .9;
                s.Put(s.Lead, (first + k) * 16 + i, s.Tone(tone, n + shift, Secs(long_ * hold)), vol * accent, pan, rev, dly);
            }
    }

    /// 두꺼운 화음과 그 아래의 낮은음을 같은 자리에서 친다
    void Stabs(List<Chord[]> c, int first, int bars, string[] rows, double vol, double open, bool growl)
    {
        for (int k = 0; k < bars; k++)
        {
            string row = rows[k % rows.Length];
            for (int i = 0; i < 16; i++)
            {
                char ch = row[i]; if (ch == '-' || ch == '.') continue;
                int long_ = 1; while (i + long_ < 16 && row[i + long_] == '-') long_++;
                Chord now = At(c[k % 8], i);
                double wob = ch == 'w' ? 2 : ch == 'v' ? 4 / 3.0 : ch == 'u' ? 1 : 0, at = (first + k) * 16 + i;
                List<int> notes = new List<int>(now.Voice); notes.Add(now.Voice[0] + 12); if (now.Voice.Length > 1) notes.Add(now.Voice[1] + 12);
                double secs = Secs(long_ * (wob > 0 ? 1 : .86));
                s.Put(s.Music, at, s.Super(notes.ToArray(), secs, wob, open), vol, 0, .16, 0);
                if (growl && (wob > 0 || k % 2 == 1)) s.Put(s.Music, at, s.Growl(now.Bass + 12, secs, wob > 0 ? wob : 2, k % 4 == 3 ? 1 : .6), .42, 0, .05, 0);
                s.Put(s.Music, at, s.Bass(now.Bass, secs, .45, ch == 'x' ? 5 : 0), .42, 0, 0, 0);
            }
        }
    }

    void Arps(List<Chord[]> c, int first, int bars, int[] steps, int every, string tone, int up, double vol, double rev, double dly)
    {
        for (int k = 0; k < bars; k++)
            for (int i = 0, n = 0; i < 16; i += every, n++)
            {
                int p = steps[(n + k * (16 / every)) % steps.Length]; if (p < 0) continue;
                s.Put(s.Lead, (first + k) * 16 + i, s.Tone(tone, At(c[k % 8], i).Tone(p) + up, Secs(every * .8)), vol * (i % 4 == 0 ? 1 : .74), i / 2 % 2 == 0 ? -.45 : .45, rev, dly);
            }
    }

    void Basses(List<Chord[]> c, int first, int bars, string[] rows, double vol, double grit)
    {
        for (int k = 0; k < bars; k++)
        {
            string row = rows[k % rows.Length];
            for (int i = 0; i < 16; i++)
            {
                if (row[i] == '-' || row[i] == '.') continue;
                int long_ = 1; while (i + long_ < 16 && row[i + long_] == '-') long_++;
                Chord now = At(c[k % 8], i);
                int n = now.Bass + (row[i] == 'o' ? 12 : row[i] == '5' ? 7 : 0);
                s.Put(s.Music, (first + k) * 16 + i, s.Bass(n, Secs(long_ * .9), grit, row[i] == 'o' ? 2 : 0), vol, 0, 0, 0);
            }
        }
    }

    void Comp(List<Chord[]> c, int first, int bars, string[] rows, string tone, double vol, double rev)
    {
        for (int k = 0; k < bars; k++)
        {
            string row = rows[k % rows.Length];
            for (int i = 0; i < 16; i++)
            {
                if (row[i] == '-' || row[i] == '.') continue;
                int long_ = 1; while (i + long_ < 16 && row[i + long_] == '-') long_++;
                int[] v = At(c[k % 8], i).Voice;
                for (int n = 0; n < v.Length; n++) s.Put(s.Music, (first + k) * 16 + i + n * .06, s.Tone(tone, v[n], Secs(long_)), vol / Math.Sqrt(v.Length) * (row[i] == 'o' ? .6 : 1), (n - 1.5) * .22, rev, 0);
            }
        }
    }

    void Pads(List<Chord[]> c, int first, int bars, double vol, double open)
    {
        for (int k = 0; k < bars; k++)
            for (int h = 0; h < c[k % 8].Length; h++)
                s.Put(s.Music, (first + k) * 16 + h * 8, s.Pad(c[k % 8][h].Voice, Secs(16.0 / c[k % 8].Length), b.Pad, open), vol, 0, .3, 0);
    }

    void Kicks(int first, int bars, string[] rows, string kind, double vol, double depth)
    {
        for (int k = 0; k < bars; k++)
        {
            string row = rows[k % rows.Length]; s.Beats(first + k, row, kind, vol);
            for (int i = 0; i < 16; i++) if (row[i] == 'x') s.Pump((first + k) * 16 + i, depth);
        }
    }

    void Rows(int first, int bars, string[] rows, string kind, double vol) { for (int k = 0; k < bars; k++) s.Beats(first + k, rows[k % rows.Length], kind, vol); }

    static string[] R(params string[] rows) { return rows; }

    /// 터지는 곳. hot이면 뒤의 네 마디에서 북이 두 배로 달린다
    void Drop(int first, bool hot)
    {
        s.Hit(first * 16, "crash", .62, 0); s.Hit(first * 16, "boom", .4, 0);
        Stabs(ca, first, 8, hot ? STAB2 : STAB, t.Hard ? 1.2 : 1.45, b.Gloss, t.Hard);
        string big = b.Snare;
        bool taiko = t.Band == "koto" || t.Band == "wild";
        if (t.Hard)
        {
            Kicks(first, 8, R("x.....x...x.....", "x.....x...x..x.."), "kick", .74, .7);
            Rows(first, 8, R("....x..o.o..x..o", "....x..o.o..x.xo"), "snare", .6);
            Rows(first, 8, R("x.xxx.xxx.xxx.xr", "x.xxx.xxx.xxxrxt"), "hat", .3);
        }
        else
        {
            int calm = hot ? 4 : 8;
            Kicks(first, calm, R("x..x..x.....x...", "x..x..x...x.....", "x..x..x.....x...", "x..x..x...x.x..."), "kick", .74, .72);
            Rows(first, calm, R("........x.......", "........x......o"), "snare", .72); Rows(first, calm, R("........x.......", "........x......."), big, .4);
            Rows(first, calm, R("x.x.x.xrx.x.x.x.", "x.x.xtx.x.x.xrx.", "x.x.x.xrx.x.xtx.", "x.xrx.x.x.xrxrxt"), "hat", .3);
            if (hot)
            {
                Kicks(first + 4, 4, R("x...x...x...x...", "x...x...x...x.x."), "kick", .74, .66);
                Rows(first + 4, 4, R("....x.......x...", "....x.......x..o"), "snare", .66); Rows(first + 4, 4, R("..x...x...x...x."), "open", .3); Rows(first + 4, 4, R("xoxoxoxoxoxoxoxo"), "hat", .24);
            }
        }
        Rows(first, 8, R(b.ExtraRow[1], b.ExtraRow[0]), b.Extra, b.Extra == "shaker" ? .26 : .34);
        if (taiko) Rows(first, 8, R("x.....x...x.....", "x.....x...x.x.x."), "taiko", .34);
        // 가락: 앞은 혼자, 뒤는 겹쳐서
        double top = b.Top == "koto" ? .86 : b.Top == "flute" ? .44 : .54;
        Melody(t.A, first, 0, 8, b.Top, 0, top, .06, .22, .26, .92);
        Melody(t.A, first, hot ? 0 : 4, hot ? 8 : 4, b.Under, b.Under == "steel" ? 0 : 0, b.Under == "steel" ? .44 : .3, -.2, .25, .15, .9);
        if (t.Hard || hot) Melody(t.A, first, 0, 8, "chip50", -12, .2, .2, .1, 0, .8);
        Arps(ca, first, 8, new int[] { 0, 2, 4, 1, 3, 5, 2, 4 }, 1, b.Arp == "koto" ? "chip12" : b.Arp, 12, hot ? .13 : .09, .15, .1);
        // 가락이 쉬는 자리를 목소리 조각이 메운다
        for (int k = 1; k < 8; k += 2) foreach (int i in new int[] { 11, 13, 14 }) s.Put(s.Lead, (first + k) * 16 + i, s.Tone(b.Chop, At(ca[k], i).Tone(i == 13 ? 3 : 2) + 12, Secs(i == 14 ? 2 : 1.2)), .24, i == 13 ? .5 : -.5, .3, .3);
        Fill(first + 7, big);
    }

    void Fill(int bar, string snare)
    {
        for (int i = 8; i < 16; i++) s.Hit(bar * 16 + i, i % 3 == 0 ? "tom" : snare, .2 + .035 * (i - 8), i % 2 == 0 ? -.3 : .3);
    }

    void Verse(int first)
    {
        s.Hit(first * 16, "crash", .45, .2);
        bool taiko = t.Band == "koto" || t.Band == "wild";
        Kicks(first, 8, t.Hard ? R("x.x...x...x.x...", "x.x...x..xx.....") : R("x...x...x...x...", "x...x...x...x.x."), "kick", .7, .6);
        Rows(first, 8, R("....x.......x...", "....x..o....x.o."), b.Snare, .52);
        Rows(first, 8, R("..x...x...x...x."), "open", .22); Rows(first, 8, R("xoxxxoxxxoxxxoxr", "xoxxxoxxxoxxxrxx"), "hat", .22);
        Rows(first, 8, R(b.ExtraRow[0], b.ExtraRow[1]), b.Extra, b.Extra == "shaker" ? .28 : .36);
        if (taiko) Rows(first, 8, R("x.........x.....", "x.....x...x.x..."), "taiko", .3);
        Basses(cb, first, 8, t.Hard ? R("x-x-o-x-x-x-o-5-") : R("x--x..o-x-.x..o-", "x--x..o-5-.5o-o-"), .44, .9);
        Comp(cb, first, 8, R("..x-..x-..x-..x-", "..x-..x-.x-x..x-"), b.Comp, .55, .15);
        Pads(cb, first, 8, .3, .5);
        double top = b.Top == "koto" ? .72 : b.Top == "flute" ? .36 : .42;
        Melody(t.B, first, 0, 8, b.Top == "saw" ? "chip25" : b.Top, 0, top, 0, .2, .3, .85);
        Melody(t.B, first, 4, 4, b.Chop, 0, .3, .25, .3, .2, .95);
        Arps(cb, first, 8, new int[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 1, "chip12", 12, .075, .1, .25);
        Fill(first + 7, b.Snare);
    }

    void Rise(int first)
    {
        // 숨 고르기
        s.Hit(first * 16, "crash", .4, -.2); s.Sweep(first * 16, 16, .5, true);
        Pads(ca, first, 4, .6, .6);
        Melody(t.B, first, 0, 4, b.Quiet, 0, .62, 0, .45, .4, 1);
        Arps(ca, first, 8, new int[] { 0, 2, 4, 3, 5, 4, 2, 3 }, 2, b.Arp, 12, .22, .35, .35);
        Basses(ca, first, 4, R("x-------x-----o-"), .5, .2);
        Kicks(first, 4, R("x.......x......."), "soft", .7, .4); Rows(first, 4, R("....x.......x..."), "snap", .4); Rows(first, 4, R("..o...o...o...o."), "hat", .22);
        // 차오르기: 화음이 점점 밝아지고 북이 잘게 쪼개진다
        for (int k = 4; k < 8; k++)
        {
            int every = k < 6 ? 4 : 2;
            for (int i = 0; i < 16; i += every)
            {
                if (k == 7 && i >= 12) break;
                Chord now = At(ca[k], i); double up = (k - 4) / 4.0 + i / 64.0;
                s.Put(s.Music, (first + k) * 16 + i, s.Super(now.Voice, Secs(every * .8), 0, .12 + .75 * up), .34 + .4 * up, 0, .25, 0);
                s.Put(s.Music, (first + k) * 16 + i, s.Bass(now.Bass, Secs(every * .8), .3, 0), .4, 0, 0, 0);
            }
            int roll = k < 5 ? 4 : k < 6 ? 2 : 1;
            for (int i = 0; i < (k == 7 ? 12 : 16); i += roll) s.Hit((first + k) * 16 + i, b.Snare, .18 + .3 * ((k - 4) * 16 + i) / 64.0, 0);
            if (k == 7) for (int i = 0; i < 8; i++) s.Hit((first + k) * 16 + 8 + i * .5, "snare", .3 + .03 * i, 0);
            if (k < 7) { Kicks(first + k, 1, R("x...x...x...x..."), "kick", .75, .4); }
        }
        s.Sweep((first + 4) * 16, 60, .85, false);
        // 터지기 바로 앞의 빈자리를 목소리가 채운다
        int[] hop = { 12, 13, 14 };
        foreach (int i in hop) s.Put(s.Lead, (first + 7) * 16 + i, s.Tone(b.Chop, ca[7][ca[7].Length - 1].Tone(i - 10) + 12, Secs(i == 14 ? 1.7 : .9)), .5, (i - 13) * .5, .35, .3);
    }

    void Fight(string path)
    {
        Drop(0, false); Verse(8); Rise(16); Drop(24, true);
        s.Save(path, t.Hard ? .2 : .19, .82, .26);
    }

    /// 평소: 같은 화음을 작은 악기로. 북은 멀리서 가볍게
    void Calm(string path, double loud)
    {
        for (int part = 0; part < 4; part++)
        {
            int first = part * 8; List<Chord[]> c = part == 1 ? cb : ca; bool rest = part == 2;
            Pads(c, first, 8, rest ? .62 : .46, rest ? .5 : .35);
            Comp(c, first, 8, rest ? R("x-------o-------") : R("x-----x---o-----", "x-----x---o-o---"), "keys", rest ? .4 : .5, .3);
            Basses(c, first, 8, rest ? R("x---------------") : R("x-----x-..o-----", "x-----x-..x-5---"), .33, .3);
            Arps(c, first, 8, part % 2 == 0 ? new int[] { 0, 2, 4, 3, 5, 4, 2, 3 } : new int[] { 4, 2, 3, 1, 2, 0, 3, 2 }, 2, b.Arp, 12, rest ? .24 : .17, .35, .35);
            if (part == 0) Melody(t.A, first, 4, 4, b.Quiet, 0, .62, 0, .4, .35, 1);
            if (part == 1) Melody(t.B, first, 0, 8, b.Quiet, 0, .66, 0, .4, .3, 1);
            if (part == 3) { Melody(t.A, first, 0, 8, b.Quiet, 0, .62, .1, .4, .3, 1); Melody(t.A, first, 4, 4, "flute", 0, .2, -.25, .45, .2, 1); }
            if (rest) continue;
            Kicks(first, 8, R("x.........x.....", "x......x..x....."), "soft", .62, .34);
            Rows(first, 8, R("........x......."), "snap", .5); Rows(first, 8, R("..o...o...o...o.", "..o...o...o..oo."), "hat", .2);
            if (part > 0) Rows(first, 8, R(b.ExtraRow[0], b.ExtraRow[1]), b.Extra, b.Extra == "shaker" ? .16 : .2);
        }
        s.Save(path, loud, .87, .34);
    }

    /// 센박의 가락이 화음에 드는 만큼. 어긋난 자리를 알려 준다
    static void Check(Tune t)
    {
        Maker m = new Maker(t); int good = 0, all = 0; string bad = "";
        for (int part = 0; part < 2; part++)
        {
            List<Chord[]> c = part == 0 ? m.ca : m.cb; string[] bars = part == 0 ? t.A : t.B;
            if (c.Count != 8 || bars.Length != 8) Console.WriteLine(t.Name + ": 마디 수가 틀림");
            for (int k = 0; k < 8; k++)
            {
                if (bars[k].Length != 16) { Console.WriteLine(t.Name + ": 칸 수 " + bars[k]); return; }
                int now = -1;
                for (int i = 0; i < 16; i++)
                {
                    int n = m.Note(bars[k][i]); if (n >= 0) now = n; else if (bars[k][i] == '.') now = -1;
                    if (i % 4 != 0 || now < 0) continue;
                    Chord ch = At(c[k], i); all++;
                    if (ch.Steps.Any(x => (ch.Root + x - now) % 12 == 0)) good++;
                    else if (ch.Steps.Any(x => ((now - ch.Root - x) % 12 + 12) % 12 == 1)) bad += string.Format(" {0}{1}:{2}", part == 0 ? "가" : "나", k + 1, i / 4 + 1);
                }
            }
        }
        Console.WriteLine(string.Format("{0,-14} 센박이 화음에 드는 비율 {1,3:0}%  반음 위로 부딪히는 자리:{2}", t.Name, 100.0 * good / all, bad));
    }

    static void Main(string[] args)
    {
        if (args[0] == "check") { foreach (Tune t in Tune.All) Check(t); return; }
        if (args[0] == "tune") { Meter.Tune(); return; }
        if (args[0] == "vowels") { Meter.Vowels(); return; }
        if (args[0] == "cross") { for (int i = 1; i + 1 < args.Length; i++) Meter.Cross(args[i], args[i + 1]); return; }
        if (args[0] == "look") { foreach (string path in args.Skip(1)) { Console.Write(Meter.Look(path, null, null)); Meter.Draw(path, Path.ChangeExtension(path, ".png")); } return; }
        List<Action> jobs = new List<Action>();
        foreach (Tune one in Tune.All)
        {
            Tune t = one;
            if (args.Length > 1 && !args.Skip(1).Contains(t.Name)) continue;
            if (t.Name == "ship") jobs.Add(() => new Maker(t).Calm(Path.Combine(args[0], "ship.wav"), .13));
            else if (t.Hard) jobs.Add(() => new Maker(t).Fight(Path.Combine(args[0], t.Name + ".wav")));
            else
            {
                jobs.Add(() => new Maker(t).Calm(Path.Combine(args[0], t.Name + "_calm.wav"), .12));
                jobs.Add(() => new Maker(t).Fight(Path.Combine(args[0], t.Name + "_fight.wav")));
            }
        }
        foreach (string one in BossTune.All)
        {
            string name = one; if (args.Length > 1 && !args.Skip(1).Contains(name) && !args.Skip(1).Contains(name.TrimEnd('_', '1', '2', '3', '4'))) continue;
            jobs.Add(() => BossTune.Bake(name, args[0]));
        }
        int cores = Math.Max(1, Math.Min(6, Environment.ProcessorCount / 2));
        Parallel.ForEach(jobs, new ParallelOptions { MaxDegreeOfParallelism = cores }, j => j());
    }
}
