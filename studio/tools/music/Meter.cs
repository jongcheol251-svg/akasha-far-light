// 구운 곡을 귀 대신 수치로 살핀다: 크기, 최댓값, 잘린 곳, 이음매, 띠마다의 힘, 구간마다의 크기, 화음이 맞는지, 악기의 높이.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.IO;
using System.Linq;
using System.Text;

static class Meter
{
    static readonly string[] NAMES = { "C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B" };
    static readonly double[] EDGE = { 20, 120, 300, 1000, 2000, 5000, 10000, 20000 };

    static void Fft(double[] re, double[] im)
    {
        int n = re.Length;
        for (int i = 1, j = 0; i < n; i++) { int bit = n >> 1; for (; (j & bit) != 0; bit >>= 1) j ^= bit; j ^= bit; if (i < j) { double t = re[i]; re[i] = re[j]; re[j] = t; t = im[i]; im[i] = im[j]; im[j] = t; } }
        for (int len = 2; len <= n; len <<= 1)
        {
            double a = -2 * Math.PI / len, wr = Math.Cos(a), wi = Math.Sin(a);
            for (int i = 0; i < n; i += len)
            {
                double cr = 1, ci = 0;
                for (int k = 0; k < len / 2; k++)
                {
                    int p = i + k, q = p + len / 2; double xr = re[q] * cr - im[q] * ci, xi = re[q] * ci + im[q] * cr;
                    re[q] = re[p] - xr; im[q] = im[p] - xi; re[p] += xr; im[p] += xi; double t = cr * wr - ci * wi; ci = cr * wi + ci * wr; cr = t;
                }
            }
        }
    }

    static double[] Power(float[] x, int at, int size)
    {
        double[] re = new double[size], im = new double[size];
        for (int i = 0; i < size; i++) re[i] = x[(at + i) % x.Length] * (.5 - .5 * Math.Cos(2 * Math.PI * i / size));
        Fft(re, im); double[] p = new double[size / 2]; for (int i = 0; i < size / 2; i++) p[i] = re[i] * re[i] + im[i] * im[i]; return p;
    }

    public static void Load(string path, out float[] L, out float[] R)
    {
        byte[] b = File.ReadAllBytes(path); int n = (b.Length - 44) / 4; L = new float[n]; R = new float[n];
        for (int i = 0; i < n; i++) { L[i] = BitConverter.ToInt16(b, 44 + i * 4) / 32768f; R[i] = BitConverter.ToInt16(b, 46 + i * 4) / 32768f; }
    }

    static double Db(double x) { return 20 * Math.Log10(Math.Max(x, 1e-9)); }

