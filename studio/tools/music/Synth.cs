// 배경 음악의 소리를 만드는 곳. 음원 파일을 쓰지 않으므로 권리 문제가 없다.
// 윈도에 들어 있는 컴파일러로 만든다(bake-music.sh). 그래서 C# 5 문법만 쓴다.
using System;
using System.Collections.Generic;
using System.IO;

class Bus
{
    public float[] L, R;
    public Bus(int n) { L = new float[n]; R = new float[n]; }
}

/// 소리 한 조각(왼쪽과 오른쪽)
class Clip
{
    public float[] L, R;
    public Clip(double seconds) { int n = Math.Max(8, (int)(seconds * Song.SR)); L = new float[n]; R = new float[n]; }
    public int Count { get { return L.Length; } }
}

/// 한 단으로 낮은 소리, 띠, 높은 소리를 함께 얻는 거르개
struct Svf
{
    double a, b;
    public double Lp, Bp, Hp;
    public void Run(double x, double hz, double res)
    {
        double g = Math.Tan(Math.PI * Math.Min(hz, 19000) / Song.SR), k = 1.0 / res;
        double h = (x - (g + k) * a - b) / (1 + g * (g + k));
        double v = g * h + a, l = g * v + b;
        a = g * h + v; b = g * v + l;
        Hp = h; Bp = v; Lp = l;
    }
}

partial class Song
{
    public const int SR = 44100;
    public readonly int N, Beat;
    public readonly double Swing;
    public Bus Music, Lead, Drum, Rev, Dly;
    /// 으뜸 가락만 따로 모아 두는 곳. 소리에는 섞이지 않고, 다른 악기에 묻혔는지 잴 때만 쓴다
    public Bus Mark; public bool Marking;
    public Random Rng = new Random(11);
    readonly List<int> _pumps = new List<int>();
    readonly List<float> _depth = new List<float>();

    public Song(int bpm, int bars, double swing)
    {
        Beat = (int)Math.Round(SR * 60.0 / bpm / 4) * 4;
        N = Beat * 4 * bars;
        Swing = swing;
        Music = new Bus(N); Lead = new Bus(N); Drum = new Bus(N); Rev = new Bus(N); Dly = new Bus(N);
    }

    /// 마디가 네 박이 아닌 곡. 길이를 16분음표의 수로 정한다
    public Song(double bpm, int steps)
    {
        Beat = (int)Math.Round(SR * 60.0 / bpm / 4) * 4;
        N = Beat / 4 * steps;
        Mark = new Bus(N);
        Music = new Bus(N); Lead = new Bus(N); Drum = new Bus(N); Rev = new Bus(N); Dly = new Bus(N);
    }

    /// 16분음표 자리 → 초. 둘째 16분음표를 늦추면 통통 튄다
    public double T(double p)
    {
        double b = Math.Floor(p / 2) * 2, f = p - b;
        f = f < 1 ? f * (1 + Swing) : (1 + Swing) + (f - 1) * (1 - Swing);
        return (b + f) * Beat / 4.0 / SR;
    }

    public static double Hz(double midi) { return 440 * Math.Pow(2, (midi - 69) / 12); }

    public void Put(Bus bus, double at, Clip c, double vol, double pan, double rev, double dly)
    {
        int s = (int)Math.Round(T(at) * SR);
        s = ((s % N) + N) % N;
        float l = (float)(vol * Math.Cos((pan + 1) * Math.PI / 4) * 1.414), r = (float)(vol * Math.Sin((pan + 1) * Math.PI / 4) * 1.414);
        float rv = (float)rev, dl = (float)dly;
        for (int i = 0, j = s; i < c.Count; i++)
        {
            float x = c.L[i] * l, y = c.R[i] * r;
            bus.L[j] += x; bus.R[j] += y;
            if (Marking) { Mark.L[j] += x; Mark.R[j] += y; }
            if (rv > 0) { Rev.L[j] += x * rv; Rev.R[j] += y * rv; }
            if (dl > 0) { Dly.L[j] += x * dl; Dly.R[j] += y * dl; }
            if (++j == N) j = 0;
        }
    }

    /// 북을 칠 때마다 화음이 물러났다 돌아온다(퓨처 베이스의 숨)
    public void Pump(double at, double depth) { _pumps.Add((((int)(T(at) * SR)) % N + N) % N); _depth.Add((float)depth); }

    float[] Duck(double back)
    {
        float[] g = new float[N];
        for (int i = 0; i < N; i++) g[i] = 1;
        int long_ = (int)(back * SR);
        for (int k = 0; k < _pumps.Count; k++)
            for (int i = 0; i < long_; i++)
            {
                double t = i / (double)long_;
                float v = (float)(1 - _depth[k] * (1 - t * t * (3 - 2 * t)));
                int j = (_pumps[k] + i) % N;
                if (v < g[j]) g[j] = v;
            }
        return g;
    }

    // ---- 파형 ----

