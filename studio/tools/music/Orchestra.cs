// 보스 전용 곡(BossTunes.cs)의 악기. 여기도 음원 파일을 쓰지 않는다.
// 숨과 활로 소리를 끄는 악기는 음마다 따로 만들지 않고 한 숨(Phrase)을 통째로 그린다. 그래야 음과 음이 미끄러지듯 이어진다.
using System;
using System.Collections.Generic;

/// 한 번에 이어서 소리 내는 음들. 시각은 초
class Phrase
{
    public List<double> From = new List<double>(), To = new List<double>(), Midi = new List<double>(), Vol = new List<double>(), Grace = new List<double>();
    public List<string> Word = new List<string>();
    public void Add(double from, double to, double midi, double vol, double grace, string word)
    { From.Add(from); To.Add(to); Midi.Add(midi); Vol.Add(vol); Grace.Add(grace); Word.Add(word); }
    public double End { get { return To[To.Count - 1]; } }
}

/// 연주하는 버릇: 음을 여는 빠르기, 음 사이가 파이는 깊이, 미끄러짐, 밀어 올림, 떨림
class Manner
{
    public double Attack = .02, Release = .1, Dip = .5, Hole = .03, Glide = .012, Scoop = 0, ScoopTime = .05, Rate = 5.6, Depth = .15, Late = .16, Grow = .25, Keep = .8, Fall = .25;
    public static Manner Of(string kind)
    {
        switch (kind)
        {
            case "violin": return new Manner { Attack = .045, Release = .16, Dip = .3, Hole = .03, Glide = .022, Scoop = -.35, Rate = 5.9, Depth = .26, Late = .1, Keep = .92 };
            case "fiddle": return new Manner { Attack = .014, Release = .07, Dip = .55, Hole = .022, Glide = .008, Scoop = -.3, ScoopTime = .03, Rate = 6.1, Depth = .14, Late = .16, Keep = .75, Fall = .12 };
            case "strings": return new Manner { Attack = .07, Release = .3, Dip = .25, Hole = .04, Glide = .02, Rate = 5.4, Depth = .16, Late = .1, Keep = .95 };
            case "spic": return new Manner { Attack = .006, Release = .09, Dip = .8, Hole = .02, Glide = .002, Depth = 0, Keep = .25, Fall = .06 };
            case "trumpet": return new Manner { Attack = .018, Release = .08, Dip = .7, Hole = .022, Glide = .008, Scoop = -.6, ScoopTime = .022, Rate = 5.7, Depth = .17, Late = .2, Keep = .8, Fall = .12 };
            case "brass": return new Manner { Attack = .026, Release = .11, Dip = .75, Hole = .026, Glide = .01, Scoop = -.5, ScoopTime = .03, Rate = 5, Depth = .07, Late = .25, Keep = .8, Fall = .14 };
            case "low": return new Manner { Attack = .03, Release = .13, Dip = .75, Hole = .03, Glide = .012, Scoop = -.4, ScoopTime = .035, Depth = .03, Keep = .78, Fall = .16 };
            case "horn": return new Manner { Attack = .055, Release = .2, Dip = .45, Hole = .04, Glide = .02, Scoop = -.3, Rate = 5, Depth = .06, Late = .25, Keep = .9 };
            case "sax": return new Manner { Attack = .022, Release = .1, Dip = .42, Hole = .025, Glide = .02, Scoop = -1.3, ScoopTime = .045, Rate = 5.3, Depth = .24, Late = .2, Grow = .3, Keep = .85, Fall = .2 };
            case "flute": return new Manner { Attack = .03, Release = .1, Dip = .5, Hole = .02, Glide = .01, Scoop = -.4, ScoopTime = .025, Rate = 5.4, Depth = .13, Late = .15, Keep = .88 };
            case "fue": return new Manner { Attack = .02, Release = .13, Dip = .35, Hole = .02, Glide = .03, Scoop = -1.1, ScoopTime = .06, Rate = 5.1, Depth = .34, Late = .22, Grow = .4, Keep = .9 };
            case "guitar": return new Manner { Attack = .003, Release = .07, Dip = .3, Hole = .012, Glide = .01, Scoop = -.9, ScoopTime = .03, Rate = 6, Depth = .3, Late = .17, Grow = .2, Keep = .85, Fall = .3 };
            case "siren": return new Manner { Attack = .06, Release = .35, Dip = .15, Hole = .05, Glide = .035, Scoop = -.8, ScoopTime = .06, Rate = 5.2, Depth = .24, Late = .12, Grow = .35, Keep = .95 };
            case "whale": return new Manner { Attack = .35, Release = .9, Dip = 0, Glide = .22, Scoop = -4, ScoopTime = .3, Rate = 3.1, Depth = .3, Late = .3, Grow = .6, Keep = 1 };
            case "synth": return new Manner { Attack = .004, Release = .06, Dip = .3, Hole = .012, Glide = .012, Scoop = -.8, ScoopTime = .016, Rate = 5.9, Depth = .13, Late = .18, Keep = .74, Fall = .16 };
            default: return new Manner { Attack = .05, Release = .22, Dip = .3, Hole = .03, Glide = .02, Scoop = -.25, Rate = 5.3, Depth = .2, Late = .16, Grow = .3, Keep = .95 }; // 합창
        }
    }
}

/// 한 사람이 한 숨에 그리는 높이와 세기
class Curve
{
    public float[] F, A, Age; public int[] At;
    public Curve(Phrase p, Manner m, double shift, double late, Random rng)
    {
        int n = (int)((p.End + m.Release + late + .01) * Song.SR); if (n < 64) n = 64;
        F = new float[n]; A = new float[n]; Age = new float[n]; At = new int[n];
        double note = p.Midi[0], level = 0, wave = rng.NextDouble() * 6.28, drift = 0, goal = 0, rate = m.Rate * (.94 + .12 * rng.NextDouble());
        double soft = 1 - Math.Exp(-1.0 / (.0025 * Song.SR)), slide = 1 - Math.Exp(-1.0 / (m.Glide * Song.SR));
        int k = 0;
        for (int i = 0; i < n; i++)
        {
            double t = i / (double)Song.SR - late;
            while (k + 1 < p.From.Count && t >= p.From[k + 1]) k++;
            double age = Math.Max(0, t - p.From[k]), all = t - p.From[0];
            double want = p.Midi[k];
            if (p.Grace[k] != 0 && age < .05) want += p.Grace[k];
            note += (want - note) * slide;
            if (i % 2200 == 0) goal = (rng.NextDouble() - .5) * .07;
            drift += (goal - drift) * .0004;
            double sway = Math.Max(0, Math.Min(1, (age - m.Late) / m.Grow));
            wave += 2 * Math.PI * rate / Song.SR;
            double scoop = m.Scoop * Math.Exp(-age / m.ScoopTime) * (k == 0 ? 1 : .3);
            F[i] = (float)Song.Hz(note + shift + drift + scoop + sway * m.Depth * Math.Sin(wave));
            double a = 0;
            if (all >= 0)
            {
                a = p.Vol[k] * (m.Keep + (1 - m.Keep) * Math.Exp(-age / m.Fall));
                if (all < m.Attack) { double s = Math.Sin(all / m.Attack * Math.PI / 2); a *= s * s; }
                if (k > 0) a *= 1 - m.Dip * Math.Exp(-age / m.Hole);
                double over = t - p.To[k];
                if (over > 0) a *= Math.Exp(-over * 4 / m.Release) * Math.Max(0, 1 - over / m.Release);
            }
            level += (a - level) * soft;
            A[i] = (float)level; Age[i] = (float)age; At[i] = k;
        }
        for (int i = 1; i <= 200 && i <= n; i++) A[n - i] *= i / 200f;
    }
}