    public static string Look(string path, Score score, Stats stats)
    {
        float[] L, R; Load(path, out L, out R); int n = L.Length; float[] m = new float[n]; double sum = 0, top = 0; int cut = 0, flat = 0;
        for (int i = 0; i < n; i++)
        {
            m[i] = (L[i] + R[i]) * .5f; sum += L[i] * L[i] + R[i] * R[i]; double t = Math.Max(Math.Abs(L[i]), Math.Abs(R[i])); top = Math.Max(top, t); if (t >= .9995) cut++;
            if (i > 1 && Math.Abs(L[i]) > .9 && L[i] == L[i - 1] && L[i] == L[i - 2]) flat++;
        }
        double jump = Math.Abs(m[0] - m[n - 1]), near = 0; for (int i = n - 2000; i < n + 2000 - 1; i++) near = Math.Max(near, Math.Abs(m[(i + 1) % n] - m[i % n]));
        StringBuilder o = new StringBuilder();
        o.AppendFormat("{0,-20} {1:0.0}초 크기 {2:0.0}dB({3:0.000}) 최대 {4:0.000} 잘림 {5} 눌린 꼭대기 {6} 이음매 {7:0.000}(둘레의 가장 큰 걸음 {8:0.000})\n", Path.GetFileNameWithoutExtension(path), n / 44100.0, Db(Math.Sqrt(sum / (2 * n))), Math.Sqrt(sum / (2 * n)), top, cut, flat, jump, near);
        double[] band = new double[EDGE.Length - 1]; const int SIZE = 4096;
        for (int at = 0; at + SIZE <= n; at += SIZE * 2) { double[] p = Power(m, at, SIZE); for (int i = 1; i < p.Length; i++) { double hz = i * 44100.0 / SIZE; for (int k = 0; k < band.Length; k++) if (hz >= EDGE[k] && hz < EDGE[k + 1]) band[k] += p[i]; } }
        double all = band.Sum(); o.Append("   띠:"); for (int k = 0; k < band.Length; k++) o.AppendFormat(" ~{0}Hz {1:0.0}dB", EDGE[k + 1], 10 * Math.Log10(band[k] / all)); o.Append("\n");
        if (score == null) return o.ToString();
        double bar = n / (double)score.Bars; o.Append("   구간:");
        foreach (Part part in score.Parts)
        {
            double e = 0; int a = (int)(part.First * bar), b = (int)((part.First + part.Bars) * bar); for (int i = a; i < b && i < n; i++) e += L[i] * L[i] + R[i] * R[i];
            o.AppendFormat(" {0} {1:0.0}dB(가락 {2:+0;-0})", part.Name, Db(Math.Sqrt(e / (2 * (b - a)))), stats.Over(part.First / (double)score.Bars, (part.First + part.Bars) / (double)score.Bars));
        }
        o.Append("\n   화음 밖의 힘이 큰 마디:");
        for (int k = 0; k < score.Bars; k++)
        {
            double inside = 0, total = 0; double[] pcs = new double[12]; const int BIG = 16384;
            for (int j = 0; j < 4; j++)
            {
                int cell = k * score.Cells + j * score.Cells / 4; Harm h = score.Timeline[cell]; if (h == null) continue; double[] p = Power(m, (int)(cell * (double)n / (score.Bars * score.Cells)), BIG);
                for (int i = 45; i < 600; i++) { double hz = i * 44100.0 / BIG, midi = 69 + 12 * Math.Log(hz / 440, 2); int near_ = (int)Math.Round(midi); if (Math.Abs(midi - near_) > .35) continue; total += Math.Sqrt(p[i]); pcs[near_ % 12] += Math.Sqrt(p[i]); if (h.Has(near_) || (near_ - h.Low) % 12 == 0) inside += Math.Sqrt(p[i]); }
            }
            double share = inside / total; if (share < .5) o.AppendFormat(" {0}({1:0}%:{2})", k + 1, share * 100, string.Join(",", Enumerable.Range(0, 12).OrderByDescending(i => pcs[i]).Take(5).Select(i => NAMES[i]).ToArray()));
        }
        // 둘레보다 갑자기 튀는 자리(마디.칸)
        o.Append("\n   튀는 자리:"); int win = (int)(bar / score.Cells), many = n / win; double[] loud = new double[many]; for (int k = 0; k < many; k++) { for (int i = k * win; i < (k + 1) * win; i++) loud[k] += m[i] * m[i]; loud[k] = Math.Sqrt(loud[k] / win); }
        List<double[]> hot = new List<double[]>(); for (int k = 0; k < many; k++) { double[] near2 = Enumerable.Range(-24, 49).Select(j => loud[(k + j + many) % many]).OrderBy(v => v).ToArray(); double r = Db(loud[k] / near2[24]); if (r > 6) hot.Add(new double[] { k, r }); }
        foreach (double[] h in hot.OrderByDescending(v => v[1]).Take(8)) o.AppendFormat(" {0}.{1}(+{2:0.0}dB)", (int)h[0] / score.Cells + 1, (int)h[0] % score.Cells + 1, h[1]);
        return o.Append("\n").ToString();
    }

    /// 시간에 따른 소리의 무늬를 그림으로. 눈으로 본다
    public static void Draw(string path, string image)
    {
        float[] L, R; Load(path, out L, out R); int n = L.Length, wide = 1400, tall = 360; float[] m = new float[n]; for (int i = 0; i < n; i++) m[i] = (L[i] + R[i]) * .5f;
        using (Bitmap b = new Bitmap(wide, tall + 80))
        {
            for (int x = 0; x < wide; x++)
            {
                double[] p = Power(m, (int)((long)x * (n - 8192) / wide), 8192);
                for (int y = 0; y < tall; y++) { double hz = 40 * Math.Pow(400, y / (double)tall), hi = 40 * Math.Pow(400, (y + 1.0) / tall); int a = (int)(hz * 8192 / 44100), z = Math.Max(a + 1, (int)(hi * 8192 / 44100)); double v = 0; for (int i = a; i < z && i < p.Length; i++) v = Math.Max(v, p[i]); double d = Math.Max(0, Math.Min(1, (10 * Math.Log10(v + 1e-9) + 10 + 4 * Math.Log(hz / 40, 2)) / 75)); b.SetPixel(x, tall - 1 - y, Color.FromArgb((int)(255 * Math.Min(1, d * 1.6)), (int)(255 * Math.Max(0, Math.Min(1, d * 1.6 - .5))), (int)(255 * Math.Abs(Math.Sin(d * 3)) * .6))); }
                double e = 0; int from = (int)((long)x * n / wide), to = (int)((long)(x + 1) * n / wide); for (int i = from; i < to; i++) e += m[i] * m[i]; int h = (int)(Math.Sqrt(e / (to - from)) * 220); for (int y = 0; y < Math.Min(80, h); y++) b.SetPixel(x, tall + 79 - y, Color.LightGreen);
            }
            b.Save(image);
        }
    }