    static double Blep(double t, double dt)
    {
        if (t < dt) { t /= dt; return t + t - t * t - 1; }
        if (t > 1 - dt) { t = (t - 1) / dt; return t * t + t + t + 1; }
        return 0;
    }

    public static double Saw(double p, double dt) { return 2 * p - 1 - Blep(p, dt); }

    public static double Pulse(double p, double dt, double width)
    {
        double q = p + 1 - width; if (q >= 1) q -= 1;
        return (p < width ? 1 : -1) + Blep(p, dt) - Blep(q, dt) + (1 - 2 * width);
    }

    public static double Env(double t, double long_, double attack, double release)
    {
        double g = t < attack ? t / attack : 1;
        if (t > long_) g *= Math.Max(0, 1 - (t - long_) / release);
        return g;
    }

    // ---- 악기 ----

    /// 가락을 부는 악기. 음의 처음을 살짝 밀어 올리고, 길게 끌면 떨린다
    public Clip Tone(string kind, double midi, double secs)
    {
        switch (kind)
        {
            case "chip12": return Chip(midi, secs, .125);
            case "chip25": return Chip(midi, secs, .25);
            case "chip50": return Chip(midi, secs, .5);
            case "saw": return Lead3(midi, secs);
            case "voice": return Voice(midi, secs, 1);
            case "flute": return Flute(midi, secs);
            case "koto": return String(midi, Math.Max(secs, 1.3), .9965, .62);
            case "harp": return String(midi, Math.Max(secs, 1.2), .9958, .4);
            case "box": return Bell(midi, 1.6, new double[] { 1, 1, 3.01, .32, 6.27, .16 }, 3.4);
            case "bell": return Fm(midi, 1.8, 3.5, 1.3, 2.4);
            case "kalimba": return Bell(midi, 1.0, new double[] { 1, 1, 2.0, .18, 5.4, .24 }, 5.5);
            case "marimba": return Bell(midi, .7, new double[] { 1, 1, 3.98, .3, 9.6, .1 }, 8);
            case "steel": return Bell(midi, 1.1, new double[] { 1, 1, 2.005, .55, 3.01, .3, 4.1, .16 }, 4.6);
            case "keys": return Fm(midi, Math.Max(secs, .5) + .5, 1, 1.2, 2.2);
            default: return Pluck(midi, secs);
        }
    }