/// 값을 미리 셈해 두는 거르개. 빨리 움직이지 않는 곳에 쓴다
struct Fil
{
    double g, k, m, a, b; public double Lp, Bp, Hp;
    public void Set(double hz, double res) { g = Math.Tan(Math.PI * Math.Max(20, Math.Min(hz, 19000)) / Song.SR); k = 1 / res; m = 1 / (1 + g * (g + k)); }
    /// Bp는 가운데가 꼭 1배가 되게 맞춘 띠
    public double Run(double x) { double h = (x - (g + k) * a - b) * m, v = g * h + a, l = g * v + b; a = g * h + v; b = g * v + l; Hp = h; Bp = v * k; Lp = l; return l; }
}

partial class Song
{
    // ---- 숨과 활 ----

    public static bool Sings(string kind) { return kind == "violin" || kind == "fiddle" || kind == "strings" || kind == "spic" || kind == "trumpet" || kind == "brass" || kind == "low" || kind == "horn" || kind == "sax" || kind == "flute2" || kind == "fue" || kind == "guitar" || kind == "siren" || kind == "whale" || kind == "synth" || kind.StartsWith("choir"); }

    public Clip Sing(string kind, Phrase p)
    {
        switch (kind)
        {
            case "violin": return Bow(p, "violin", 1, 0, 0, 3600, .035);
            case "fiddle": return Bow(p, "fiddle", 1, 0, 0, 4200, .07);
            case "strings": return Bow(p, "strings", 7, .1, .022, 3000, .02);
            case "spic": return Bow(p, "spic", 5, .09, .008, 3600, .06);
            case "trumpet": return Horns(p, "trumpet", 2, .035, .008, 2.2, 7.5, 1350, 1.0);
            case "brass": return Horns(p, "brass", 4, .06, .012, 1.8, 7.5, 1150, .8);
            case "low": return Horns(p, "low", 3, .05, .012, 2.2, 13, 620, .8);
            case "horn": return Horns(p, "horn", 3, .05, .02, 1.4, 3.6, 460, .7);
            case "sax": return Reed(p);
            case "flute2": return Pipe(p, "flute", .34, .16, .1);
            case "fue": return Pipe(p, "fue", .55, .22, .2);
            case "guitar": return Shred(p);
            case "siren": return Siren(p, "siren");
            case "whale": return Siren(p, "whale");
            case "synth": return Synthe(p);
            default: return Choir(p, kind);
        }
    }

    /// 여러 사람의 소리 바탕을 왼쪽과 오른쪽에 나누어 더한다. 사람마다 높이, 떨림, 들어오는 때가 조금씩 다르다
    Curve Crowd(Phrase p, Manner m, int n, double cents, double late, double buzz, out float[] L, out float[] R)
    {
        Curve mid = new Curve(p, m, 0, late * .5, Rng);
        L = new float[mid.F.Length]; R = new float[mid.F.Length];
        for (int k = 0; k < n; k++)
        {
            Curve c = n == 1 ? mid : new Curve(p, m, n == 1 ? 0 : cents * (2.0 * k / (n - 1) - 1), late * Rng.NextDouble(), Rng);
            double pan = n == 1 ? .5 : .15 + .7 * ((k * 2 + 1) % n) / Math.Max(1, n - 1.0), q = Rng.NextDouble(), gain = 1 / Math.Sqrt(n);
            float pl = (float)(Math.Cos(pan * Math.PI / 2) * gain * 1.2), pr = (float)(Math.Sin(pan * Math.PI / 2) * gain * 1.2);
            int long_ = Math.Min(c.F.Length, L.Length);
            for (int i = 0; i < long_; i++)
            {
                double d = c.F[i] / SR, x = Saw(q, d); if (buzz > 0) x = x * (1 - buzz) + Pulse(q, d, .28) * buzz;
                q += d; if (q >= 1) q -= 1;
                float v = (float)(x * c.A[i]); L[i] += v * pl; R[i] += v * pr;
            }
        }
        return mid;
    }

    /// 활로 켜는 현. 통의 울림이 배음을 골라 키우고 활이 긁는 소리가 섞인다
    Clip Bow(Phrase p, string kind, int n, double cents, double late, double open, double hiss)
    {
        float[][] x = new float[2][]; Curve c = Crowd(p, Manner.Of(kind), n, cents, late, 0, out x[0], out x[1]);
        Clip o = new Clip((c.F.Length + 1) / (double)SR);
        double[] at = { 285, 455, 1080, 2500 }, q = { 5, 5, 2.2, 1.6 }, g = { .5, .55, .5, .28 };
        for (int s = 0; s < 2; s++)
        {
            Fil low = new Fil(), low2 = new Fil(), air = new Fil(); Fil[] body = new Fil[4]; float[] y = s == 0 ? o.L : o.R;
            for (int k = 0; k < 4; k++) body[k].Set(at[k] * (s == 0 ? .985 : 1.02), q[k]);
            air.Set(3400, .8);
            for (int i = 0; i < c.F.Length; i++)
            {
                if (i % 16 == 0) { double cut = c.F[i] * 1.5 + open * (.35 + .65 * c.A[i]) * (1 + .7 * Math.Exp(-c.Age[i] * 26)); low.Set(cut, .75); low2.Set(cut * 1.7, .7); }
                low.Run(x[s][i]); low2.Run(low.Lp);
                double v = low2.Lp * .6, w = v;
                for (int k = 0; k < 4; k++) { body[k].Run(v); w += body[k].Bp * g[k] * 1.6; }
                air.Run(White());
                y[i] = (float)(w + air.Bp * c.A[i] * hiss * (.4 + 1.6 * Math.Exp(-c.Age[i] * 30)));
            }
        }
        return o;
    }

    /// 금관. 세게 불수록 밝아지고, 음의 처음에 입술이 터지는 빛이 있다
    Clip Horns(Phrase p, string kind, int n, double cents, double late, double dark, double bright, double bell, double push)
    {
        float[][] x = new float[2][]; Curve c = Crowd(p, Manner.Of(kind), n, cents, late, .25, out x[0], out x[1]);
        Clip o = new Clip((c.F.Length + 1) / (double)SR);
        for (int s = 0; s < 2; s++)
        {
            Fil a = new Fil(), b = new Fil(), f1 = new Fil(), f2 = new Fil(), hp = new Fil(); float[] y = s == 0 ? o.L : o.R;
            f1.Set(bell, 1.5); f2.Set(bell * 1.9, 2); hp.Set(kind == "low" ? 55 : 130, .7);
            for (int i = 0; i < c.F.Length; i++)
            {
                if (i % 16 == 0)
                {
                    double e = Math.Min(1.3, c.A[i]), cut = c.F[i] * (dark + bright * Math.Pow(e, 1.4) * (.62 + .7 * Math.Exp(-c.Age[i] * 15)));
                    a.Set(Math.Min(cut, 7500), .8); b.Set(Math.Min(cut * 1.25, 8500), .7);
                }
                a.Run(x[s][i]); b.Run(a.Lp); f1.Run(b.Lp); f2.Run(b.Lp);
                hp.Run(Math.Tanh((b.Lp + f1.Bp * .7 + f2.Bp * .3) * (1 + push)) / (1 + push * .6));
                y[i] = (float)(hp.Hp * .75);
            }
        }
        return o;
    }