    /// 단계 곡 둘을 같은 힘으로 겹쳤을 때 크기가 얼마나 달라지는지, 서로 얼마나 닮았는지 본다
    public static void Cross(string a, string b)
    {
        float[] L, R, l, r; Load(a, out L, out R); Load(b, out l, out r); if (L.Length != l.Length) { Console.WriteLine("길이가 다름"); return; }
        double low = 99, high = -99, xy = 0, xx = 0, yy = 0; int win = 52920;
        for (int k = 0; k + win <= L.Length; k += win) { double one = 0, two = 0, mix = 0; for (int i = k; i < k + win; i++) { one += L[i] * L[i]; two += l[i] * l[i]; double m = (L[i] + l[i]) * .7071; mix += m * m; xy += L[i] * l[i]; } xx += one; yy += two; double d = 10 * Math.Log10(mix / ((one + two) / 2)); low = Math.Min(low, d); high = Math.Max(high, d); }
        Console.WriteLine(string.Format("{0} + {1}: 겹치는 동안 크기 {2:+0.0;-0.0}~{3:+0.0;-0.0}dB, 닮음 {4:0.00}", Path.GetFileNameWithoutExtension(a), Path.GetFileNameWithoutExtension(b), low, high, xy / Math.Sqrt(xx * yy)));
    }

    /// 합창의 모음이 갈리는지 본다: 모음마다 세 띠의 힘
    public static void Vowels()
    {
        Song s = new Song(120, 64);
        foreach (string part in new string[] { "choirS", "choirA", "choirT", "choirB" })
            foreach (string v in new string[] { "a", "e", "i", "o", "u" })
            {
                Phrase p = new Phrase(); p.Add(0, 1, part == "choirS" ? 67 : part == "choirA" ? 60 : part == "choirT" ? 52 : 45, 1, 0, v); Clip c = s.Sing(part, p); double[] w = Power(c.L, 12000, 16384); double[] at = { 200, 450, 700, 1000, 1500, 2300, 3300 }; string line = part + " " + v; double all = w.Sum();
                for (int k = 0; k + 1 < at.Length; k++) { double e = 0; for (int i = (int)(at[k] * 16384 / 44100); i < at[k + 1] * 16384 / 44100; i++) e += w[i]; line += string.Format("  ~{0}Hz {1:0}dB", at[k + 1], 10 * Math.Log10(e / all + 1e-9)); }
                Console.WriteLine(line);
            }
    }

    /// 악기의 실제 높이를 자기상관으로 재어 몇 센트 어긋나는지 본다
    public static void Tune()
    {
        Song s = new Song(120, 64);
        string[] kinds = { "violin", "fiddle", "strings", "spic", "trumpet", "brass", "low", "horn", "sax", "flute2", "fue", "guitar", "siren", "whale", "synth", "choirS", "choirA", "choirT", "choirB", "piano", "organ", "organp", "lute", "koto2", "shami", "harp2", "drop", "tubular", "timp", "power", "koto", "harp" };
        foreach (string kind in kinds)
        {
            int[] notes = kind == "low" || kind == "choirB" || kind == "whale" || kind == "timp" || kind == "organp" || kind == "power" ? new int[] { 40, 47, 52 } : kind == "choirT" || kind == "horn" ? new int[] { 48, 55, 64 } : new int[] { 57, 66, 74, 81 };
            string line = string.Format("{0,-8}", kind);
            foreach (int midi in notes)
            {
                Clip c; if (Song.Sings(kind)) { Phrase p = new Phrase(); p.Add(0, .8, midi, 1, 0, "a"); c = s.Sing(kind, p); } else if (kind == "power") c = s.Power(midi, .8, false); else c = s.Strike(kind, midi, .8, 1) ?? s.Tone(kind, midi, .8);
                double want = Song.Hz(midi) / (kind == "power" ? 1 : 1), best = -1, lag = 0; int from = 6000, size = Math.Min(16000, c.Count - from - 2200); double peak = 0, e = 0, dc = 0; for (int i = 0; i < c.Count; i++) { peak = Math.Max(peak, Math.Abs(c.L[i])); e += c.L[i] * c.L[i]; dc += c.L[i]; }
                Func<double, double> match = d => { double t = 0, a = 0, b = 0; int k = (int)d; double f = d - k; for (int i = from; i < from + size; i++) { double x = c.L[i], y = c.L[i + k] * (1 - f) + c.L[i + k + 1] * f; t += x * y; a += x * x; b += y * y; } return t / Math.Sqrt(a * b + 1e-12); };
                double period = 44100 / want; for (double d = period * .92; d < period * 1.08; d += period * .0015) { double v = match(d); if (v > best) { best = v; lag = d; } }
                double[] pw = Power(c.L, 3000, 8192); double num = 0, den = 0; for (int i = 1; i < pw.Length; i++) { num += Math.Sqrt(pw[i]) * i * 44100 / 8192; den += Math.Sqrt(pw[i]); }
                line += string.Format("  {0}: {1,5:+0;-0}센트 맞음 {2:0.00} 최대 {3:0.00} 크기 {4:0.000} 밝기 {5:0}", midi, 1200 * Math.Log(period / lag, 2), best, peak, Math.Sqrt(e / c.Count), num / den);
                if (double.IsNaN(e) || Math.Abs(dc / c.Count) > .02) line += " !!";
            }
            Console.WriteLine(line);
        }
    }
}