    Clip Chip(double midi, double secs, double width)
    {
        Clip c = new Clip(secs + .05);
        double p = 0, q = .37, f0 = Hz(midi);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR;
            double bend = -1.1 * Math.Exp(-t * 70) + (t > .16 ? .13 * Math.Min(1, (t - .16) * 6) * Math.Sin(t * 37) : 0);
            double f = f0 * Math.Pow(2, bend / 12), d1 = f / SR, d2 = f * 1.004 / SR;
            double g = Env(t, secs, .002, .045) * (.66 + .34 * Math.Exp(-t * 9));
            double a = Pulse(p, d1, width), b = Pulse(q, d2, width);
            c.L[i] = (float)((a * .75 + b * .35) * g * .5); c.R[i] = (float)((a * .35 + b * .75) * g * .5);
            p += d1; if (p >= 1) p -= 1; q += d2; if (q >= 1) q -= 1;
        }
        return c;
    }

    Clip Lead3(double midi, double secs)
    {
        Clip c = new Clip(secs + .07);
        double[] ph = { .1, .5, .8, .3, .65 }, cents = { 0, -.09, .1, -.17, .19 };
        Svf l = new Svf(), r = new Svf();
        double f0 = Hz(midi);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, x = 0, y = 0;
            double bend = -.8 * Math.Exp(-t * 60) + (t > .18 ? .12 * Math.Sin(t * 36) : 0);
            for (int v = 0; v < 5; v++)
            {
                double d = f0 * Math.Pow(2, (cents[v] + bend) / 12) / SR, s = Saw(ph[v], d);
                double pan = v == 0 ? .5 : v % 2 == 0 ? .8 : .2;
                x += s * (1 - pan); y += s * pan;
                ph[v] += d; if (ph[v] >= 1) ph[v] -= 1;
            }
            double g = Env(t, secs, .004, .06) * .34, cut = 3200 + 5200 * Math.Exp(-t * 7);
            l.Run(x, cut, .8); r.Run(y, cut, .8);
            c.L[i] = (float)(l.Lp * g); c.R[i] = (float)(r.Lp * g);
        }
        return c;
    }

    static readonly double[,] VOWEL = { { 800, 1200, 2700 }, { 480, 950, 2600 }, { 420, 2000, 2800 }, { 320, 800, 2300 } };

    /// 사람 목소리를 잘라 붙인 듯한 소리. 모음이 '우'에서 '아'로 열린다
    Clip Voice(double midi, double secs, double bright)
    {
        Clip c = new Clip(secs + .08);
        int vowel = Rng.Next(3);
        Svf a = new Svf(), b = new Svf(), d = new Svf(), e = new Svf();
        double p = 0, q = .5, f0 = Hz(midi);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, open = 1 - Math.Exp(-t * 26);
            double f = f0 * Math.Pow(2, (-2.2 * Math.Exp(-t * 34) + (t > .2 ? .2 * Math.Sin(t * 35) : 0)) / 12);
            double d1 = f / SR, d2 = f * 1.006 / SR;
            double x = Saw(p, d1) * .6 + Saw(q, d2) * .5;
            p += d1; if (p >= 1) p -= 1; q += d2; if (q >= 1) q -= 1;
            double f1 = VOWEL[3, 0] + (VOWEL[vowel, 0] - VOWEL[3, 0]) * open, f2 = VOWEL[3, 1] + (VOWEL[vowel, 1] - VOWEL[3, 1]) * open;
            a.Run(x, Math.Max(f1, f * 1.02), 5); b.Run(x, f2, 7); d.Run(x, VOWEL[vowel, 2], 7); e.Run(x, f * 1.1, 1);
            double v = (a.Bp * .36 + b.Bp * .28 * bright + d.Bp * .16 * bright + e.Lp * .25) * Env(t, secs, .012, .07) * 1.3;
            c.L[i] = (float)v; c.R[i] = (float)v;
        }
        return c;
    }

    Clip Flute(double midi, double secs)
    {
        Clip c = new Clip(secs + .09);
        double p = 0, f0 = Hz(midi);
        Svf air = new Svf();
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, vib = Math.Min(1, t * 4) * Math.Sin(t * 33);
            double f = f0 * Math.Pow(2, (-.7 * Math.Exp(-t * 40) + .14 * vib) / 12);
            p += f / SR; if (p >= 1) p -= 1;
            double a = p * 2 * Math.PI;
            air.Run(Rng.NextDouble() * 2 - 1, f * 2, 3);
            double v = (Math.Sin(a) + .28 * Math.Sin(2 * a) + .16 * Math.Sin(3 * a) + .05 * Math.Sin(5 * a) + air.Bp * (.05 + .3 * Math.Exp(-t * 30))) * Env(t, secs, .018, .08) * (1 + .1 * vib) * .55;
            c.L[i] = (float)v; c.R[i] = (float)v;
        }
        return c;
    }

    /// 뜯는 현
    Clip String(double midi, double secs, double keep, double bright)
    {
        Clip c = new Clip(secs);
        double period = SR / Hz(midi);
        int n = (int)Math.Ceiling(period) + 2;
        double[] line = new double[n];
        double low = 0;
        for (int i = 0; i < n; i++) { low += ((Rng.NextDouble() * 2 - 1) - low) * bright; line[i] = low; }
        int w = 0; double last = 0;
        for (int i = 0; i < c.Count; i++)
        {
            double at = w - period; while (at < 0) at += n;
            int k = (int)at; double fr = at - k;
            double x = line[k] * (1 - fr) + line[(k + 1) % n] * fr;
            double y = (x * .62 + last * .38) * keep; last = x;
            line[w] = y; w = (w + 1) % n;
            double t = i / (double)SR, v = x * Math.Min(1, (secs - t) * 12) * 1.15;
            c.L[i] = (float)v; c.R[i] = (float)v;
        }
        return c;
    }

    /// 배음의 [비율, 크기]가 저마다 사그라드는 종
    Clip Bell(double midi, double secs, double[] parts, double fall)
    {
        Clip c = new Clip(secs);
        double f = Hz(midi);
        for (int k = 0; k < parts.Length; k += 2)
        {
            double step = 2 * Math.PI * f * parts[k] / SR;
            if (f * parts[k] > 17000) continue;
            double drop = fall * (1 + k * .55);
            for (int i = 0; i < c.Count; i++)
            {
                double t = i / (double)SR, v = Math.Sin(i * step) * parts[k + 1] * Math.Exp(-t * drop) * Math.Min(1, t * 900) * Math.Min(1, (secs - t) * 30) * .62;
                c.L[i] += (float)(v * (k % 4 == 0 ? 1 : .75)); c.R[i] += (float)(v * (k % 4 == 0 ? .85 : 1));
            }
        }
        return c;
    }

    Clip Fm(double midi, double secs, double ratio, double depth, double fall)
    {
        Clip c = new Clip(secs);
        double w = 2 * Math.PI * Hz(midi) / SR;
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, m = Math.Sin(i * w * ratio) * depth * Math.Exp(-t * 6);
            double tine = Math.Sin(i * w * 7.02) * .1 * Math.Exp(-t * 22);
            double v = (Math.Sin(i * w + m) + tine) * Math.Exp(-t * fall) * Math.Min(1, t * 500) * Math.Min(1, (secs - t) * 20) * .55;
            double s = Math.Sin(t * 30) * .12;
            c.L[i] = (float)(v * (1 + s)); c.R[i] = (float)(v * (1 - s));
        }
        return c;
    }

    Clip Pluck(double midi, double secs)
    {
        Clip c = new Clip(.45);
        double p = 0, q = .4, f = Hz(midi) / SR;
        Svf l = new Svf(), r = new Svf();
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, cut = 500 + 7500 * Math.Exp(-t * 20), g = Math.Exp(-t * 9) * Math.Min(1, t * 700) * Math.Min(1, (.45 - t) * 30) * .6;
            l.Run(Saw(p, f), cut, 1.3); r.Run(Saw(q, f * 1.005), cut, 1.3);
            c.L[i] = (float)((l.Lp * .8 + r.Lp * .4) * g); c.R[i] = (float)((l.Lp * .4 + r.Lp * .8) * g);
            p += f; if (p >= 1) p -= 1; q += f * 1.005; if (q >= 1) q -= 1;
        }
        return c;
    }

    static readonly double[] SPREAD = { 0, -.07, .075, -.14, .15, -.23, .24 };

    /// 겹겹의 톱니 화음. wob은 한 번 출렁이는 데 걸리는 16분음표의 수(0이면 출렁이지 않음), open은 0~1의 밝기
    public Clip Super(int[] notes, double secs, double wob, double open)
    {
        Clip c = new Clip(secs + .09);
        int v = notes.Length * 7;
        double[] ph = new double[v], dt = new double[v], pl = new double[v], pr = new double[v];
        for (int i = 0; i < v; i++)
        {
            ph[i] = Rng.NextDouble();
            dt[i] = Hz(notes[i / 7] + SPREAD[i % 7]) / SR;
            double pan = i % 7 == 0 ? .5 : (i % 2 == 0 ? .5 + .08 * (i % 7) : .5 - .08 * (i % 7) - .03);
            double loud = (i % 7 == 0 ? 1 : .72) * (i / 7 == notes.Length - 1 ? 1.1 : 1);
            pl[i] = Math.Cos(pan * Math.PI / 2) * loud; pr[i] = Math.Sin(pan * Math.PI / 2) * loud;
        }
        Svf a = new Svf(), b = new Svf(), h1 = new Svf(), h2 = new Svf();
        double turn = wob > 0 ? 1.0 / (wob * Beat / 4.0) : 0, gain = .5 / Math.Sqrt(v);
        for (int i = 0; i < c.Count; i++)
        {
            double x = 0, y = 0;
            for (int k = 0; k < v; k++)
            {
                double s = Saw(ph[k], dt[k]);
                x += s * pl[k]; y += s * pr[k];
                ph[k] += dt[k]; if (ph[k] >= 1) ph[k] -= 1;
            }
            double t = i / (double)SR, w = wob > 0 ? .5 - .5 * Math.Cos(i * turn * 2 * Math.PI) : 1;
            double cut = 260 + (500 + 13500 * open * open) * (wob > 0 ? .06 + .94 * w * w : .45 + .55 * Math.Exp(-t * 5));
            double g = Env(t, secs, wob > 0 ? .012 : .006, .085) * (wob > 0 ? .22 + .78 * w : .72 + .28 * Math.Exp(-t * 7)) * gain * 2.4;
            a.Run(x, cut, 1.0); b.Run(y, cut, 1.0);
            h1.Run(a.Lp, 150, .7); h2.Run(b.Lp, 150, .7);
            c.L[i] = (float)(h1.Hp * g); c.R[i] = (float)(h2.Hp * g);
        }
        return c;
    }

    /// 느리게 열리는 깔개. kind: soft(둥근 톱니) choir(합창) glass(맑은 소리)
    public Clip Pad(int[] notes, double secs, string kind, double open)
    {
        Clip c = new Clip(secs + .7);
        for (int n = 0; n < notes.Length; n++)
            for (int s = -1; s <= 1; s += 2)
            {
                double p = Rng.NextDouble(), d = Hz(notes[n] + s * .06) / SR;
                Svf f1 = new Svf(), f2 = new Svf(), f3 = new Svf();
                float[] near = s < 0 ? c.L : c.R, far = s < 0 ? c.R : c.L;
                for (int i = 0; i < c.Count; i++)
                {
                    double t = i / (double)SR, x = kind == "glass" ? Math.Sin(p * 2 * Math.PI) + .3 * Math.Sin(p * 4 * Math.PI) : Saw(p, d);
                    p += d * (1 + .0016 * Math.Sin(t * 5 + n)); if (p >= 1) p -= 1;
                    double v;
                    if (kind == "choir") { f1.Run(x, 760, 4); f2.Run(x, 1180, 6); f3.Run(x, 2700, 6); v = f1.Bp * .34 + f2.Bp * .22 + f3.Bp * .1; }
                    else if (kind == "glass") v = x * .5;
                    else { f1.Run(x, 500 + 2600 * open * (1 + .3 * Math.Sin(t * 1.7 + n)), .8); v = f1.Lp * .6; }
                    v *= Env(t, secs, .28, .68) / Math.Sqrt(notes.Length) * .55;
                    near[i] += (float)v; far[i] += (float)(v * .35);
                }
            }
        return c;
    }

    /// 낮은음: 둥근 저음 위에 네모파를 살짝
    public Clip Bass(double midi, double secs, double grit, double slide)
    {
        Clip c = new Clip(secs + .04);
        double p = 0, q = 0, f0 = Hz(midi);
        Svf f = new Svf();
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, d = f0 * Math.Pow(2, slide * Math.Exp(-t * 22) / 12) / SR;
            p += d; if (p >= 1) p -= 1; q += d * 2.003; if (q >= 1) q -= 1;
            f.Run(Pulse(p, d, .5) * .6 + Saw(q, d * 2.003) * .5, 220 + 2400 * grit * Math.Exp(-t * 11), 1.4);
            double v = Math.Tanh((Math.Sin(p * 2 * Math.PI) * .95 + f.Lp * .6 * grit) * 1.25) * Env(t, secs, .004, .035) * .62;
            c.L[i] = (float)v; c.R[i] = (float)v;
        }
        return c;
    }

    /// 으르렁거리는 낮은음(보스). 띠가 wob에 맞춰 입을 벌렸다 다문다
    public Clip Growl(double midi, double secs, double wob, double talk)
    {
        Clip c = new Clip(secs + .04);
        double p = 0, q = 0, d = Hz(midi) / SR, turn = 1.0 / (wob * Beat / 4.0);
        Svf a = new Svf(), b = new Svf(), e = new Svf(), g2 = new Svf();
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, w = .5 - .5 * Math.Cos(i * turn * 2 * Math.PI);
            double m = Math.Sin(p * 4 * Math.PI) * (1.5 + 3.5 * w);
            double x = Math.Sin(p * 2 * Math.PI + m) * .8 + Saw(q, d * 1.008) * .7;
            p += d; if (p >= 1) p -= 1; q += d * 1.008; if (q >= 1) q -= 1;
            a.Run(x, 260 + 900 * w, 4); b.Run(x, 700 + 2100 * w * talk, 5); e.Run(x, 2600 + 1800 * w, 3);
            double v = Math.Tanh((a.Bp * .9 + b.Bp * .7 + e.Bp * .3) * 1.7) * Env(t, secs, .005, .035) * (.35 + .65 * w) * .5;
            g2.Run(v, 120, .7);
            double s = .16 * Math.Sin(t * 9);
            c.L[i] = (float)(g2.Hp * (1 + s)); c.R[i] = (float)(g2.Hp * (1 - s));
        }
        return c;
    }

    // ---- 북 ----

    readonly Dictionary<string, Clip> _kit = new Dictionary<string, Clip>();

    double White() { return Rng.NextDouble() * 2 - 1; }

    Clip Make(string kind)
    {
        Clip c; Svf f = new Svf(), g = new Svf(), h = new Svf();
        double p = 0;
        switch (kind)
        {
            case "kick": case "soft": case "tom": case "taiko": case "tsuzumi": case "boom":
            {
                double hi = 200, lo = 50, long_ = .3, fall = 11, quick = 36, click = .8, push = 1.9;
                if (kind == "soft") { hi = 130; lo = 50; long_ = .26; fall = 13; click = .1; push = 1.1; }
                if (kind == "tom") { hi = 250; lo = 110; long_ = .3; fall = 11; quick = 18; click = .2; push = 1.2; }
                if (kind == "taiko") { hi = 150; lo = 62; long_ = .8; fall = 6; quick = 24; click = .5; push = 1.5; }
                if (kind == "tsuzumi") { hi = 330; lo = 520; long_ = .22; fall = 17; quick = 12; click = .3; push = 1; }
                if (kind == "boom") { hi = 120; lo = 32; long_ = 1.6; fall = 2.4; quick = 9; click = 0; push = 1.6; }
                c = new Clip(long_);
                for (int i = 0; i < c.Count; i++)
                {
                    double t = i / (double)SR;
                    p += (lo + (hi - lo) * Math.Exp(-t * quick)) / SR;
                    f.Run(White(), 3500, 1);
                    double v = Math.Tanh(Math.Sin(p * 2 * Math.PI) * Math.Exp(-t * fall) * push) + f.Bp * click * Math.Exp(-t * 160);
                    v *= Math.Min(1, t * 2500) * Math.Min(1, (long_ - t) * 40);
                    c.L[i] = c.R[i] = (float)(v * .8);
                }
                return c;
            }
            case "snare": case "clap": case "snap": case "rim":
                c = new Clip(kind == "snare" ? .34 : kind == "clap" ? .26 : .12);
                for (int i = 0; i < c.Count; i++)
                {
                    double t = i / (double)SR, v, w;
                    double claps = kind == "rim" ? 0 : Math.Exp(-t * 26) + (t < .034 ? .8 * (1 - (t % .0115) / .0115) : 0);
                    f.Run(White(), kind == "snap" ? 2300 : 1900, kind == "snap" ? 2.5 : .9); g.Run(White(), 4200, .7); h.Run(White(), 5200, .7);
                    if (kind == "snare")
                    {
                        p += (178 + 90 * Math.Exp(-t * 60)) / SR;
                        double body = Math.Tanh(Math.Sin(p * 2 * Math.PI) * Math.Exp(-t * 19) * 1.7) * .62;
                        v = body + f.Bp * claps * .55 + g.Hp * Math.Exp(-t * 13) * .34; w = body + f.Bp * claps * .55 + h.Hp * Math.Exp(-t * 13) * .34;
                    }
                    else if (kind == "clap") { v = f.Bp * claps * .8 + g.Hp * claps * .16; w = f.Bp * claps * .8 + h.Hp * claps * .16; }
                    else if (kind == "snap") v = w = f.Bp * (Math.Exp(-t * 70) + .15 * Math.Exp(-t * 20)) * 1.5;
                    else { p += 1720.0 / SR; v = w = (Math.Sin(p * 2 * Math.PI) + .5 * Math.Sin(p * 3.3 * Math.PI)) * Math.Exp(-t * 90) * .6; }
                    double e = Math.Min(1, (c.Count - i) / 400.0);
                    c.L[i] = (float)(v * e); c.R[i] = (float)(w * e);
                }
                return c;
            case "hat": case "open": case "shaker": case "crash":
            {
                double long_ = kind == "hat" ? .06 : kind == "open" ? .28 : kind == "shaker" ? .1 : 2.2, fall = kind == "hat" ? 75 : kind == "open" ? 13 : kind == "shaker" ? 32 : 2.6;
                c = new Clip(long_);
                double[] m = { 0, .2, .4, .6, .8, .3 }, hz = { 5010, 5530, 6270, 7190, 8330, 9870 };
                for (int i = 0; i < c.Count; i++)
                {
                    double t = i / (double)SR, metal = 0;
                    for (int j = 0; j < 6; j++) { m[j] += hz[j] / SR; if (m[j] >= 1) m[j] -= 1; metal += m[j] < .5 ? 1 : -1; }
                    double cut = kind == "crash" ? 3600 : kind == "shaker" ? 5200 : 7600;
                    f.Run(White() * .8 + metal * (kind == "shaker" ? 0 : .1), cut, .8); g.Run(White() * .8 + metal * (kind == "shaker" ? 0 : .1), cut, .8);
                    double e = Math.Exp(-t * fall) * (kind == "shaker" ? Math.Min(1, t * 90) : 1) * Math.Min(1, (long_ - t) * 60) * .5;
                    c.L[i] = (float)((f.Hp * .8 + g.Hp * .3) * e); c.R[i] = (float)((g.Hp * .8 + f.Hp * .3) * e);
                }
                return c;
            }
            default: // wood
                c = new Clip(.12);
                for (int i = 0; i < c.Count; i++)
                {
                    double t = i / (double)SR; p += (kind == "wood2" ? 1080.0 : 820.0) / SR;
                    c.L[i] = c.R[i] = (float)((Math.Sin(p * 2 * Math.PI) + .4 * Math.Sin(p * 5.1 * Math.PI)) * Math.Exp(-t * 55) * Math.Min(1, t * 2000) * .7);
                }
                return c;
        }
    }

    public void Hit(double at, string kind, double vol, double pan)
    {
        Clip c;
        if (!_kit.TryGetValue(kind, out c)) { c = Make(kind); _kit[kind] = c; }
        double rev = kind == "snare" || kind == "clap" ? .22 : kind == "snap" || kind == "tsuzumi" || kind == "taiko" ? .28 : kind == "crash" || kind == "boom" ? .2 : kind == "wood" || kind == "wood2" || kind == "rim" ? .2 : 0;
        Put(Drum, at, c, vol, pan, rev, 0);
    }

    /// 'x' 세게, 'o' 여리게, 'r' 둘로, 't' 셋으로 쪼갠 울림
    public void Beats(int bar, string row, string kind, double vol)
    {
        for (int i = 0; i < 16; i++)
        {
            char ch = row[i];
            if (ch == '.' || ch == '-') continue;
            double at = bar * 16 + i, pan = kind == "hat" || kind == "shaker" ? (i % 4 == 2 ? .25 : -.12) : kind == "tom" ? (i % 2 == 0 ? -.3 : .3) : kind.StartsWith("wood") ? .35 : 0;
            double v = ch == 'o' ? vol * .55 : vol;
            int n = ch == 'r' ? 2 : ch == 't' ? 3 : 1;
            for (int k = 0; k < n; k++) Hit(at + k / (double)n, kind, v * (n > 1 ? .7 + .12 * k : 1), pan);
        }
    }

    /// 점점 솟는 바람. down이면 가라앉는다
    public void Sweep(double at, double long16, double vol, bool down)
    {
        double secs = long16 * Beat / 4.0 / SR;
        Clip c = new Clip(secs);
        Svf f = new Svf(), g = new Svf();
        double p = 0;
        for (int i = 0; i < c.Count; i++)
        {
            double u = i / (double)c.Count; if (down) u = 1 - u;
            f.Run(White(), 300 + 9000 * u * u, 1.6); g.Run(White(), 300 + 9000 * u * u, 1.6);
            double d = 220 * Math.Pow(2, u * 2.5) / SR; p += d; if (p >= 1) p -= 1;
            double tone = Saw(p, d) * .16 * (down ? 0 : 1), e = u * u * Math.Min(1, (c.Count - i) / 300.0) * Math.Min(1, i / 300.0);
            c.L[i] = (float)((f.Bp + tone) * e * .6); c.R[i] = (float)((g.Bp + tone) * e * .6);
        }
        Put(Lead, at, c, vol, 0, .3, 0);
    }

    // ---- 섞기 ----

    static readonly int[] COMB = { 1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617 }, PASS = { 556, 441, 341, 225 };

    void Reverb(float[] src, float[] dst, int spread, double room, double vol)
    {
        double[][] ring = new double[8][], pass = new double[4][];
        double[] low = new double[8]; int[] at = new int[8], pt = new int[4];
        for (int i = 0; i < 8; i++) ring[i] = new double[COMB[i] + spread];
        for (int i = 0; i < 4; i++) pass[i] = new double[PASS[i] + spread];
        // 되풀이되는 자리에서 울림이 끊기지 않게 두 바퀴를 돌리고 둘째 바퀴를 쓴다
        for (int lap = 0; lap < 2; lap++)
            for (int n = 0; n < N; n++)
            {
                double x = src[n] * .03, y = 0;
                for (int i = 0; i < 8; i++)
                {
                    double[] r = ring[i]; double o = r[at[i]];
                    y += o; low[i] = o * .72 + low[i] * .28; r[at[i]] = x + low[i] * room;
                    if (++at[i] == r.Length) at[i] = 0;
                }
                for (int i = 0; i < 4; i++)
                {
                    double[] r = pass[i]; double o = r[pt[i]], z = o - y; r[pt[i]] = y + o * .5; y = z;
                    if (++pt[i] == r.Length) pt[i] = 0;
                }
                if (lap == 1) dst[n] += (float)(y * vol);
            }
    }

    public void Save(string path, double loud, double room, double back)
    {
        // 메아리: 점8분음표마다 왼쪽과 오른쪽을 오간다
        int gap = (int)(Beat * .75);
        float[] dl = new float[N], dr = new float[N];
        double la = 0, lb = 0;
        double[] ra = new double[gap], rb = new double[gap]; int w = 0;
        for (int lap = 0; lap < 2; lap++)
            for (int i = 0; i < N; i++)
            {
                double a = ra[w], b = rb[w];
                la += (a - la) * .42; lb += (b - lb) * .42;
                ra[w] = (Dly.L[i] + Dly.R[i]) * .5 + lb * .46; rb[w] = la * .8;
                if (++w == gap) w = 0;
                if (lap == 1) { dl[i] = (float)a; dr[i] = (float)b; }
            }
        for (int i = 0; i < N; i++) { Rev.L[i] += dl[i] * .3f; Rev.R[i] += dr[i] * .3f; }
        float[] vl = new float[N], vr = new float[N];
        Reverb(Rev.L, vl, 0, room, 1.0); Reverb(Rev.R, vr, 23, room, 1.0);
        float[] duck = Duck(back), L = new float[N], R = new float[N];
        for (int i = 0; i < N; i++)
        {
            float g = duck[i], h = .55f + .45f * g;
            L[i] = Drum.L[i] + Music.L[i] * g + Lead.L[i] * h + (vl[i] + dl[i]) * h;
            R[i] = Drum.R[i] + Music.R[i] * g + Lead.R[i] * h + (vr[i] + dr[i]) * h;
        }
        High(L); High(R); Air(L, R);
        Console.WriteLine(Parts(duck));
        double sum = 0;
        for (int i = 0; i < N; i++) sum += L[i] * L[i] + R[i] * R[i];
        double gain = loud / Math.Sqrt(sum / (2 * N));
        for (int turn = 0; turn < 3; turn++) gain *= loud / Limit(L, R, gain, false);
        Limit(L, R, gain, true);
        Write(path, L, R);
    }

    /// 네 부분마다 북, 화음과 저음, 가락의 크기
    string Parts(float[] duck)
    {
        string text = "";
        for (int q = 0; q < 4; q++)
        {
            double d = 0, m = 0, l = 0; int n = N / 4;
            for (int i = q * n; i < (q + 1) * n; i++) { d += Drum.L[i] * Drum.L[i]; double a = Music.L[i] * duck[i]; m += a * a; l += Lead.L[i] * Lead.L[i]; }
            text += string.Format("  [북 {0:0.00} 화음 {1:0.00} 가락 {2:0.00}]", Math.Sqrt(d / n), Math.Sqrt(m / n), Math.Sqrt(l / n));
        }
        return text;
    }

    /// 낮은 곳은 조금 덜고 높은 곳은 살려서 맑게. 높은 곳일수록 양옆으로 넓게
    void Air(float[] L, float[] R)
    {
        Svf a = new Svf(), b = new Svf(), c = new Svf(), d = new Svf();
        for (int lap = 0; lap < 2; lap++)
            for (int i = 0; i < N; i++)
            {
                double m = (L[i] + R[i]) * .5, s = (L[i] - R[i]) * .5;
                a.Run(m, 170, .7); b.Run(m, 3000, .7); c.Run(s, 180, .7); d.Run(s, 3500, .7);
                if (lap == 0) continue;
                m = m - a.Lp * .3 + b.Hp * .75; s = c.Hp * 1.5 + d.Hp * .7;
                L[i] = (float)(m + s); R[i] = (float)(m - s);
            }
    }

    void High(float[] x)
    {
        Svf f = new Svf();
        for (int lap = 0; lap < 2; lap++)
            for (int i = 0; i < N; i++) { f.Run(x[i], 30, .7); if (lap == 1) x[i] = (float)f.Hp; }
    }

    /// 튀어나온 곳만 미리 보고 눌러 준다. 눌러 준 뒤의 크기를 돌려준다
    double Limit(float[] L, float[] R, double gain, bool keep)
    {
        const double TOP = .93; const int AHEAD = 96;
        double g = 1, sum = 0, up = 1 - Math.Exp(-1.0 / (.09 * SR)), down = 1 - Math.Exp(-1.0 / 30);
        float[] want = new float[N];
        for (int i = 0; i < N; i++) { double m = Math.Max(Math.Abs(L[i]), Math.Abs(R[i])) * gain; want[i] = (float)(m > TOP ? TOP / m : 1); }
        float[] low = new float[N];
        LinkedList<int> q = new LinkedList<int>();
        for (int i = N + AHEAD - 1; i >= 0; i--)
        {
            float v = want[i % N];
            while (q.Count > 0 && want[q.Last.Value % N] >= v) q.RemoveLast();
            q.AddLast(i);
            while (q.First.Value >= i + AHEAD) q.RemoveFirst();
            if (i < N) low[i] = want[q.First.Value % N];
        }
        for (int lap = 0; lap < 2; lap++)
            for (int i = 0; i < N; i++)
            {
                g += (low[i] - g) * (low[i] < g ? down : up);
                if (lap == 0) continue;
                double a = Soft(L[i] * gain * g), b = Soft(R[i] * gain * g);
                sum += a * a + b * b;
                if (keep) { L[i] = (float)a; R[i] = (float)b; }
            }
        return Math.Sqrt(sum / (2 * N));
    }

    static double Soft(double x) { double a = Math.Abs(x); return a < .8 ? x : Math.Sign(x) * (.8 + .18 * Math.Tanh((a - .8) / .18)); }

    void Write(string path, float[] L, float[] R)
    {
        using (BinaryWriter w = new BinaryWriter(File.Create(path)))
        {
            w.Write(new char[] { 'R', 'I', 'F', 'F' }); w.Write(36 + N * 4); w.Write(new char[] { 'W', 'A', 'V', 'E', 'f', 'm', 't', ' ' });
            w.Write(16); w.Write((short)1); w.Write((short)2); w.Write(SR); w.Write(SR * 4); w.Write((short)4); w.Write((short)16);
            w.Write(new char[] { 'd', 'a', 't', 'a' }); w.Write(N * 4);
            byte[] data = new byte[N * 4];
            for (int i = 0; i < N; i++)
            {
                short a = (short)(L[i] * 32000), b = (short)(R[i] * 32000);
                data[i * 4] = (byte)a; data[i * 4 + 1] = (byte)(a >> 8); data[i * 4 + 2] = (byte)b; data[i * 4 + 3] = (byte)(b >> 8);
            }
            w.Write(data);
        }
        double top = 0, all = 0, low = 0, mid = 0, high = 0, side = 0, mono = 0; Svf x1 = new Svf(), x2 = new Svf();
        for (int i = 0; i < N; i++)
        {
            double m = (L[i] + R[i]) * .5, s = (L[i] - R[i]) * .5; top = Math.Max(top, Math.Max(Math.Abs(L[i]), Math.Abs(R[i]))); all += m * m + s * s; side += s * s; mono += m * m;
            x1.Run(m, 200, .7); x2.Run(m, 2500, .7); low += x1.Lp * x1.Lp; high += x2.Hp * x2.Hp; mid += x1.Hp * x1.Hp;
        }
        Console.WriteLine(string.Format("{0,-18} {1,5:0.0}초  크기 {2:0.000}  최대 {3:0.00}  낮은 {4,3:0}%  높은 {5,3:0}%  넓이 {6:0.00}  이음매 {7:0.000}", Path.GetFileNameWithoutExtension(path), N / (double)SR, Math.Sqrt(all / N), top, 100 * low / mono, 100 * high / mono, side / mono, Math.Abs(L[0] - L[N - 1])));
    }
}