    /// 색소폰. 원뿔 관의 코 막힌 울림, 숨소리, 세게 불 때의 갈라짐
    Clip Reed(Phrase p)
    {
        float[] x, z; Curve c = Crowd(p, Manner.Of("sax"), 1, 0, 0, .35, out x, out z);
        Clip o = new Clip((c.F.Length + 1) / (double)SR);
        Fil a = new Fil(), f1 = new Fil(), f2 = new Fil(), f3 = new Fil(), air = new Fil(), hp = new Fil();
        f1.Set(560, 2.2); f2.Set(1180, 2.6); f3.Set(2350, 2.6); air.Set(2600, .8); hp.Set(120, .7);
        double g = 0;
        for (int i = 0; i < c.F.Length; i++)
        {
            double e = c.A[i], hot = Math.Max(0, e - .85);
            if (i % 16 == 0) a.Set(700 + 4300 * e * (1 + .5 * Math.Exp(-c.Age[i] * 18)), .9);
            g += 2 * Math.PI * 94 / SR;
            double rough = 1 - (.12 + 1.2 * Math.Min(.4, hot)) * Math.Exp(-c.Age[i] * 7) * (.5 + .5 * Math.Sin(g));
            a.Run(x[i] * rough * 1.7); double u = a.Lp; f1.Run(u); f2.Run(u); f3.Run(u); air.Run(White());
            hp.Run(Math.Tanh((u * .32 + f1.Bp * 1.0 + f2.Bp * .75 + f3.Bp * .34) * 1.3) + air.Bp * e * (.035 + .14 * Math.Exp(-c.Age[i] * 28)));
            double v = hp.Hp * .75; o.L[i] = (float)v; o.R[i] = (float)v;
        }
        return o;
    }

    /// 피리. fue는 숨이 거칠고 음을 꺾어 올린다
    Clip Pipe(Phrase p, string kind, double second, double third, double breath)
    {
        Curve c = new Curve(p, Manner.Of(kind), 0, 0, Rng); Clip o = new Clip((c.F.Length + 1) / (double)SR);
        Fil air = new Fil(), chiff = new Fil(); double q = 0; chiff.Set(2400, 1.2);
        for (int i = 0; i < c.F.Length; i++)
        {
            q += c.F[i] / SR; if (q >= 1) q -= 1;
            double a = q * 2 * Math.PI, e = c.A[i], w = White();
            if (i % 32 == 0) air.Set(c.F[i] * 2, 2.2);
            air.Run(w); chiff.Run(w);
            double v = Math.Sin(a) + second * e * Math.Sin(2 * a + .4) + third * e * e * Math.Sin(3 * a) + .06 * Math.Sin(4 * a) + .035 * e * Math.Sin(5 * a);
            v = v * .55 * e + (air.Bp * breath * 1.5 + chiff.Bp * breath * 2.5 * Math.Exp(-c.Age[i] * 45)) * e;
            o.L[i] = o.R[i] = (float)v;
        }
        return o;
    }

    /// 바다의 목소리. 둥근 소리가 길게 미끄러진다
    Clip Siren(Phrase p, string kind)
    {
        Clip o = null; bool deep = kind == "whale";
        for (int s = -1; s <= 1; s += 2)
        {
            Curve c = new Curve(p, Manner.Of(kind), s * .045, 0, Rng); if (o == null) o = new Clip((c.F.Length + 1) / (double)SR);
            float[] near = s < 0 ? o.L : o.R, far = s < 0 ? o.R : o.L; double q = 0, w = 0; Fil f = new Fil(), air = new Fil(); f.Set(deep ? 520 : 1250, 1.6); air.Set(1900, 1);
            for (int i = 0; i < c.F.Length; i++)
            {
                double d = c.F[i] / SR; q += d; if (q >= 1) q -= 1; w += 2 * Math.PI * .23 / SR;
                double a = q * 2 * Math.PI, e = c.A[i]; f.Run(Saw(q, d)); air.Run(White());
                double v = (Math.Sin(a + .5 * Math.Sin(a * 2) * e) * .62 + f.Bp * (deep ? .5 : .34) + .12 * Math.Sin(3 * a) * e + air.Bp * .035) * e * .6;
                near[i] += (float)(v * (.8 + .2 * Math.Sin(w))); far[i] += (float)(v * .4);
            }
        }
        return o;
    }

    /// 두꺼운 톱니 가락(퓨처 베이스의 앞소리)
    Clip Synthe(Phrase p)
    {
        Clip o = null; double[] cents = { 0, -.1, .11, -.2, .19 };
        Fil[] f = new Fil[2];
        for (int k = 0; k < 5; k++)
        {
            Curve c = new Curve(p, Manner.Of("synth"), cents[k], 0, Rng); if (o == null) o = new Clip((c.F.Length + 1) / (double)SR);
            double q = Rng.NextDouble(), pan = k == 0 ? .5 : k % 2 == 0 ? .85 : .15, l = 1 - pan, r = pan;
            for (int i = 0; i < c.F.Length; i++) { double d = c.F[i] / SR, v = Saw(q, d) * c.A[i] * .4; q += d; if (q >= 1) q -= 1; o.L[i] += (float)(v * l); o.R[i] += (float)(v * r); if (k == 4) { if (i % 16 == 0) { double cut = 2300 + 4200 * Math.Exp(-c.Age[i] * 9); f[0].Set(cut, .9); f[1].Set(cut, .9); } o.L[i] = (float)f[0].Run(o.L[i]); o.R[i] = (float)f[1].Run(o.R[i]); } }
        }
        return o;
    }

    // ---- 합창 ----

    // 모음마다 다섯 울림의 [자리, 크기(dB), 너비]. 높은 목소리와 낮은 목소리의 목의 길이가 다르다
    static readonly Dictionary<char, double[]> HIGH = new Dictionary<char, double[]> {
        { 'a', new double[] { 800,0,120, 1200,-5,140, 2900,-22,220, 3900,-22,240, 4950,-40,280 } }, { 'e', new double[] { 420,0,100, 2000,-14,160, 2800,-17,220, 3600,-32,240, 4950,-46,300 } },
        { 'i', new double[] { 320,0,100, 2140,-15,160, 2950,-24,220, 3900,-28,240, 4950,-44,300 } }, { 'o', new double[] { 480,0,110, 880,-8,130, 2830,-24,220, 3800,-26,240, 4950,-50,300 } }, { 'u', new double[] { 360,0,100, 740,-12,120, 2700,-32,240, 3800,-38,260, 4950,-56,300 } } };
    static readonly Dictionary<char, double[]> LOW = new Dictionary<char, double[]> {
        { 'a', new double[] { 640,0,110, 1070,-5,130, 2450,-13,190, 2750,-14,200, 3250,-24,240 } }, { 'e', new double[] { 400,0,100, 1660,-11,140, 2450,-13,190, 2850,-16,200, 3400,-22,240 } },
        { 'i', new double[] { 280,0,90, 1800,-17,140, 2650,-18,190, 3100,-22,200, 3400,-28,240 } }, { 'o', new double[] { 410,0,100, 780,-8,120, 2450,-20,190, 2700,-20,200, 2950,-30,240 } }, { 'u', new double[] { 350,0,90, 620,-13,110, 2450,-26,190, 2750,-26,200, 3000,-34,240 } } };
    // 닿소리: [소리의 자리, 너비, 길이, 크기, 그동안 목소리의 크기]
    static readonly Dictionary<char, double[]> TONGUE = new Dictionary<char, double[]> {
        { 't', new double[] { 3800,1.2,.03,.55,.0 } }, { 'k', new double[] { 1900,2,.038,.6,.0 } }, { 'c', new double[] { 1900,2,.038,.6,.0 } }, { 'q', new double[] { 1500,2,.04,.6,.0 } }, { 'p', new double[] { 900,1.2,.028,.6,.0 } },
        { 'd', new double[] { 2800,1.2,.024,.3,.15 } }, { 'b', new double[] { 600,1.2,.022,.3,.15 } }, { 'g', new double[] { 1500,2,.026,.3,.15 } }, { 's', new double[] { 6200,1,.085,.3,.04 } }, { 'x', new double[] { 5200,1,.09,.3,.02 } },
        { 'f', new double[] { 4600,.6,.07,.16,.05 } }, { 'v', new double[] { 3000,.6,.05,.08,.45 } }, { 'm', new double[] { 0,1,.075,0,.42 } }, { 'n', new double[] { 0,1,.065,0,.42 } }, { 'l', new double[] { 0,1,.05,0,.6 } }, { 'r', new double[] { 0,1,.055,0,.7 } }, { 'j', new double[] { 0,1,.05,0,.7 } } };

    /// 합창 한 성부. kind는 choirS, choirA, choirT, choirB. 음절의 닿소리와 홀소리를 목의 울림으로 흉내 낸다
    Clip Choir(Phrase p, string kind)
    {
        char part = kind.Length > 5 ? kind[5] : 'S'; bool high = part == 'S' || part == 'A';
        float[][] x = new float[2][]; Curve c = Crowd(p, Manner.Of("choir"), 6, .13, .028, 0, out x[0], out x[1]);
        Dictionary<char, double[]> table = high ? HIGH : LOW; double size = part == 'A' ? .95 : part == 'T' ? 1.05 : 1;
        int words = p.Word.Count; char[] vowel = new char[words], front = new char[words];
        for (int k = 0; k < words; k++)
        {
            string w = string.IsNullOrEmpty(p.Word[k]) ? (k > 0 ? "" + vowel[k - 1] : "a") : p.Word[k];
            front[k] = w[0]; vowel[k] = 'a'; foreach (char ch in w) if (table.ContainsKey(ch)) { vowel[k] = ch; break; }
        }
        Clip o = new Clip((c.F.Length + 1) / (double)SR);
        for (int s = 0; s < 2; s++)
        {
            Fil[] f = new Fil[5]; Fil tilt = new Fil(), noise = new Fil(), hp = new Fil(); tilt.Set(high ? 4200 : 3200, .6); hp.Set(high ? 160 : 75, .7);
            double[] hz = new double[5], amp = new double[5]; double voice = 1; float[] y = s == 0 ? o.L : o.R; int last = -1; double[] tongue = null;
            for (int i = 0; i < c.F.Length; i++)
            {
                int k = c.At[i]; double age = c.Age[i];
                if (k != last) { last = k; tongue = TONGUE.ContainsKey(front[k]) ? TONGUE[front[k]] : null; if (tongue != null && tongue[0] > 0) noise.Set(tongue[0], tongue[1]); }
                bool shut = tongue != null && age < tongue[2];
                if (i % 16 == 0)
                {
                    double[] v = table[vowel[k]]; bool hum = shut && (front[k] == 'm' || front[k] == 'n'), side = shut && (front[k] == 'l' || front[k] == 'r' || front[k] == 'j');
                    for (int j = 0; j < 5; j++)
                    {
                        // 톱니 바탕은 위로 갈수록 여려지므로 위의 울림을 그만큼 키운다
                        double h = v[j * 3] * size, a = Math.Pow(10, v[j * 3 + 1] / 20) * Math.Pow(v[j * 3] / v[0], .6);
                        if (hum) { h = j == 0 ? 270 : h; a *= j == 0 ? 1 : .22; } if (side) { h = j == 0 ? 340 : j == 1 ? 1250 : h; a *= j == 0 ? 1 : .5; }
                        if (j == 0) h = Math.Max(h, c.F[i] * 1.03);
                        double go = i == 0 ? 1 : .035; hz[j] += (h - hz[j]) * go; amp[j] += (a - amp[j]) * go;
                        f[j].Set(hz[j] * (s == 0 ? .985 : 1.015), hz[j] / (v[j * 3 + 2] * 1.35));
                    }
                }
                double open = !shut ? 1 : front[k] == 'r' ? .45 + .55 * Math.Abs(Math.Cos(age / tongue[2] * Math.PI * 2)) : tongue[4];
                voice += (open - voice) * .006;
                tilt.Run(x[s][i] * voice); double src = tilt.Lp + White() * .02 * c.A[i], sum = src * .06;
                for (int j = 0; j < 5; j++) { f[j].Run(src); sum += f[j].Bp * amp[j] * (j == 0 ? 1 : 1.35); }
                if (tongue != null && tongue[3] > 0 && age < tongue[2] + .02)
                {
                    noise.Run(White()); double u = age / tongue[2];
                    sum += noise.Bp * tongue[3] * .5 * p.Vol[k] * (tongue[2] > .06 ? Math.Sin(Math.Min(1, u) * Math.PI) : Math.Exp(-u * 2.2) * Math.Min(1, age * 600));
                }
                hp.Run(sum); y[i] = (float)(hp.Hp * 1.1);
            }
        }
        return o;
    }

    // ---- 전기 기타 ----

    /// 앰프와 스피커 통: 세게 찌그러뜨리고 양 끝을 자른다. 두 배로 촘촘히 셈해 거친 찌꺼기를 막는다
    void Amp(double[] x, float[] y, double drive, double dark)
    {
        Fil pre = new Fil(), lo = new Fil(), lo2 = new Fil(), hp = new Fil(), scoop = new Fil(), bite = new Fil(), ds = new Fil();
        pre.Set(150, .7); ds.Set(6500, .7); lo.Set(dark, .8); lo2.Set(dark * 1.25, .7); hp.Set(85, .8); scoop.Set(520, 1.1); bite.Set(1700, 1.2);
        double before = 0;
        for (int i = 0; i < x.Length; i++)
        {
            pre.Run(x[i]); double now = pre.Hp + x[i] * .35, sum = 0;
            for (int k = 0; k < 2; k++)
            {
                double u = (k == 0 ? (before + now) * .5 : now) * drive;
                double a = Math.Tanh(u + .18) - .178; sum += Math.Tanh(a * 2.2);
            }
            before = now; ds.Run(sum * .5); lo.Run(ds.Lp); lo2.Run(lo.Lp); hp.Run(lo2.Lp); scoop.Run(hp.Hp); bite.Run(hp.Hp);
            y[i] = (float)((hp.Hp - scoop.Bp * .35 + bite.Bp * .3) * .5);
        }
    }

    /// 울리는 줄 하나. low는 줄의 어두움(0~.5), ring은 소리가 천에 하나로 줄 때까지의 초, pick은 뜯는 자리
    void Wire(double[] o, double hz, double low, double ring, double pick, double soft, double vol, int from)
    {
        double period = SR / hz; int n = (int)Math.Ceiling(period) + 3; double[] line = new double[n]; double a = 0, mean = 0;
        double keep = Math.Pow(10, -3 * period / SR / ring);
        double[] burst = new double[n]; for (int i = 0; i < n; i++) { a += (White() - a) * soft; burst[i] = a; mean += a / n; }
        int gap = Math.Max(1, (int)(period * pick)); double top = 1e-6;
        for (int i = 0; i < n; i++) { line[i] = burst[i] - mean - .9 * (burst[(i + n - gap) % n] - mean); top += line[i] * line[i]; }
        double gain = .32 / Math.Sqrt(top / n); int w = 0; double last = 0;
        for (int i = from; i < o.Length; i++)
        {
            double at = w - (period - low); while (at < 0) at += n; int k = (int)at; double fr = at - k, x = line[k] * (1 - fr) + line[(k + 1) % n] * fr;
            double y = (x * (1 - low) + last * low) * keep; last = x; line[w] = y; if (++w == n) w = 0;
            o[i] += x * gain * vol;
        }
    }

    /// 파워코드: 밑음, 다섯째, 옥타브의 세 줄을 함께 찌그러뜨린다. 왼쪽과 오른쪽을 따로 친다. mute면 손날로 막는다
    public Clip Power(double midi, double secs, bool mute)
    {
        Clip c = new Clip(secs + .05);
        for (int s = 0; s < 2; s++)
        {
            double[] x = new double[c.Count]; double off = (s == 0 ? -.03 : .035);
            double[] steps = mute ? new double[] { 0, 7 } : new double[] { 0, 7, 12 };
            for (int k = 0; k < steps.Length; k++) Wire(x, Hz(midi + steps[k] + off), mute ? .5 : .3, mute ? .22 : 7, .13, mute ? .45 : .75, 1, (int)(k * .003 * SR) + s * 150);
            Amp(x, s == 0 ? c.L : c.R, mute ? 7 : 11, mute ? 2600 : 3900);
        }
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, g = Math.Min(1, t * 700) * (t > secs ? Math.Max(0, 1 - (t - secs) / .045) : 1) * (mute ? Math.Exp(-t * 7) : .8 + .2 * Math.Exp(-t * 6));
            double m = (c.L[i] + c.R[i]) * .12; c.L[i] = (float)((c.L[i] * .9 + m) * g); c.R[i] = (float)((c.R[i] * .9 + m) * g);
        }
        return c;
    }

    /// 기타 독주. 줄의 톱니를 세게 찌그러뜨려 끝없이 늘어지게 한다
    Clip Shred(Phrase p)
    {
        Curve c = new Curve(p, Manner.Of("guitar"), 0, 0, Rng); Clip o = new Clip((c.F.Length + 1) / (double)SR);
        double[] x = new double[c.F.Length]; double q = 0; Fil f = new Fil(), pick = new Fil(); pick.Set(1800, 1);
        for (int i = 0; i < x.Length; i++)
        {
            double d = c.F[i] / SR, z = q + .17; if (z >= 1) z -= 1;
            if (i % 16 == 0) f.Set(1500 + 2600 * Math.Exp(-c.Age[i] * 5), .8);
            pick.Run(White()); x[i] = f.Run(Saw(q, d) - .75 * Saw(z, d)) * .5 * (.5 + .5 * c.A[i]) + pick.Bp * .5 * Math.Exp(-c.Age[i] * 90);
            q += d; if (q >= 1) q -= 1;
        }
        float[] y = new float[x.Length]; Amp(x, y, 7, 3700);
        for (int i = 0; i < x.Length; i++) { float v = (float)(y[i] * Math.Min(1.1, c.A[i] * 1.15)); o.L[i] = v; o.R[i] = v; }
        return o;
    }

    // ---- 치고 뜯는 악기 ----

    readonly Dictionary<string, Clip> _once = new Dictionary<string, Clip>();

    public Clip Strike(string kind, double midi, double secs, double hard)
    {
        int step = hard > .95 ? 2 : hard > .7 ? 1 : 0;
        bool held = kind == "organ" || kind == "organp";
        string key = kind + midi + ":" + step + ":" + (held ? Math.Round(secs * 200) : 0);
        Clip c; if (_once.TryGetValue(key, out c)) return c;
        double glow = step == 2 ? 1 : step == 1 ? .82 : .62;
        switch (kind)
        {
            case "piano": c = Piano(midi, glow); break;
            case "organ": c = Organ(midi, secs, false); break;
            case "organp": c = Organ(midi, secs, true); break;
            case "lute": c = Plucked(midi, 1.5, .34, 1.7, .22, .5 * glow, 2, new double[] { 210, 4, .7, 420, 4, .5, 980, 3, .3 }, .1, 0); break;
            case "koto2": c = Plucked(midi, 1.9, .2, 2.6, .08, .8 * glow, 1, new double[] { 330, 5, .4, 780, 4, .5, 1500, 3, .25 }, .22, 0); break;
            case "shami": c = Plucked(midi, .7, .24, .62, .06, .95 * glow, 1, new double[] { 420, 3, .7, 1050, 3, .8, 1900, 3, .3 }, .75, .5); break;
            case "harp2": c = Plucked(midi, 2.2, .36, 3.2, .4, .5 * glow, 1, new double[] { 260, 4, .4, 600, 3, .3 }, .05, 0); break;
            case "drop": c = Drip(midi); break;
            case "tubular": c = Bell(midi, 3.4, new double[] { 1, .5, 2, 1, 2.98, .6, 4.03, .45, 5.4, .22, .5, .4 }, 1.1); break;
            case "timp": c = Timpani(midi); break;
            default: return null;
        }
        _once[key] = c; return c;
    }

    /// 피아노. 배음이 조금씩 벌어지고, 처음엔 빨리 나중엔 천천히 사그라든다. 두 줄이 살짝 어긋나 맥놀이가 진다
    Clip Piano(double midi, double glow)
    {
        double secs = Math.Min(3.2, 1.2 + (96 - midi) * .035); Clip c = new Clip(Math.Max(1, secs)); double f0 = Hz(midi), B = .00008 * Math.Pow(2, (midi - 48) / 12), side = Math.Max(-.35, Math.Min(.35, (midi - 66) / 60));
        for (int n = 1; n <= 28; n++)
        {
            double f = f0 * n * Math.Sqrt(1 + B * n * n) / Math.Sqrt(1 + B); if (f > 11000) break;
            double a = Math.Abs(Math.Sin(n * Math.PI / 7.3)) / Math.Pow(n, .75) * Math.Exp(-f / (1700 + 3600 * glow)) * (n == 1 ? 1.25 : 1); if (a < .0008) continue;
            double quick = 2.2 + (midi - 40) * .05 + n * .42, slow = quick * .28;
            for (int s = 0; s < 2; s++)
            {
                double w = 2 * Math.PI * f * (1 + (s == 0 ? -.00022 : .00026)) / SR, k = 2 * Math.Cos(w), y1 = Math.Sin(-w + n * s), y2 = Math.Sin(-2 * w + n * s);
                double e1 = .72, e2 = .28, d1 = Math.Exp(-quick / SR), d2 = Math.Exp(-slow / SR), l = a * (s == 0 ? .7 : .4) * (1 - side * .6), r = a * (s == 0 ? .4 : .7) * (1 + side * .6);
                for (int i = 0; i < c.Count; i++) { double y = k * y1 - y2; y2 = y1; y1 = y; double v = y * (e1 + e2); e1 *= d1; e2 *= d2; c.L[i] += (float)(v * l); c.R[i] += (float)(v * r); }
            }
        }
        Fil felt = new Fil(), wood = new Fil(); felt.Set(1500, .8); wood.Set(190, 2);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, w = White(); felt.Run(w); wood.Run(w);
            double knock = felt.Bp * .22 * glow * Math.Exp(-t * 130) + wood.Bp * .5 * Math.Exp(-t * 45), e = Math.Min(1, t * 1400) * Math.Min(1, (c.Count - i) / 900.0);
            c.L[i] = (float)((c.L[i] + knock) * e * .55); c.R[i] = (float)((c.R[i] + knock) * e * .55);
        }
        return c;
    }

    /// 파이프 오르간. 길이가 다른 관들이 한꺼번에 운다. pedal이면 한 옥타브 아래의 큰 관까지
    Clip Organ(double midi, double secs, bool pedal)
    {
        Clip c = new Clip(secs + .28); double f0 = Hz(midi);
        double[] pipe = pedal ? new double[] { .5, .75, 1, .9, 1.5, .3, 2, .5, 3, .22, 4, .22, 6, .1 } : new double[] { .5, .32, 1, .8, 2, .55, 3, .3, 4, .34, 5, .1, 6, .16, 8, .16, 12, .06 };
        for (int r = 0; r < pipe.Length; r += 2)
            for (int h = 1; h <= 4; h++)
            {
                double f = f0 * pipe[r] * h * (1 + (Rng.NextDouble() - .5) * .0011); if (f > 9000) break;
                double a = pipe[r + 1] * (h == 1 ? 1 : h == 2 ? .34 : h == 3 ? .24 : .08), w = 2 * Math.PI * f / SR, k = 2 * Math.Cos(w), z = Rng.NextDouble() * 6.28, y1 = Math.Sin(z - w), y2 = Math.Sin(z - 2 * w), pan = Rng.NextDouble();
                double rise = 1 / ((pipe[r] < 1 ? .05 : .022) * SR);
                for (int i = 0; i < c.Count; i++) { double y = k * y1 - y2; y2 = y1; y1 = y; double v = y * a * Math.Min(1, i * rise); c.L[i] += (float)(v * (1.2 - pan * .8)); c.R[i] += (float)(v * (.4 + pan * .8)); }
            }
        Fil chiff = new Fil(); chiff.Set(Math.Min(3000, f0 * 3), 2.5);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, e = t > secs ? Math.Exp(-(t - secs) * 16) * Math.Max(0, 1 - (t - secs) / .28) : 1; chiff.Run(White());
            double b = chiff.Bp * (.5 * Math.Exp(-t * 40) + .015); c.L[i] = (float)((c.L[i] + b) * e * .22); c.R[i] = (float)((c.R[i] + b) * e * .22);
        }
        return c;
    }

    /// 뜯는 현. body는 통의 [자리, 좁기, 크기], thump는 채가 닿는 소리, buzz는 줄이 떨며 닿는 소리
    Clip Plucked(double midi, double secs, double low, double ring, double pick, double soft, int wires, double[] body, double thump, double buzz)
    {
        Clip c = new Clip(secs); double[] x = new double[c.Count], y = new double[c.Count]; double hz = Hz(midi), scale = Math.Pow(2, (60 - midi) / 24);
        Wire(x, hz * (wires > 1 ? .9994 : 1), low, ring * scale, pick, soft, 1, 0); if (wires > 1) Wire(y, hz * 1.0013, low, ring * scale, pick * 1.3, soft, .8, (int)(.006 * SR));
        Fil[] f = new Fil[body.Length / 3]; for (int k = 0; k < f.Length; k++) f[k].Set(body[k * 3], body[k * 3 + 1]);
        Fil skin = new Fil(), hp = new Fil(); skin.Set(body[3], 1.1); hp.Set(Math.Min(hz * .7, 300), .7);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, u = x[i] + y[i], v = u; if (buzz > 0) v = v * .7 + buzz * Math.Max(0, Math.Tanh(u * 5) - .25) * .5;
            double w = v; for (int k = 0; k < f.Length; k++) { f[k].Run(v); w += f[k].Bp * body[k * 3 + 2]; }
            skin.Run(White()); hp.Run(w); double e = Math.Min(1, t * 3000) * Math.Min(1, (secs - t) * 10), s = hp.Hp + skin.Bp * thump * Math.Exp(-t * 70);
            c.L[i] = (float)((s + (x[i] - y[i]) * .3 * (wires - 1)) * e * .7); c.R[i] = (float)((s - (x[i] - y[i]) * .3 * (wires - 1)) * e * .7);
        }
        Level(c, .12); return c;
    }

    /// 뜯은 음마다 크기가 들쭉날쭉하지 않게 맞춘다
    static void Level(Clip c, double want)
    {
        int from = (int)(.015 * SR), to = Math.Min(c.Count, (int)(.28 * SR)); double sum = 0; for (int i = from; i < to; i++) sum += c.L[i] * c.L[i] + c.R[i] * c.R[i];
        float g = (float)(want / Math.Sqrt(sum / (2.0 * (to - from)) + 1e-9)); for (int i = 0; i < c.Count; i++) { c.L[i] = (float)Math.Tanh(c.L[i] * g * 1.1) / 1.1f; c.R[i] = (float)Math.Tanh(c.R[i] * g * 1.1) / 1.1f; }
    }

    /// 물방울. 떨어진 자리에서 높이가 튀어 오르고 유리처럼 맴돈다
    Clip Drip(double midi)
    {
        Clip c = new Clip(1.1); double f = Hz(midi), a = 0, b = 0;
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, d = f * (1 - .22 * Math.Exp(-t * 90)) / SR; a += d; b += d * 2.76;
            double e = Math.Min(1, t * 900) * Math.Min(1, (1.1 - t) * 12), v = Math.Sin(a * 6.28318 + .7 * Math.Sin(a * 12.56637) * Math.Exp(-t * 9)) * Math.Exp(-t * 5.2) + .2 * Math.Sin(b * 6.28318) * Math.Exp(-t * 16);
            double s = .25 * Math.Sin(t * 14); c.L[i] = (float)(v * e * (1 + s) * .55); c.R[i] = (float)(v * e * (1 - s) * .55);
        }
        return c;
    }

    /// 팀파니. 가죽의 울림들이 다섯째와 옥타브로 모여 높이가 들린다
    Clip Timpani(double midi)
    {
        Clip c = new Clip(1.9); double f = Hz(midi); double[] m = { 1, 1, 2.0, 1.504, .62, 2.6, 1.742, .25, 5, 2.0, .42, 3.4, 2.494, .2, 4.4, .6, .35, 7 };
        for (int k = 0; k < m.Length; k += 3)
        {
            double q = 0; for (int i = 0; i < c.Count; i++) { double t = i / (double)SR; q += f * m[k] * (1 + .05 * Math.Exp(-t * 30)) / SR; double v = Math.Sin(q * 6.28318) * m[k + 1] * Math.Exp(-t * m[k + 2]) * .5; c.L[i] += (float)v; c.R[i] += (float)v; }
        }
        Fil h = new Fil(); h.Set(420, .8);
        for (int i = 0; i < c.Count; i++) { double t = i / (double)SR, e = Math.Min(1, t * 900) * Math.Min(1, (1.9 - t) * 8); h.Run(White()); double b = h.Bp * .9 * Math.Exp(-t * 60); c.L[i] = (float)Math.Tanh((c.L[i] + b) * e * 1.2); c.R[i] = (float)Math.Tanh((c.R[i] + b) * e * 1.2); }
        return c;
    }

    // ---- 여러 나라의 북 ----

    static double Metal(double t, double[] hz, double fall) { double v = 0; for (int k = 0; k < hz.Length; k++) v += Math.Sin(t * hz[k] * 6.28318 + k) * Math.Exp(-t * fall * (1 + k * .5)) / (1 + k * .4); return v; }

    Clip Forge(string kind)
    {
        Fil f = new Fil(), g = new Fil(), h = new Fil(); double p = 0; Clip c;
        double long_ = kind == "march" ? .22 : kind == "bodhran" || kind == "bodrim" ? .34 : kind == "tamb" ? .2 : kind == "kane" ? .5 : kind == "clack" ? .12 : kind == "odaiko" ? 1.1 : kind == "gran" ? 1.3 : kind == "brush" ? .24 : kind == "ride" ? .9 : kind == "bubble" ? .14 : kind == "anvil" ? .7 : kind == "stomp" ? .3 : kind == "swell" ? 1.6 : kind == "tick" ? .05 : kind == "gclap" ? .3 : 0;
        if (long_ == 0) return null;
        c = new Clip(long_);
        for (int i = 0; i < c.Count; i++)
        {
            double t = i / (double)SR, v = 0, w = 0, a = White(), b = White();
            switch (kind)
            {
                case "march": // 줄이 팽팽한 행진 북
                    if (i == 0) { f.Set(2300, .7); g.Set(5200, .7); h.Set(5600, .7); }
                    p += (235 + 120 * Math.Exp(-t * 90)) / SR; f.Run(a); g.Run(a); h.Run(b); v = Math.Sin(p * 6.28318) * Math.Exp(-t * 34) * .8 + f.Bp * Math.Exp(-t * 30) * .75; w = v + h.Hp * Math.Exp(-t * 24) * .3; v += g.Hp * Math.Exp(-t * 24) * .3; break;
                case "bodhran": case "bodrim": // 손에 드는 틀북
                    if (i == 0) { f.Set(kind == "bodrim" ? 1300 : 520, 1); }
                    p += ((kind == "bodrim" ? 190 : 88) + 70 * Math.Exp(-t * 38)) / SR; f.Run(a); v = w = Math.Tanh(Math.Sin(p * 6.28318) * Math.Exp(-t * (kind == "bodrim" ? 20 : 11)) * 1.6) * .8 + f.Bp * Math.Exp(-t * 75) * .8; break;
                case "tamb":
                    if (i == 0) { f.Set(7200, 1.3); g.Set(8300, 1.3); }
                    f.Run(a); g.Run(b); { double e = Math.Exp(-t * 26) * (.6 + .4 * Math.Abs(Math.Sin(t * 260))) * Math.Min(1, t * 500); v = f.Bp * e; w = g.Bp * e; } break;
                case "kane": v = w = Metal(t, new double[] { 1730, 2611, 4470, 5920 }, 9) * .34 * Math.Min(1, t * 2000); break; // 손에 드는 작은 징
                case "clack": v = w = (Math.Sin(t * 1380 * 6.28318) + .7 * Math.Sin(t * 2230 * 6.28318)) * Math.Exp(-t * 62) * .5 * Math.Min(1, t * 3000); break;
                case "odaiko":
                    if (i == 0) f.Set(900, .7);
                    p += (54 + 58 * Math.Exp(-t * 26)) / SR; f.Run(a); v = w = Math.Tanh(Math.Sin(p * 6.28318) * Math.Exp(-t * 4.6) * 1.9) * .85 + f.Bp * Math.Exp(-t * 90) * .7; break;
                case "gran":
                    if (i == 0) f.Set(240, .7);
                    p += (42 + 34 * Math.Exp(-t * 18)) / SR; f.Run(a); v = w = Math.Tanh(Math.Sin(p * 6.28318) * Math.Exp(-t * 3.4) * 1.7) * .85 + f.Bp * Math.Exp(-t * 30) * 1.1; break;
                case "brush":
                    if (i == 0) { f.Set(3600, .6); g.Set(4300, .6); }
                    f.Run(a); g.Run(b); { double e = Math.Min(1, t * 45) * Math.Exp(-t * 17) * .8; v = f.Bp * e; w = g.Bp * e; } break;
                case "ride":
                    if (i == 0) { f.Set(6400, .8); g.Set(7000, .8); }
                    f.Run(a); g.Run(b); { double m = Metal(t, new double[] { 3170, 4390, 5870, 7340, 8810 }, 4) * .09, e = (Math.Exp(-t * 26) + .28 * Math.Exp(-t * 4)) * .36; v = m + f.Hp * e; w = m + g.Hp * e; } break;
                case "bubble": p += (420 + 1500 * t / long_) / SR; v = w = Math.Sin(p * 6.28318) * Math.Sin(Math.Min(1, t / long_) * Math.PI) * .6; break;
                case "anvil": // 무쇠를 치는 소리
                    if (i == 0) f.Set(1900, 1);
                    f.Run(a); v = Math.Tanh(Metal(t, new double[] { 611, 977, 1543, 2287, 3390 }, 6) * 1.1) * .5 + f.Bp * Math.Exp(-t * 80) * .6; w = v; break;
                case "stomp":
                    if (i == 0) f.Set(300, .8);
                    p += (62 + 70 * Math.Exp(-t * 40)) / SR; f.Run(a); v = w = Math.Tanh(Math.Sin(p * 6.28318) * Math.Exp(-t * 15) * 1.6) * .8 + f.Bp * Math.Exp(-t * 42); break;
                case "swell":
                    if (i == 0) { f.Set(4600, .6); g.Set(5200, .6); }
                    f.Run(a); g.Run(b); { double u = t / long_, e = u * u * u * Math.Min(1, (long_ - t) * 60) * .6; v = f.Hp * e; w = g.Hp * e; } break;
                case "tick": v = w = Math.Sin(t * 2600 * 6.28318) * Math.Exp(-t * 170) * .6; break;
                default: // 여럿이 치는 손뼉
                    if (i == 0) { f.Set(1500, 1); g.Set(1750, 1); }
                    f.Run(a); g.Run(b); { double e = 0; foreach (double d in new double[] { 0, .009, .017, .028, .036 }) if (t >= d) e += Math.Exp(-(t - d) * 75) * .5; v = f.Bp * e * 1.3; w = g.Bp * e * 1.3; } break;
            }
            double cut = Math.Min(1, (c.Count - i) / 300.0); c.L[i] = (float)(v * cut); c.R[i] = (float)(w * cut);
        }
        return c;
    }

    /// 새 북이 있으면 새 북을, 없으면 옛 북을 친다
    public void Tap(double at, string kind, double vol, double pan)
    {
        Clip c;
        if (!_once.TryGetValue("북" + kind, out c)) { c = Forge(kind); _once["북" + kind] = c; }
        if (c == null) { Hit(at, kind, vol, pan); return; }
        double rev = kind == "gran" || kind == "odaiko" || kind == "anvil" ? .4 : kind == "march" || kind == "gclap" || kind == "clack" || kind == "kane" || kind == "bodrim" ? .25 : kind == "tick" || kind == "ride" ? .06 : .14;
        Put(Drum, at, c, vol, pan, rev, 0);
    }

    /// 정해진 길이에서 손을 뗀다(피아노의 눌림쇠처럼)
    public void Lay(Bus bus, double at, Clip c, double secs, double release, double vol, double pan, double rev, double dly)
    {
        int stop = (int)(secs * SR), tail = (int)(release * SR); if (stop + tail >= c.Count) { Put(bus, at, c, vol, pan, rev, dly); return; }
        Clip d = new Clip((stop + tail) / (double)SR);
        for (int i = 0; i < d.Count; i++) { float g = i < stop ? 1 : (float)Math.Exp(-5.0 * (i - stop) / tail) * (1 - (i - stop) / (float)tail); d.L[i] = c.L[i] * g; d.R[i] = c.R[i] * g; }
        Put(bus, at, d, vol, pan, rev, dly);
    }

    /// 밀려왔다 부서지는 파도. 왼쪽에서 오른쪽으로 지나간다
    public void Surf(double at, double long16, double vol, bool back)
    {
        Clip c = new Clip(long16 * Beat / 4.0 / SR); Fil f = new Fil(), g = new Fil();
        for (int i = 0; i < c.Count; i++)
        {
            double u = i / (double)c.Count, e = u < .6 ? Math.Pow(u / .6, 2.2) : Math.Pow(1 - (u - .6) / .4, 1.6), pan = back ? 1 - u : u;
            if (i % 32 == 0) { double cut = 260 + 3000 * e * e; f.Set(cut, .8); g.Set(cut * 1.1, .8); }
            f.Run(White()); g.Run(White()); c.L[i] = (float)(f.Lp * e * (1.15 - pan * .9)); c.R[i] = (float)(g.Lp * e * (.25 + pan * .9));
        }
        Put(Lead, at, c, vol, 0, .25, 0);
    }

    // ---- 다듬기 ----

    /// Save와 같은 순서로 섞되, 효과음과 경고음이 들어갈 자리(2~5kHz)를 dent만큼 파고 울림을 넓힌다
    public Stats Finish(string path, double loud, double room, double back, double wet, double dent, double tilt = 0)
    {
        int gap = (int)(Beat * .75); float[] dl = new float[N], dr = new float[N]; double la = 0, lb = 0; double[] ra = new double[gap], rb = new double[gap]; int w = 0;
        for (int lap = 0; lap < 2; lap++)
            for (int i = 0; i < N; i++)
            {
                double a = ra[w], b = rb[w]; la += (a - la) * .42; lb += (b - lb) * .42;
                ra[w] = (Dly.L[i] + Dly.R[i]) * .5 + lb * .46; rb[w] = la * .8; if (++w == gap) w = 0;
                if (lap == 1) { dl[i] = (float)a; dr[i] = (float)b; }
            }
        for (int i = 0; i < N; i++) { Rev.L[i] += dl[i] * .3f; Rev.R[i] += dr[i] * .3f; }
        float[] vl = new float[N], vr = new float[N]; Reverb(Rev.L, vl, 0, room, wet); Reverb(Rev.R, vr, 23, room, wet);
        float[] duck = Duck(back), L = new float[N], R = new float[N];
        for (int i = 0; i < N; i++)
        {
            float g = duck[i], h = .55f + .45f * g;
            L[i] = Drum.L[i] + Music.L[i] * g + Lead.L[i] * h + (vl[i] + dl[i]) * h; R[i] = Drum.R[i] + Music.R[i] * g + Lead.R[i] * h + (vr[i] + dr[i]) * h;
        }
        Contour(L, R);
        High(L); High(R); Air(L, R); Dent(L, dent, tilt); Dent(R, dent, tilt);
        double sum = 0; for (int i = 0; i < N; i++) sum += L[i] * L[i] + R[i] * R[i];
        double gain = loud / Math.Sqrt(sum / (2 * N));
        for (int turn = 0; turn < 4; turn++) gain *= loud / Limit(L, R, gain, false);
        Limit(L, R, gain, true); Write(path, L, R);
        return new Stats(this, duck);
    }

    /// 구간의 [처음, 끝, 드롭에 견준 크기(dB)]
    public readonly List<double[]> Shape = new List<double[]>();

    /// 구간마다 크기를 맞춘다. 벌스를 낮춰 두어야 드롭이 터진다
    void Contour(float[] L, float[] R)
    {
        if (Shape.Count == 0) return; double[] now = new double[Shape.Count]; double top = 0; int k = 0;
        for (k = 0; k < now.Length; k++) { int a = (int)(Shape[k][0] * N), b = Math.Min(N, (int)(Shape[k][1] * N)); for (int i = a; i < b; i++) now[k] += L[i] * L[i] + R[i] * R[i]; now[k] = Math.Sqrt(now[k] / (2.0 * (b - a))); if (Shape[k][2] == 0) top = Math.Max(top, now[k]); }
        double g = 1, step = 1 - Math.Exp(-1.0 / (.012 * SR));
        for (int lap = 0; lap < 2; lap++) { k = 0; for (int i = 0; i < N; i++) { while (k + 1 < now.Length && i >= Shape[k + 1][0] * N) k++; g += (top * Math.Pow(10, Shape[k][2] / 20) / now[k] - g) * step; if (lap == 1) { L[i] *= (float)g; R[i] *= (float)g; } } }
    }

    void Dent(float[] x, double amount, double tilt)
    {
        Fil f = new Fil(), h = new Fil(); f.Set(3100, .9); h.Set(1100, .7);
        for (int lap = 0; lap < 2; lap++) for (int i = 0; i < N; i++) { h.Run(x[i]); double v = x[i] + h.Hp * tilt; f.Run(v); if (lap == 1) x[i] = (float)(v - f.Bp * amount); }
    }
}

/// 구간마다 북, 받침, 가락의 크기(귀가 예민한 300~4000Hz만 잰다)
class Stats
{
    public double[] Drum = new double[64], Back = new double[64], Lead = new double[64], Solo = new double[64], Rest = new double[64]; readonly int _n;
    public Stats(Song s, float[] duck)
    {
        _n = s.N; Fil[] a = new Fil[5], b = new Fil[5]; for (int k = 0; k < 5; k++) { a[k].Set(300, .7); b[k].Set(4000, .7); }
        for (int i = 0; i < s.N; i++)
        {
            int q = (int)((long)i * 64 / s.N); double[] x = { s.Drum.L[i] + s.Drum.R[i], (s.Music.L[i] + s.Music.R[i]) * duck[i], (s.Lead.L[i] + s.Lead.R[i]) * (.55 + .45 * duck[i]), 0, 0 };
            x[3] = (s.Mark.L[i] + s.Mark.R[i]) * (.55 + .45 * duck[i]); x[4] = x[0] + x[1] + x[2] - x[3];
            for (int k = 0; k < 5; k++) { a[k].Run(x[k]); b[k].Run(a[k].Hp); double v = b[k].Lp; if (k == 0) Drum[q] += v * v; else if (k == 1) Back[q] += v * v; else if (k == 2) Lead[q] += v * v; else if (k == 3) Solo[q] += v * v; else Rest[q] += v * v; }
        }
    }
    /// from부터 to까지(0~1)에서 으뜸 가락이 나머지 모두보다 몇 dB 큰가
    public double Over(double from, double to)
    {
        double m = 1e-9, l = 1e-9; for (int q = (int)(from * 64); q < (int)Math.Ceiling(to * 64) && q < 64; q++) { m += Rest[q]; l += Solo[q]; }
        return 10 * Math.Log10(l / m);
    }
}
