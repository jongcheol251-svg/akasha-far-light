// 보스 전용 곡의 악보와 편곡. 적는 법은 Score.cs의 머리에 있다. 가락은 모두 새로 지었다.
// 모든 곡의 뼈대는 퓨처 베이스(출렁이는 두꺼운 화음, 차오르기와 터지기, 북에 맞춘 숨)이고, 그 위의 주인공 악기와 박자가 곡마다 다르다.
//
// 새 보스의 곡을 더하는 법: 아래에 곡 하나를 함수로 쓰고 All과 Bake에 이름을 적은 뒤 bake.sh로 굽는다.
// 여러 단계인 곡은 이름 뒤에 _1, _2를 붙여 단계마다 굽는다. 마디 수와 빠르기가 같아야 하고, 화음의 밑음도 되도록 같게 둔다(게임이 함께 틀어 두고 크기만 옮긴다).
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;

static class BossTune
{
    public static readonly string[] All = { "boss_v_starfall", "boss_v_ohsone", "boss_v_treant", "boss_v_inquisitor", "boss_v_vampires_1", "boss_v_vampires_2", "boss_v_fox", "boss_v_final_1", "boss_v_final_2", "boss_v_final_3", "boss_v_final_4", "boss_c_trinity", "boss_c_crab", "boss_c_stag", "boss_c_oni", "boss_c_void" };

    public static void Bake(string name, string folder)
    {
        string path = Path.Combine(folder, name + ".wav"); Score q; Stats s; int stage = name[name.Length - 1] - '0';
        // 챌린지 보스의 곡은 ChallengeTunes.cs에 있다
        if (name.StartsWith("boss_c_")) { q = ChallengeTune.Make(name); s = q.S.Finish(path, .2, .86, .25, 1.05, .32, .2); }
        else if (name == "boss_v_starfall") { q = Starfall(name); s = q.S.Finish(path, .2, .82, .24, 1, .3); }
        else if (name == "boss_v_ohsone") { q = Ohsone(name); s = q.S.Finish(path, .2, .9, .3, 1.15, .25); }
        else if (name == "boss_v_treant") { q = Treant(name); s = q.S.Finish(path, .2, .78, .2, .9, .3); }
        else if (name == "boss_v_inquisitor") { q = Inquisitor(name); s = q.S.Finish(path, .2, .92, .26, 1.2, .35, .6); }
        else if (name.StartsWith("boss_v_vampires")) { q = Vampires(name, stage); s = q.S.Finish(path, stage == 1 ? .19 : .2, .84, .22, 1, .3); }
        else if (name == "boss_v_fox") { q = Fox(name); s = q.S.Finish(path, .2, .82, .22, 1, .45); }
        else { q = Final(name, stage); s = q.S.Finish(path, stage == 1 ? .18 : .2, .9, .26, 1.1, .3, .2); }
        lock (All) { Console.WriteLine(); Console.Write(Meter.Look(path, q, s)); q.Report(path); }
    }

    static string[] R(params string[] rows) { return rows; }

    // ================================================================ 스타폴 시티
    // 전대물의 역공. 왜곡된 기타와 금관이 마단조로 버티다가 후렴에서 사장조로 솟고, 마지막에 마장조로 이긴다
    static Score Starfall(string name)
    {
        Score q = new Score(name, 168, 16, 4, 48, 1, 65);
        q.Chords(0, "Em|D|C|B"); q.Chords(4, "Em|Em|C|D|Em|Em|Am|B7"); q.Chords(12, "Am7|C|D|B7");
        q.Chords(16, "C|D|Bm7|Em7|C|D|G|B7"); q.Chords(24, "Gadd9|D/F#|Em7|Bm7|Cadd9|G/B|Am7|D"); q.Chords(32, "C|D|Em|B7");
        q.Chords(36, "C|D|Bm7|Em7|C|D|G|B7|C|D|E|E");
        q.Section("도입", 0, 4, -3); q.Section("벌스", 4, 8, -3.6); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("브리지", 24, 8, -5); q.Section("빌드업2", 32, 4, -2.6); q.Section("드롭2", 36, 12, 0);

        // 도입: 금관의 부름과 기타의 말발굽
        q.S.Tap(0, "crash", .6, 0); q.S.Tap(0, "gran", .6, 0);
        List<Note> call = q.Line("brass", "B-.BB-e---------|d-.dd-f---------|e-.ee-g---f---e-|f-------^d-------", 0, 1.15, 0, .3, .1, 0, main: true);
        q.Play("trumpet", call, .7, .2, .3, .1); q.Play("low", q.Below(call, 5), .8, -.2, .25);
        q.Power(0, 4, R("x---mmx-mmx-mmmm", "x---mmx-mmx-x-x-"), .62); q.Low(0, 4, R("x---x-x-x-x-x-x-"), .4, .7);
        q.Kick("kick", 0, 4, R("x...x.x...x.x..."), .72, .45); q.Drum("snare", 0, 4, R("....x.......x...", "....x.......x..o", "....x.......x...", "....x..x..x.xxxx"), .6); q.Drum("hat", 0, 4, R("x.x.x.x.x.x.x.x."), .3);

        // 벌스: 손날로 막은 기타 위에서 나팔이 다짐한다
        q.S.Tap(64, "crash", .5, .2);
        List<Note> vow = q.Line("trumpet", "E-E-.E-G-B---A-G|B-----A-G-E-----|E-E-.G-c-B---A-G|A-------F---A---|B-B-.B-d-e---d-B|e-----d-B-G-----|A-A-.c-e-d---c-A|B---^d---f-------", 4, 1.15, .05, .24, .16, main: true);
        q.Play("horn", vow, .75, -.25, .3); q.Play("brass", q.Below(vow.Skip(vow.Count / 2).ToList(), 3), .5, .3, .25);
        q.Power(4, 8, R("m.mmm.mmm.mmm.mm", "m.mmm.mmx--x--x-"), .62); q.Low(4, 8, R("x.xxx.xxx.xxx.xx", "x.xxx.xxx--x--x-"), .36, .8);
        q.Pad("strings", 4, 8, .5, .5, .3); q.Kick("kick", 4, 8, R("x...x.x...x.x...", "x.x...x...x.x.x."), .7, .4); q.Drum("snare", 4, 8, R("....x.......x...", "....x.......x.o.", "....x.......x...", "....x..o.o..x.xx"), .58);
        q.Drum("hat", 4, 8, R("x.x.x.x.x.x.x.x."), .32); q.Comp("brass", 8, 4, R("......x-......x-", "..........x-x-x-"), .55, .1, .25, 0);

        // 빌드업: 한 음씩 딛고 오른다
        List<Note> climb = q.Line("brass", "c-------e-------|e-------g-------|f-------a-------|b-----------....", 12, 1.1, 0, .3, .1, -12, main: true); q.Line("violin", "c-------e-------|e-------g-------|f-------a-------|b-----------....", 12, .7, .3, .3);
        q.Play("strings", q.Below(climb, 3), .7, -.2, .3); q.Power(12, 4, R("x-------x-------", "x-------x-------", "x---x---x---x---", "x-x-x-x-x-x-...."), .5); q.Low(12, 4, R("x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .4, .5);
        q.Kick("kick", 12, 3, R("x...x...x...x..."), .7, .4); q.Rise(12, 4, "snare", .6, .5);

        StarfallDrop(q, 16, 8, false);

        // 브리지: 모두가 숨을 고르고, 호른이 지켜야 할 것을 떠올린다
        q.S.Tap(24 * 16, "crash", .45, -.2); q.S.Sweep(24 * 16, 16, .35, true);
        List<Note> hope = q.Line("horn", "d-----B-G---B---|A-----------D---|G-----F-G---B---|F-----------B---|e-----d-c---e---|d-------B-------|c---d---e---g---|f-----------a---", 24, 1.25, 0, .4, .2, main: true);
        q.Line("violin", "................|................|................|................|g-----f-e---g---|b-------g-------|a---b---c'---e'---|d'-----------f'---", 24, .75, .25, .4, .2);
        q.Pad("strings", 24, 8, .62, .5, .4); q.Pad("soft", 24, 8, .4, .5); q.Arp("piano", 24, 8, new int[] { 0, 2, 4, 3, 5, 4, 2, 3 }, 2, 0, .6, .35, .35, .25); q.Arp("chip12", 28, 4, new int[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 1, 12, .2);
        q.Low(24, 8, R("x-------------x-", "x-------x-----o-"), .42, .2); q.Kick("soft", 24, 8, R("x.........x.....", "x.........x...x."), .66, .3); q.Drum("march", 24, 8, R("....o..oo...o.oo", "....o..oo..oo.rr"), .34); q.Timp(28, 4, R("x...........x.x."), .5);

        // 빌드업: 셋이 함께 외친다
        q.Line("guitar", "e-e-e-g-e-e-g-a-|f-f-f-a-f-f-a-b-|g-g-g-b-g-g-b-c'-|b-b-^d'-b-f'-......", 32, 1.15, .1, .2, .2, main: true); q.Line("brass", "c---c---c---c---|d---d---d---d---|e---e---e---e---|f---f---^d---....", 32, .9, 0, .25, 0, 0, hold: .5);
        q.Line("choirT", "c---c---c---c---|d---d---d---d---|e---e---e---e---|f---f---f---....", 32, .75, 0, .3, 0, -12, hold: .45, words: "he he he he"); q.Power(32, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .55); q.Low(32, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .42, .6);
        q.Kick("kick", 32, 3, R("x...x...x...x..."), .75, .4); q.Drum("gclap", 32, 3, R("....x.......x..."), .5); q.Rise(32, 4, "snare", .62, .45);

        StarfallDrop(q, 36, 12, true);
        return q;
    }

    static void StarfallDrop(Score q, int at, int bars, bool last)
    {
        const string HERO = "e-----d-e-g-----|f-----e-d-A-----|B---d---f---e-d-|e-------B---e-f-|g-----f-e-c-----|f-----g-a---f---|b-------a---g---|f---^d-B-^d---f---";
        string tune = last ? HERO + "|e---g---c'---b-a-|a---f---a---b---|b---------------|b-------^g---e---" : HERO;
        q.S.Tap(at * 16, "crash", .65, 0); q.S.Tap(at * 16, "boom", .45, 0); q.S.Tap(at * 16, "gran", .6, 0);
        List<Note> hero = q.Line("guitar", tune, at, 1.35, -.05, .2, .2, main: true); q.Play("synth", hero, .55, .1, .2, .1); q.Line("brass", tune, at, 1.0, .1, .25, 0, -12);
        q.Play("trumpet", q.Below(hero, 3), last ? .75 : .5, .3, .25); if (last) q.Line("violin", tune, at, .5, -.35, .35, .1, 12);
        q.Stab(at, bars, R("x--x--x-w-------", "x--x--x-x-u-----", "x--x--x-w-------", "x--x--x---v-----"), 1.0, .95, .16); q.Power(at, bars, R("x-----x-x-------", "x-----x---x-----"), .5);
        q.Arp("chip12", at, bars, new int[] { 0, 2, 4, 1, 3, 5, 2, 4 }, 1, 12, .24, .5);
        q.Comp("brass", at + 1, 1, R("..........x-x-x-"), .7, .1, .25, 12); q.Comp("brass", at + 3, 1, R("....x-x-....x-x-"), .6, .1, .25);
        q.Kick("kick", at, bars, last ? R("x...x...x...x...", "x...x...x...x.x.") : R("x..x..x...x.x...", "x..x..x...x...x."), .76, .62); q.Drum("snare", at, bars, R("....x.......x...", "....x.......x..o", "....x.......x...", "....x.......x.xx"), .66); q.Drum("clap", at, bars, R("....x.......x..."), .36);
        q.Drum("open", at, bars, R("..x...x...x...x."), .24); q.Drum("hat", at, bars, R("xoxxxoxxxoxxxoxr"), .24); for (int k = 4; k < bars; k += 4) q.S.Tap((at + k) * 16, "crash", .42, k % 8 == 0 ? .2 : -.2);
        q.Roll("tom", (at + bars - 1) * 16 + 8, 8, 1, .3, .55); q.Timp(at, bars, R("x.......x.......", "x.......x...x.x."), .4);
    }

    // ================================================================ 오숀
    // 햇빛이 드는 바다에서 심해까지. 열두 칸씩 도는 물결이 네 박과 어긋나며 밀려오고, 드롭은 큰 파도처럼 부푼다
    static Score Ohsone(string name)
    {
        Score q = new Score(name, 140, 16, 4, 40, 3, 66);
        q.Chords(0, "DM9|E6|F#m9|C#m7"); q.Chords(4, "F#m9|DM7|Aadd9|E|F#m9|DM7|Bm7|C#7"); q.Chords(12, "DM7|E|F#m7|C#7sus C#7");
        q.Chords(16, "DM9|E|F#m7|A/C#|DM9|E|C#m7|F#m7"); q.Chords(24, "F#m|Dm|BbM7|C#7"); q.Chords(28, "DM7|E|F#m7|C#7sus C#7"); q.Chords(32, "DM9|E|F#m7|A/C#|DM9|E|F#m9|F#m9");
        q.Section("수면", 0, 4, -5); q.Section("벌스", 4, 8, -3.6); q.Section("밀물", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("심해", 24, 4, -5); q.Section("밀물2", 28, 4, -2.6); q.Section("드롭2", 32, 8, 0);
        int[] wave = { 0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 };

        // 수면: 잔물결과 먼 노래
        q.S.Surf(0, 40, .5, false); q.S.Surf(32, 36, .5, true); q.Arp("drop", 0, 4, wave, 1, 0, .62, .5, .4, .3); q.Arp("harp2", 0, 4, wave, 2, -12, .4, .3, .4, .2); q.Pad("glass", 0, 4, .5, .5, .4); q.Pad("soft", 0, 4, .5, .4, .3);
        q.Line("siren", "a-----------f---|g-------e-------|c'-------a---g---|g---e---c-------", 0, .85, 0, .5, .3, main: true); q.Low(0, 4, R("x---------------"), .5, .1); q.Kick("soft", 0, 4, R("x.....x...x.....", "x.....x.....x..."), .68, .4); q.Drum("shaker", 0, 4, R("x.oxx.oxx.oxx.ox"), .24); q.Drum("bubble", 0, 4, R("...........o....", ".....o.......o.."), .3, -.4);

        // 벌스: 바다의 목소리가 낮게 부른다
        List<Note> song = q.Line("siren", "c-------B---A---|F-------A-------|c-----e-c-------|B-------G-------|c-------e---c---|a-------f-----e-|d-----f-e---d---|c-------^e-------", 4, 1.35, 0, .42, .3, main: true);
        q.Play("choirS", song, .32, .2, .5); q.Arp("drop", 4, 8, wave, 1, 0, .5, .5, .3, .3); q.Arp("steel", 8, 4, new int[] { 4, 2, 3, 1, 2, 0 }, 2, 12, .3, .3, .3, .2); q.Pad("soft", 4, 8, .55, .5, .3); q.Pad("strings", 8, 4, .4, .5, .4);
        q.Low(4, 8, R("x-----x-----x---", "x-----x-----o-5-"), .46, .5); q.Kick("kick", 4, 8, R("x.....x.....x...", "x.....x...x....."), .64, .5); q.Drum("clap", 4, 8, R("........x.......", "........x.....o."), .5); q.Drum("hat", 4, 8, R("..x..x..x..x..x.", "..x..x..x..x.xrx"), .28); q.Drum("shaker", 4, 8, R("x.oxx.oxx.oxx.ox"), .22); q.S.Surf(8 * 16 - 20, 40, .55, false);

        Tide(q, 12, false); Wave(q, 16, 8, false);

        // 심해: 빛이 닿지 않는 곳. 고래가 지나가고 화음이 바깥으로 벗어난다
        q.S.Tap(24 * 16, "boom", .6, 0); q.S.Sweep(24 * 16, 16, .3, true);
        q.Line("whale", "F---------------|D-------A,-------|D-----------F---|^E---------------", 24, 1.2, -.2, .6, .4, -12); q.Line("siren", "c---------------|=f-------d---A---|d-------_B---A---|G-------c---^e---", 24, .95, .2, .6, .4, main: true);
        q.Pad("choir", 24, 4, .55, .4, .5, -12); q.Pad("glass", 24, 4, .4, .3, .5); q.Low(24, 4, R("x---------------"), .55, .1); q.Kick("soft", 24, 4, R("x.........x....."), .7, .3); q.Arp("bell", 24, 4, new int[] { 4, -1, -1, 2, -1, -1, 5, -1 }, 2, 12, .3, .6, .5, .5); q.Drum("bubble", 24, 4, R(".......o..o.....", "..o.........o.oo"), .4, .4); q.Drum("rim", 24, 4, R("........x......."), .3);

        Tide(q, 28, true); Wave(q, 32, 8, true);
        return q;
    }

    /// 밀물: 물이 뒤로 물러났다가 벽처럼 선다
    static void Tide(Score q, int at, bool more)
    {
        q.Line("synth", more ? "a---f---c'---a---|b---g---e'---b---|c'---a---e'---c'---|g---^e---........" : "f---a---c'-------|g---b---e'-------|a---c'---e'---c'---|c'---b---g---....", at, .45, 0, .35, .2); q.Line("siren", more ? "a---f---c'---a---|b---g---e'---b---|c'---a---e'---c'---|g---^e---........" : "f---a---c'-------|g---b---e'-------|a---c'---e'---c'---|c'---b---g---....", at, 1.1, 0, .4, .3, 0, main: true);
        q.Arp("drop", at, 3, new int[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 1, 0, .6, .5, .3, .3); q.Pad("strings", at, 4, .5, .5, .4); q.Low(at, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .44, .4);
        q.Kick("kick", at, 3, R("x...x...x...x..."), .68, .45); q.Rise(at, 4, "clap", .55, .6); q.S.Surf(at * 16 + 20, 74, .95, more); q.Timp(at, 3, R("x...............", "x.......x.......", "x...x...x...x.x."), .4);
    }

    static void Wave(Score q, int at, int bars, bool last)
    {
        const string CREST = "f--a--c'--b--a--f|e--g--b--a--g--e|c'--a--f--e--f--a|c'--------b--a---|f--a--c'--d'--c'--a|b--g--b--e'--b---|";
        string tune = CREST + (last ? "c'--b--a--c'--e'---|c'-----a--f------" : "g--b--e'--d'--b--g|c'-----a--f------");
        q.S.Tap(at * 16, "crash", .6, 0); q.S.Tap(at * 16, "boom", .5, 0); for (int k = 0; k < bars; k += 2) q.S.Surf((at + k) * 16 - 6, 30, .55, k % 4 == 0);
        List<Note> crest = q.Line("synth", tune, at, 1.1, 0, .3, .28, main: true); q.Play("siren", crest, .85, 0, .4, .2); q.Line("steel", tune, at, .55, -.25, .3, .2, -12); if (last) q.Play("violin", q.Below(crest, 3), .5, .3, .4);
        q.Stab(at, bars, last ? R("6-----6-----w---", "6-----w---x-u---") : R("6-----6-----W---", "6-----w-----x-x-"), 1.05, .95, .1); q.Arp("drop", at, bars, new int[] { 0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1 }, 1, 0, .5, .55, .25, .2); q.Pad("choir", at, bars, .4, .5, .4);
        q.Kick("kick", at, bars, last ? R("x...x...x...x...", "x...x...x...x..x") : R("x.....x.....x...", "x.....x...x....."), .74, .7); q.Drum("snare", at, bars, last ? R("....x.......x...") : R("........x.......", "........x......o"), .62); q.Drum("clap", at, bars, last ? R("....x.......x...") : R("........x......."), .4);
        q.Drum("hat", at, bars, R("x.xx.xx.xx.xx.xr", "x.xx.xx.xx.xrxrx"), .26); if (last) q.Drum("open", at, bars, R("..x...x...x...x."), .24); q.Drum("shaker", at, bars, R("xooxooxooxooxoxo"), .2); q.S.Tap((at + 4) * 16, "crash", .42, .3); q.Roll("tom", (at + bars - 1) * 16 + 10, 6, 1, .25, .45);
    }

    // ================================================================ 무툴루스: 나무
    // 여섯 칸 두 박의 지그. 음유시인의 류트에 피들과 피리가 끼어들고, 드롭에서는 온 마을이 발을 구른다
    static Score Treant(string name)
    {
        Score q = new Score(name, 189, 12, 6, 72, 2, 64);
        q.Chords(0, "D|D|G|A"); q.Chords(4, "D|D|G|A|D|D|G A|D|D|D|G|A|D|D|G A|D"); q.Chords(20, "G|D|A|D|G|D|Em A|D|G|D|A|D|G|D|Em A|D");
        q.Chords(36, "Dm|C|Dm|Am|Bb|C|Dm|A7"); q.Chords(44, "G|A|Bm|A"); q.Chords(48, "D|D|G|A|D|D|G A|D|G|D|A|D|G|D|Em A|D"); q.Chords(64, "Bm|G|D|A|Bm|G|Em A|D");
        q.Section("류트", 0, 4, -5); q.Section("벌스", 4, 16, -3.6); q.Section("피리", 20, 16, -2.8); q.Section("브리지", 36, 8, -5); q.Section("빌드업", 44, 4, -3); q.Section("드롭", 48, 16, 0); q.Section("마무리", 64, 8, 0);
        const string JIG = "dAdf-a|fedA-d|BdBg-f|ecAA-c|dAdf-a|a-bafd|gfgecA|d-dd-.", REEL = "b-gdgb|a-fdfa|gecABc|d-fa-f|babgbd'|afdfga|gbgece|d-dd-A";

        // 음유시인이 줄을 고르고 발로 박을 센다
        q.Line("lute", JIG.Substring(0, 27), 0, 1.2, 0, .2, .05, 0, 2, main: true); q.Comp("lute", 0, 4, R("x---o-x---o-"), .7, -.3, .15, -12); q.Drum("stomp", 0, 4, R("x.....x....."), .7); q.Drum("gclap", 0, 4, R("......x....."), .5); q.Drum("bodhran", 2, 2, R("x...o.x.o.o."), .45); q.S.Tap(46, "bodrim", .4, .2); q.Low(0, 4, R("x-----x-----"), .3, .2);

        // 벌스: 류트가 받치고 피들이 이야기를 시작한다
        List<Note> tale = q.Line("fiddle", JIG, 4, 1.25, .1, .2, .06, 0, 2, .96, main: true); q.Line("fiddle", "dAdf-a|fedA-d|BdBg-f|ecAA-c|~dAdf-a|~a-bafd|gfgecA|d-dd-.", 12, 1.2, .1, .2, .06, 0, 2, .96, main: true);
        q.Line("flute2", JIG, 12, .6, -.35, .25, .1, 12, 2); q.Comp("lute", 4, 16, R("x---o-x---o-", "x---o-x-o-o-"), .85, -.25, .15, 0); q.Root("lute", 4, 16, R("x-----5-----"), .75, 40, 0, .1); q.Low(4, 16, R("x---o-5---o-"), .34, .4);
        Village(q, 4, 16, false); q.Kick("kick", 12, 8, R("x.....x....."), .5, .3); q.Comp("harp2", 12, 8, R("..x-x-..x-x-"), .5, .3, .2, 12);

        // 피리가 더 높은 이야기를 한다. 뒤의 여덟 마디는 피들과 주고받는다
        q.S.Tap(20 * 12, "crash", .3, .2); List<Note> bird = q.Line("flute2", REEL, 20, 1.15, -.05, .26, .12, 0, 2, main: true); q.Play("fiddle", q.Below(bird, 3), .55, .35, .2);
        q.Line("flute2", REEL, 28, 1.05, -.1, .26, .12, 0, 2, main: true); q.Line("fiddle", REEL, 28, .9, .25, .2, .05, -12, 2);
        q.Comp("lute", 20, 16, R("x-o-o-x-o-o-", "x-o-o-x---o-"), .8, -.25, .15, 0); q.Root("lute", 20, 16, R("x-----5-----"), .7, 40, 0, .1); q.Low(20, 16, R("x---o-x---5-"), .36, .5); q.Pad("strings", 28, 8, .4, .5, .3);
        Village(q, 20, 16, true); q.Kick("kick", 20, 16, R("x.....x....."), .56, .4); q.Drum("clap", 28, 8, R("......x....."), .34);

        // 브리지: 숲이 어두워지고 류트가 혼자 옛 전설을 속삭인다
        q.S.Tap(36 * 12, "gran", .4, 0); q.Line("lute", "=FAdA=FA|G=cGEG=c|=FAd=fdA|=ce=cA-E|_Bd=fd-_B|=ceg=c-e|=f-dA-d|e-^cA--", 36, 1.35, 0, .3, .2, 0, 2, main: true);
        q.Pad("strings", 36, 8, .5, .4, .4); q.Pad("soft", 36, 8, .35, .3); q.Line("flute2", "......|......|A---d-|=c-----|......|......|a--=f--|e--^c--", 36, .75, .3, .4, .25, 0, 2); q.Low(36, 8, R("x-----------"), .42, .2); q.Drum("bodhran", 36, 8, R("x.....o.....", "x...o.x.o.o."), .5); q.Drum("tamb", 38, 6, R("......x....."), .3); q.Drum("wood", 36, 8, R("....o.....o."), .22, .3);

        // 빌드업: 발 구르기가 빨라진다
        q.Line("fiddle", "g-bg-b|a-c'a-c'|b-d'b-d'|^c'-e'a..", 44, 1.1, .1, .25, .1, 0, 2, main: true); q.Comp("lute", 44, 3, R("x-x-x-x-x-x-"), .8, -.2, .15); q.Low(44, 4, R("x-----x-----", "x-----x-----", "x---x-x---x-", "x-x-x-......"), .4, .4); q.Drum("stomp", 44, 3, R("x.....x.....", "x.....x.....", "x..x..x..x.."), .7); q.Drum("gclap", 44, 3, R("...x.....x.."), .4); q.Rise(44, 4, "bodrim", .7, .5);

        // 드롭: 온 마을이 춤춘다
        q.S.Tap(48 * 12, "crash", .55, 0); q.S.Tap(48 * 12, "boom", .35, 0); q.Line("fiddle", JIG, 48, 1.35, .1, .2, .08, 0, 2, .96, main: true); q.Line("flute2", JIG, 48, .8, -.3, .22, .1, 12, 2); q.Line("synth", JIG, 48, .55, 0, .15, .1, 0, 2);
        List<Note> up = q.Line("flute2", REEL, 56, 1.1, -.2, .22, .1, 0, 2, main: true); q.Play("fiddle", up, 1.0, .2, .2, .06); q.Play("synth", up, .5, 0, .15, .1); q.Play("fiddle", q.Below(up, 3), .5, .4, .2);
        // 마무리: 노랫말 없는 합창이 더해지고 처음의 류트로 돌아간다
        List<Note> cheer = q.Line("fiddle", "f-df-b|d-gb-a|a-fd-f|e-ca-e|f-db-d'|b-gd'-b|g-be-c|d-dd-.", 64, 1.3, .1, .22, .08, 0, 2, main: true); q.Play("flute2", cheer, .8, -.25, .25, .1); q.Play("synth", cheer, .5, 0, .15, .1);
        q.Line("choirT", "d--b--|d--g--|f--d--|e--c--|d--f--|g--b--|g--e--|d-----", 64, .7, 0, .4, 0, -12, 2, words: "la la la la"); q.Line("choirS", "d--f--|g--b--|a--f--|e--a--|b--f--|g--d--|g--e--|f-----", 64, .5, -.2, .4, 0, 0, 2, words: "la la la la");
        q.Stab(48, 24, R("x-----w-----", "x---x-w-----", "x-----w-----", "x---x-x---x-"), .95, .85, .08); q.Comp("lute", 48, 24, R("x---o-x-o-o-"), .85, -.3, .1); q.Arp("lute", 48, 24, new int[] { 0, 2, 4, 3, 1, 2 }, 1, 12, .4, .45, .15, .05);
        q.Kick("kick", 48, 24, R("x.....x.....", "x.....x...x."), .7, .55); q.Drum("clap", 48, 24, R("......x....."), .46); q.Drum("snare", 48, 24, R("......x....."), .4); Village(q, 48, 24, true); q.Drum("open", 48, 24, R("....x.....x."), .2); q.S.Tap(56 * 12, "crash", .42, .2); q.S.Tap(64 * 12, "crash", .5, -.2); q.Roll("bodrim", 71 * 12 + 6, 6, 1, .3, .6);
        return q;
    }

    static void Village(Score q, int at, int bars, bool full)
    {
        q.Drum("bodhran", at, bars, R("x..o..x.o.o.", "x...o.x.oxo."), .56); q.Drum("tamb", at, bars, full ? R("x.o.o.x.o.o.") : R("......x.o.o."), .42); q.Drum("stomp", at, bars, R("x.....x....."), .4); q.Drum("gclap", at, bars, full ? R("......x.....", "......x...x.") : R("......x....."), .34); q.Drum("wood", at, bars, R("....x.....x."), .16, -.35);
    }

    // ================================================================ 무툴루스: 이단심문관
    // 다단조의 심판. 네 성부 합창과 파이프 오르간이 주인이고 행진 북과 거친 전자음이 군대를 이룬다
    static Score Inquisitor(string name)
    {
        Score q = new Score(name, 144, 16, 4, 40, -3, 63);
        q.Chords(0, "Cm|Ab|Fm|G"); q.Chords(4, "Cm|Cm|Fm|G|Cm|Ab|Dm7b5|G7"); q.Chords(12, "Ab|Bb|Cm|G7"); q.Chords(16, "Cm|Ab|Fm|G|Cm|Db|G7|Cm"); q.Chords(24, "Ab|Eb/G|Db|G"); q.Chords(28, "Fm|G/F|Eb|G7"); q.Chords(32, "Cm|Ab|Fm|G|Cm|Db|G7|Cm");
        q.Section("선고", 0, 4, -2); q.Section("행진", 4, 8, -3.6); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("기도", 24, 4, -5.5); q.Section("빌드업2", 28, 4, -2.6); q.Section("드롭2", 32, 8, 0);

        // 선고: 오르간과 합창이 문을 연다
        q.S.Tap(0, "gran", .9, 0); q.S.Tap(0, "crash", .5, 0); q.Choir("c-------e---d---|c-------a---g---|f---f-g-a---f---|g-------=b-------", 0, "iu-dex ig-nis ae-ter-ne ve-ni in lu-ce", 1.0, .55); q.Pad("organ", 0, 4, .8, .5, .4); q.Root("organp", 0, 4, R("x---------------"), .9, 31, 0, .3); q.Line("tubular", "c---------------|................|c---------------|................", 0, .6, .3, .5); q.Timp(0, 4, R("x.......x.x.....", "x.......x.x.x.x."), .75); q.TimpRoll(56, 8, .2, .7); q.Drum("march", 0, 4, R("x..xx.x.x..xx.rr"), .42); q.Low(0, 4, R("x-------x-------"), .4, .5); q.Kick("kick", 0, 4, R("x.......x......."), .6, .3);

        // 행진: 남자들이 낮은 목소리로 읊으며 다가온다
        const string CHANT = "C---C-D-E---C---|G-------E---C---|F---F-G-A---F---|G-------=B,---D---|C---C-D-E---G---|A-------G---E---|F---F-E-D---F---|G-------=B-------";
        q.S.Tap(64, "gran", .7, 0); q.S.Tap(64, "anvil", .4, .3); List<Note> chant = q.Line("choirT", CHANT, 4, 1.15, -.12, .45, 0, 0, words: "ca-de ser-ve ge-nu flec-te u-nus do-mi-nus u-na lex", main: true); q.Line("choirB", CHANT, 4, 1.0, .12, .45, 0, -12, words: "ca-de ser-ve ge-nu flec-te u-nus do-mi-nus u-na lex"); q.Play("low", chant.Skip(chant.Count / 2).ToList(), .6, .2, .3);
        q.Arp("spic", 4, 8, new int[] { 0, 0, 1, 0, 2, 0, 1, 0 }, 1, -12, .62, 0, .22, 0, .8); q.Root("low", 4, 8, R("x-----------x-x-", "x-------x-------"), .7, 36, .15, .25); q.Pad("organ", 8, 4, .5, .5, .4); q.Low(4, 8, R("x-x-..x-x-x-..x-", "x-x-..x-x-..x-x-"), .4, .8);
        q.Drum("march", 4, 8, R("x..xx.x.x..xx.xx", "x..xx.x.x.xxrrrr"), .5); q.Kick("kick", 4, 8, R("x...x...x...x..."), .62, .35); q.Drum("anvil", 4, 8, R("............x...", "....x.......x..."), .26, .35); q.Timp(4, 8, R("x...........x...", "x.......x...x.x."), .5); q.Drum("tick", 4, 8, R("x.xxx.xxx.xxx.xx"), .16, -.4);

        // 빌드업
        q.Choir("c---c---e---e---|d---d---f---f---|e---e---g---g---|g---f---d---....", 12, "sanc-ta flam-ma pu-ri-fi-ca sanc-tum fer-rum ve-ni", 1.0, .45); q.Pad("organ", 12, 4, .6, .5, .3); q.Root("organp", 12, 4, R("x---------------"), .8, 31); q.Arp("spic", 12, 3, new int[] { 0, 1, 2, 3 }, 1, 0, .6, 0, .2, 0, .8); q.Low(12, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .4, .7); q.Kick("kick", 12, 3, R("x...x...x...x..."), .68, .35); q.Rise(12, 4, "march", .65, .4); q.TimpRoll(12 * 16 + 32, 28, .15, .7);

        Judgement(q, 16, 8, false);

        // 기도: 숨죽인 합창과 하늘에서 재깍거리는 궤도포
        q.S.Tap(24 * 16, "gran", .7, 0); q.S.Sweep(24 * 16, 16, .35, true); q.Choir("e-------c-------|e-------B-------|f-------_d-------|d-------=B-------", 24, "mi-se-re no-bis lux ul-ti-ma", .95, .65); q.Line("tubular", "e---------------|................|f---------------|................", 24, .5, -.3, .5); q.Pad("organ", 24, 4, .35, .5, .5); q.Arp("chip12", 24, 4, new int[] { 0, 4, 2, 5 }, 1, 12, .2, .6, .3, .4); q.Drum("tick", 24, 4, R("x.x.x.x.x.x.x.x.", "x.x.x.x.x.xxxxxx"), .32, .3); q.Low(24, 4, R("x---------------"), .5, .3); q.Kick("soft", 24, 4, R("x.......x......."), .7, .3);

        q.Choir("c---c---f---f---|d---d---g---g---|e---e---g---g---|g---g---=b---....", 28, "ca-di-te ca-di-te ig-ne et fer-ro", 1.05, .45); q.Pad("organ", 28, 4, .6, .5, .3); q.Root("organp", 28, 4, R("x---------------"), .8, 31); q.Arp("spic", 28, 3, new int[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 1, 0, .6, 0, .2, 0, .8); q.Low(28, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .4, .7); q.Kick("kick", 28, 3, R("x...x...x...x..."), .7, .35); q.Rise(28, 4, "march", .7, .45); q.TimpRoll(28 * 16 + 32, 28, .15, .75);

        Judgement(q, 32, 8, true);
        return q;
    }

    static void Judgement(Score q, int at, int bars, bool last)
    {
        const string DOOM = "c---c-d-e---c---|c---e---a---g-e-|f-----e-f---c---|d-------=B---G---|g---g-f-e---c---|_d---f---a---f---|g---f---d---=B---|c-----------....";
        q.S.Tap(at * 16, "gran", 1, 0); q.S.Tap(at * 16, "crash", .6, 0); q.S.Tap(at * 16, "boom", .4, 0);
        q.Choir(DOOM, at, "iu-di-ca-re ve-nit ig-nis ca-de mun-de ca-de rex sanc-tus im-pe-ra-tor u-na vox u-na lex mor-ti-bus lux", 1.75, .4); List<Note> top = q.Read(DOOM, at); q.Play("brass", top, last ? .9 : .7, .1, .3); if (last) { q.Play("violin", top, .55, -.3, .35); q.Play("trumpet", q.Below(top, 3), .5, .3, .3); }
        q.Stab(at, bars, R("x--x--x-w-------", "x--x--x-x-u-----", "x-----x-w-------", "x--x--x-x-x-x-x-"), .95, .8, .34); q.Root("organp", at, bars, R("x---------------"), .7, 31, 0, .25); q.Pad("organ", at, bars, .5, .5, .3);
        q.Arp("organ", at, bars, last ? new int[] { 6, 5, 4, 5, 3, 4, 2, 3 } : new int[] { 0, 2, 1, 3, 2, 4, 3, 5 }, 1, 0, last ? .6 : .34, .3, .3, 0, .8); q.Arp("spic", at, bars, new int[] { 0, 1, 2, 1 }, 1, 0, .45, -.2, .2, 0, .8);
        q.Kick("kick", at, bars, last ? R("x...x...x...x...", "x...x...x...x.x.") : R("x.....x...x.....", "x.....x...x..x.."), .78, .6); q.Drum("snare", at, bars, last ? R("....x.......x...") : R("........x......."), .62); q.Drum("march", at, bars, last ? R("x..xx.xxx..xx.xx", "x..xx.xxx.xxrrrr") : R("x..xx.x...xxx.xx"), .42); q.Drum("anvil", at, bars, R("........x.......", "....x.......x..."), .32, .3);
        q.Timp(at, bars, R("x.....x.x.......", "x.....x.x...x.x."), .7); q.Drum("hat", at, bars, R("x.x.x.x.x.x.x.xr"), .24); q.S.Tap((at + 4) * 16, "crash", .5, .2); q.S.Tap((at + 4) * 16, "gran", .8, 0); q.Line("tubular", "c---------------|................|................|................|c---------------|................|................|c---------------", at, .55, .35, .4); q.TimpRoll((at + bars) * 16 - 8, 8, .2, .7);
    }

    // ================================================================ 아키츠: 흡혈귀 부부
    // 세 박의 무도회. 바이올린(부인)과 색소폰(신사)이 번갈아 이끈다. 2단계는 같은 가락과 같은 밑음에 갑절의 북, 부딪히는 화음, 으르렁거림
    static Score Vampires(string name, int stage)
    {
        bool wild = stage == 2; Score q = new Score(name, 168, 12, 4, 64, -1, 64);
        string themeA = "Dm|Dm/C|Bm7b5|BbM7|Gm7|C7|FM7|A7|Dm|Dm/C|Bm7b5|Bb7|Em7b5|A7|Dm6|Dm6", themeB = "Gm7|C7|FM7|BbM7|Em7b5|A7|Dm7|D7b9|Gm7|C7|Am7|D7|Gm7|Em7b5|A7|A7";
        if (wild) { themeA = "DmM7|Dm/C|Bm7b5|BbM7|Gm7|C7b9|FM7|A7b9|DmM7|Dm/C|Bdim7|Bb7|Em7b5|A7#9|Dm6|Dm6"; themeB = "Gm7|C7b9|FM7|BbM7|Em7b5|A7b9|Dm7|D7b9|Gm7|C7b9|Am7|D7b9|Gm7|Em7b5|A7#9|A7b9"; }
        q.Chords(0, "Dm|Dm/C|Bm7b5|BbM7|Dm|Dm/C|Bb7|A7"); q.Chords(8, themeA); q.Chords(24, themeB); q.Chords(40, "Bb|A7|Bb|A7|Gm|Dm/F|E7|A7"); q.Chords(48, themeA);
        q.Section("도입", 0, 8, -3); q.Section("왈츠", 8, 16, -3.4); q.Section("재즈", 24, 16, -3); q.Section("빌드업", 40, 8, -3); q.Section("드롭", 48, 16, 0);
        const string WALTZ = "a---gf|d---A-|f---ed|d-----|b---ag|e---c-|c'---ba|g-e-^c-|a---gf|d-f-a-|=b---af|_a---fd|b---gd|^c-e-g-|f---e-|d-----", JAZZ = "f-d-Bd|e---.G|c---Ac|d---a-|b-g-d-|^c---eg|f---cA|^f-_e-c-|b---gd|e-g-b-|c'---ge|^f---a-|b-d'-b-|g---e-|^c-e-g-|a-----";
        string[] beat = wild ? R("x...x...x...", "x...x...x.x.") : R("x...........", "x.......o..."), brush = R("....x...x.o.", "....x..ox...");

        // 도입: 샹들리에 아래의 피아노
        q.S.Tap(0, "crash", wild ? .6 : .3, 0); q.Line("piano", "a-f-d-|A-d-f-|a-f-d-|d'-a-f-|a-f-d-|A-d-f-|_a-f-d-|g-e-^c-", 0, 1.3, .1, .3, .15, 0, 2, main: true); q.Comp("piano", 0, 8, R("....x---x---"), .75, -.2, .25); q.Root("piano", 0, 8, R("x-------...."), .8, 36, -.1, .2); q.Line("violin", "......|......|......|......|......|A---d-|f---_a-|g---e-", 0, .9, .2, .35, .1, 0, 2);
        Ball(q, 0, 8, wild, false);

        // 왈츠: 부인이 이끈다
        List<Note> lady = q.Line("violin", WALTZ, 8, 1.4, .12, .32, .12, 0, 2, .98, main: true); q.Comp("piano", 8, 16, R("....x---o---", "....x---x-o-"), .8, -.25, .2); q.Root("piano", 8, 16, R("x-------...."), .75, 36, -.1, .15); q.Pad("strings", 16, 8, .45, .5, .35); q.Line("sax", "......|......|......|......|......|......|......|......|d---ed|c-----|d---f-|f---d-|......|......|A---B-|A-----", 8, .6, -.25, .25, .1, 0, 2); Ball(q, 8, 16, wild, true);

        // 재즈: 신사가 받는다
        List<Note> lord = q.Line("sax", JAZZ, 24, 1.4, -.08, .25, .14, -12, 2, .96, main: true); q.Comp("piano", 24, 16, R("..x---..x-..", "....x-..x-x-", "x--x--x--x--", "....x---x-.."), .8, .2, .18); q.Line("violin", "......|......|......|......|......|......|......|......|d---B-|c---e-|e---g-|a---^f-|g---b-|b---d'-|a---g-|^c'-----", 24, .6, .3, .35, .1, 0, 2); Ball(q, 24, 16, wild, true);

        // 빌드업: 두 사람이 원을 그리며 가까워진다
        List<Note> spin = q.Line("violin", "f---d-|e---^c-|f---b-|a---g-|b---d'-|a---f-|^g---e-|a-g-..", 40, 1.2, .2, .3, .1, 0, 2, main: true); q.Play("sax", q.Below(spin, 3), .8, -.25, .25); q.Arp("piano", 40, 7, new int[] { 0, 1, 2, 3, 4, 5, 4, 3, 2, 1, 2, 1 }, 1, 0, .7, .3, .25, .1); q.Low(40, 8, R("x-----------", "x-----------", "x---x---x---", "x---x---x---", "x---x---x---", "x---x---x---", "x-x-x-x-x-x-", "x-x-x-x-...."), .4, .4); q.Kick("kick", 40, 7, R("x...x...x..."), .6, .4); q.Rise(40, 8, wild ? "snare" : "march", .58, wild ? .6 : .45);

        // 드롭: 죽음의 무도
        q.S.Tap(48 * 12, "crash", .6, 0); q.S.Tap(48 * 12, "boom", .4, 0); List<Note> dance = q.Line("violin", WALTZ, 48, 1.45, .15, .28, .12, 0, 2, .98, main: true); q.Line("sax", WALTZ, 48, .9, -.2, .22, .06, -12, 2, .96); q.Line("synth", WALTZ, 48, wild ? .7 : .4, 0, .2, .1, 0, 2); q.Play("violin", q.Below(dance.Skip(dance.Count / 2).ToList(), 3), .5, -.35, .3);
        q.Stab(48, 16, wild ? R("w-------u---", "x--x--x--x--", "w-------u---", "x-u-----x-x-") : R("W-------x---", "x---x---w---", "W-------x---", "x--x--x--x--"), wild ? 1.15 : 1.0, wild ? 1 : .8, wild ? .45 : 0); q.Arp("piano", 48, 16, new int[] { 0, 2, 4, 5, 4, 2, 1, 3, 5, 6, 5, 3 }, 1, 0, .55, .4, .2, .05); Ball(q, 48, 16, wild, true);
        if (!wild) { q.Kick("kick", 48, 16, R("x...x...x...", "x...x...x.x."), .62, .5); q.Drum("snare", 48, 16, R("........x...", "....x...x..."), .42); return q; }

        // 2단계에만: 짐승이 된 두 사람
        q.Stab(8, 32, R("x-----......", "......x--x--", "x-----......", "x--x--x--x--"), .7, .7, .4, 0); q.Arp("spic", 8, 32, new int[] { 0, 1, 0, 2, 0, 1, 0, 3, 0, 2, 0, 1 }, 1, 0, .5, .3, .15, 0, .7); q.Arp("spic", 0, 8, new int[] { 0, 1, 0, 2, 0, 1 }, 1, 0, .5, .3, .15, 0, .7);
        // 단2도로 떨리는 현이 네 마디마다 비명을 지른다
        foreach (int k in new int[] { 11, 19, 27, 35, 51, 59 }) for (int i = 0; i < 12; i++) { int n = q.At(k * 12 + i).Tone(4) + 12; q.Play("spic", new List<Note> { new Note { At = k * 12 + i, Len = 1, Midi = new int[] { n, n + 1 } } }, .3 + .02 * i, .3, .25); }
        q.Power(48, 16, R("x-----m.m.m.", "x--x--x--x--"), .42); q.Comp("piano", 48, 16, R("x.x.x.x.x.x."), .45, -.3, .1, -12); q.Line("sax", "......|......|......|dfa=bd'f'|......|......|......|a_ag^fe_e|......|......|......|_afd_Afd|......|......|......|dfa=bd'^c'", 48, .7, -.3, .25, .15, 0, 2);
        return q;
    }

    static void Ball(Score q, int at, int bars, bool wild, bool full)
    {
        if (!wild)
        {
            q.Low(at, bars, R("x-------5---", "x---5---o---"), .42, .25); q.Kick("soft", at, bars, R("x..........."), .62, .3); q.Drum("brush", at, bars, R("....x...x.o."), .42, -.2);
            if (full) { q.Drum("ride", at, bars, R("x...x..ox...", "x...x..ox..o"), .3, .3); q.Drum("rim", at, bars, R("........o...", "....o......."), .22, .2); } return;
        }
        q.Low(at, bars, R("x-x-x-x-x-x-", "x-x-x-o-x-5-"), .42, 1); q.Kick("kick", at, bars, R("x...x...x...", "x...x...x.x."), .72, .5); q.Drum("snare", at, bars, R("....x...x...", "....x...x.xx", "....x...x...", "...x..x..x.x"), .52); q.Drum("hat", at, bars, R("x.xxx.xxx.xx", "xxxxxxxxxrxr"), .3); q.Drum("anvil", at, bars, R("............", "........x..."), .2, .35);
        for (int k = 0; k < bars; k += 8) q.S.Tap((at + k) * 12, "crash", .4, k % 16 == 0 ? .2 : -.2);
    }

    // ================================================================ 아키츠: 여우 무녀
    // 탄막 사이를 뛰어다니는 피아노와 나팔. 가단조의 오음에 반음 꺾임을 섞고, 마지막 드롭에서 다단조로 솟는다
    static Score Fox(string name)
    {
        Score q = new Score(name, 176, 16, 4, 48, 0, 65);
        q.Chords(0, "Am|F|Dm|E7"); q.Chords(4, "Am|Am|F|E|Am|G|F|E7"); q.Chords(12, "Dm7|G|CM7|Am|Dm7|E|Am|E7"); q.Chords(20, "F|G|Em7|Am|F|G|Am|E7"); q.Chords(28, "Am|FM7|Dm|E|Am|FM7|Dm|E7"); q.Chords(36, "Dm7|E7|Am|G"); q.Chords(40, "F|G|Em7|Am|F|G|Am|Am", 3);
        q.Section("도입", 0, 4, -3); q.Section("장난", 4, 8, -3.6); q.Section("노래", 12, 8, -2.8); q.Section("드롭", 20, 8, 0); q.Section("방울", 28, 8, -5); q.Section("빌드업", 36, 4, -3); q.Section("드롭2", 40, 8, 0);

        // 도입: 부채가 펼쳐지듯 쏟아지는 피아노
        q.S.Tap(0, "crash", .5, 0); q.S.Tap(0, "odaiko", .8, 0); q.Line("piano", "a-gae-gec-ecA-cA|f-efc-ecA-cAF-AF|d'-c'd'a-c'af-afd-fd|^gb^gee'be'-^g'e'be'----", 0, 1.35, 0, .25, .12, main: true); q.Line("koto2", "A---e---a-------|A---c---f-------|A---d---f-------|B---e---^g-------", 0, .8, -.3, .3, .1, -12); q.Line("fue", "e-----------~g-e-|f---------------|d-------~f---a---|^g-----------....", 0, .7, .3, .4, .25); q.Drum("odaiko", 0, 4, R("x.......x.x.....", "x.......x.x.x.xx"), .6); q.Drum("clack", 0, 4, R("....x.......x...", "....x...x.x.xxxx"), .3, .3); q.Low(0, 4, R("x-------x---x---"), .4, .4); q.Kick("kick", 0, 4, R("x...x...x...x..."), .62, .4); q.Drum("hat", 0, 4, R("..x...x...x...x."), .3);

        // 장난: 여우가 피아노 위를 뛰어다닌다
        List<Note> prank = q.Line("piano", "e-efe-c-A-BcA---|e-efa-b-c'-bae---|f-fgf-d-c-dcA---|e-ede-^g-b-a^ge---|a-abc'-b-a-gae---|g-gab-a-g-fgd---|f-fga-g-f-efc---|^g-b-d'-b-e'-------", 4, 1.45, 0, .2, .14, main: true);
        q.Line("piano", "E-EFE-C-A,-B,CA,---|E-EFA-B-c-BAE---|F-FGF-D-C-DCA,---|E-EDE-^G-B-A^GE---|A-ABc-B-A-GAE---|G-GAB-A-G-FGD---|F-FGA-G-F-EFC---|^G-B-d-B-e-------", 4, .6, -.2, .15); q.Line("shami", "A-AA.A-AA-AA.A-A|A-AA.A-AA-AA.A-A|F-FF.F-FF-FF.F-F|E-EE.E-EE-EE.^G-B|A-AA.A-AA-AA.A-A|G-GG.G-GG-GG.G-G|F-FF.F-FF-FF.F-F|E-EE.E-^GB-BB.e-e", 4, .75, .3, .12, 0, -12);
        q.Pad("soft", 4, 8, .35, .5); q.Low(4, 8, R("x--x..o-x-.x..o-", "x--x..o-5-.5o-o-"), .4, .8); Shrine(q, 4, 8, false); q.Line("fue", "................|............~e'---|................|............~b---|................|............~d'---|c'-------a-------|b-------^g-------", 4, .55, .35, .4, .2);

        // 노래: 나팔이 처음으로 속마음을 부른다
        q.S.Tap(12 * 16, "crash", .4, .2); List<Note> sing = q.Line("trumpet", "f-----e-d---A---|d-----B-G---B---|e-----d-c---G---|c-----B-A---E---|d---f---a---f---|^g-----e-b---^g---|c'---b-a-e---c---|B---^G---E-------", 12, 1.35, .05, .28, .18, main: true); q.Play("strings", q.Below(sing, 3), .5, -.3, .3);
        q.Arp("piano", 12, 8, new int[] { 0, 2, 4, 5, 3, 4, 2, 3 }, 1, 0, .75, .35, .2, .1); q.Arp("koto2", 12, 8, new int[] { 4, -1, 2, 3, -1, 1, 2, -1 }, 1, 12, .5, .5, .2, .1); q.Pad("soft", 12, 8, .4, .6); q.Low(12, 8, R("x--x..o-x--x..o-", "x-x-o-x-x-o-x-o-"), .42, .8); Shrine(q, 12, 8, true); q.Roll("snare", 19 * 16 + 8, 8, 1, .3, .6);

        FoxDrop(q, 20, 0, false);

        // 방울: 탄막이 멎고 여우가 부채 뒤에서 웃는다
        q.S.Tap(28 * 16, "odaiko", .8, 0); q.S.Sweep(28 * 16, 16, .35, true); q.Line("fue", "e-------~f-e-c---|c-------e-------|d-----~f-d-A-----|B-------^G-------|e---~g-e-a-------|a-----g-f---e---|f---d---~a---f---|^g-------b-------", 28, 1.15, .1, .45, .3, main: true);
        q.Arp("koto2", 28, 8, new int[] { 0, 1, 2, 4, 3, 2, 5, 4 }, 2, 0, .9, .4, .3, .2); q.Line("shami", "A,-....A,-..E-..E-|................|D-....D-..A-..A-|................|A,-....A,-..E-..E-|................|D-....D-..A-..A-|E-E-E-E-EEEEEEEE", 28, .8, -.3, .2, .1); q.Pad("glass", 28, 8, .4, .5, .4); q.Drum("kane", 28, 8, R("x...x...x..oo...", "x...x...x.o.x.o."), .28, .35); q.Drum("clack", 28, 8, R("............x...", "....x.......x.x."), .3, -.3); q.Drum("tsuzumi", 28, 8, R("x.......x..x....", "x..x..x.....x.x."), .45, .2); q.Low(28, 8, R("x-------------x-"), .42, .2); q.Kick("soft", 28, 8, R("x.......x......."), .64, .35); q.Drum("shaker", 32, 4, R("x.oxx.oxx.oxx.ox"), .22);
        q.Line("piano", "e'-c'-a-e-c'-a-e-c-|a-f-c-A-f-c-A-F-|d'-a-f-d-a-f-d-A-|e'-b-^g-e-b-^g-e-B-", 32, .6, .2, .35, .2);

        // 빌드업
        q.Line("trumpet", "d---f---a---d'---|e---^g---b---d'---|c'---a---e---a---|b---d'---g---....", 36, 1.15, 0, .28, .1, 0, main: true); q.Arp("piano", 36, 3, new int[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 1, 0, .8, .35, .2); q.Low(36, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .42, .6); q.Kick("kick", 36, 3, R("x...x...x...x..."), .7, .4); q.Drum("odaiko", 36, 3, R("x.......x......."), .5); q.Rise(36, 4, "snare", .6, .55);

        FoxDrop(q, 40, 3, true);
        return q;
    }

    static void Shrine(Score q, int at, int bars, bool full)
    {
        q.Kick("kick", at, bars, R("x...x...x...x...", "x...x...x...x.x."), .7, .5); q.Drum("snare", at, bars, R("....x.......x...", "....x..o....x.o."), .54); q.Drum("hat", at, bars, R("xoxxxoxxxoxxxoxr"), .24); q.Drum("tsuzumi", at, bars, R("x......o..x.....", "x..o..x...x.o.o."), .32, .3); q.Drum("kane", at, bars, R("..o...o...o...o."), .14, -.35);
        if (full) { q.Drum("odaiko", at, bars, R("x.........x.....", "x.....x...x.x..."), .36); q.Drum("open", at, bars, R("..x...x...x...x."), .22); }
    }

    static void FoxDrop(Score q, int at, int up, bool last)
    {
        const string BLOOM = "a---a-g-a---c'---|b---a-g-d-----g-|e---g---b---g-a-|a-------e---g-a-|c'---c'-b-a---c'---|d'---b---g---b---|"; string tune = BLOOM + (last ? "c'---b-a-e'-------|a-----------e-g-" : "c'---b-a-e'-------|b---^g---e---b---");
        q.S.Tap(at * 16, "crash", .62, 0); q.S.Tap(at * 16, "boom", .4, 0); q.S.Tap(at * 16, "odaiko", .8, 0);
        List<Note> bloom = q.Line("trumpet", tune, at, 1.4, .05, .24, .16, up - 12, main: true); q.Line("piano", tune, at, 1.0, -.1, .2, .12, up); q.Play("synth", bloom, .55, 0, .2, .1); q.Play("strings", q.Below(bloom, 3), .55, -.3, .3); if (last) q.Line("fue", tune, at, .6, .35, .35, .15, up);
        q.Stab(at, 8, last ? R("x--x--x-x-u-----", "x--x--x-w---x-x-") : R("x--x--x-w-------", "x--x--x-x-u-----"), .95, .95, .14); q.Arp("piano", at, 8, new int[] { 0, 2, 4, 5, 6, 5, 4, 2 }, 1, 0, .55, .45, .15); q.Arp("koto2", at, 8, new int[] { 5, 4, 2, 4, 3, 2, 1, 2 }, 1, 12, .4, .55, .15, .08);
        q.Kick("kick", at, 8, last ? R("x...x...x...x...", "x...x...x...x.x.") : R("x..x..x...x.x...", "x..x..x...x..x.."), .76, .6); q.Drum("snare", at, 8, R("....x.......x...", "....x.......x..o"), .64); q.Drum("clap", at, 8, R("....x.......x..."), .32); q.Drum("open", at, 8, R("..x...x...x...x."), .24); q.Drum("hat", at, 8, R("xoxoxoxoxoxoxoxr"), .22); q.Drum("odaiko", at, 8, R("x.....x...x.....", "x.....x...x.x.x."), .38); q.Drum("tsuzumi", at, 8, R("..x..x....x..x..", "..x..x..x.x.xxx."), .28, .35);
        q.S.Tap((at + 4) * 16, "crash", .42, .25); q.Roll("tom", (at + 7) * 16 + 8, 8, 1, .3, .5);
    }

    // ================================================================ 외우주: 최종 보스
    // 네 단계가 같은 마디와 같은 화음의 뼈대를 나눠 쓴다. 1은 낮은 맥박, 2는 라단조의 결전, 3은 셋으로 쪼개진 음형, 4는 바장조로 돌아선 희망
    static Score Final(string name, int stage)
    {
        Score q = new Score(name, 150, 16, 4, 40, -1, 65); bool hope = stage == 4;
        q.Chords(0, hope ? "F|Bb|Gm|C" : "Dm|Bb|Gm|A"); q.Chords(4, hope ? "F|C/E|Dm|Bb|F/A|Bb|Gm|C" : "Dm|Dm|Bb|Gm|Dm|F|Gm|A"); q.Chords(12, hope ? "Bb|C|Dm|C" : "Bb|C|Dm|A"); q.Chords(16, hope ? "Bb|C|Am|Dm|Gm|C|F|C" : "Bb|C|Am|Dm|Gm|C|A|A7"); q.Chords(24, hope ? "Bb|F/A|Gm|C" : "Gm|Dm/F|Eb|A"); q.Chords(28, hope ? "Bb|C|Dm|C" : "Bb|C|Dm|A"); q.Chords(32, hope ? "Bb|C|Am|Dm|Bb|C|F|F" : "Bb|C|Am|Dm|Gm|C|Dm|Dm");
        q.Section("도입", 0, 4, -3); q.Section("벌스", 4, 8, -3.6); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("브리지", 24, 4, -5); q.Section("빌드업2", 28, 4, -2.6); q.Section("드롭2", 32, 8, 0);
        string fate = "d-----e-f---d---|g-----f-e---c---|e-----f-e---A---|d-------a-------|b-----a-g---d---|c'-----b-g---e---|" + (hope ? "a-----g-f---a---|c'-------g-------" : "a-----g-e---^c---|e-------a-------");
        string fate2 = "d-----e-f---d---|g-----f-e---c---|e-----f-e---A---|d-------a-------|" + (hope ? "b-----c'-d'---b---|c'-----d'-e'---c'---|f'-------c'-------|f'---------------" : "b-----a-g---d---|c'-----b-g---e---|d'-------a-------|d'---------------");
        string march = hope ? "c---f---a-------|g-----e-c-------|d---f---a---d'---|d'-----c'-b---f---|a---c'---a-------|f-----g-f---d---|g---a-b-d'---b---|c'-----------g---" : "A-------d---e-f-|f---e-d-A-------|B-------d---f---|g---f-d-B-------|a-------f---d---|c'-------a---f---|b---a-g-d---g---|a-------e---^c---";
        string still = hope ? "d-------b---f---|a---c'---a-------|g---b---d'---b---|c'-------g---c'---" : "d-------b---g---|a-------f-------|g-------_e---g---|a-------^c---e---";
        string open = hope ? "c---f---a---c'---|d'-------b-------|b---a-g-d---g---|c'-------g-------" : "d-------a-------|b-------f-------|g---b-a-g---d---|e-------^c-------";
        int[] star = { 0, 2, 4, 5, 7, 5, 4, 2 };

        if (stage == 1)
        {
            // 조우: 별 사이의 맥박과 멀리서 부르는 호른
            q.Line("horn", open, 0, 1.0, 0, .5, .2, -12, main: true); q.Line("siren", march, 4, .95, .1, .5, .3, main: true); q.Line("horn", march, 8 - 4, .5, -.2, .4, 0, -12); q.Line("horn", fate, 16, 1.2, 0, .4, .1, 0, main: true); q.Line("siren", fate, 16, .7, .15, .45, .25); q.Line("choirS", still, 24, .9, -.1, .6, 0, 0, words: "u u u u", main: true); q.Line("horn", fate2, 32, 1.2, 0, .4, .1, 0, main: true); q.Line("violin", fate2, 32, .7, .2, .45, .15);
            q.Line("horn", "d-------f-------|e-------g-------|f-------a-------|e-----------....", 12, 1.0, 0, .4, 0, 0, main: true); q.Line("horn", "d-------f-------|e-------g-------|f-------a-------|e-----------....", 28, 1.05, 0, .4, 0, 0, main: true);
            q.Pad("strings", 0, 40, .5, .4, .45, -12); q.Pad("choir", 0, 40, .3, .3, .5); q.Pad("glass", 0, 16, .3, .4, .5); q.Arp("spic", 0, 40, new int[] { 0, 0, 1, 0, 0, 2, 0, 1 }, 1, -12, .42, 0, .25, .1, .7); q.Arp("bell", 0, 40, new int[] { 5, -1, -1, 3, -1, -1, 4, -1, -1, 6, -1, -1 }, 1, 12, .26, .6, .45, .4); q.Low(0, 40, R("x---x---x---x---"), .36, .35);
            q.Kick("soft", 0, 16, R("x..x....x..x....", "x..x....x..x..x."), .66, .35); q.Kick("soft", 24, 8, R("x..x....x..x...."), .66, .35); q.Drum("tick", 0, 40, R("x.x.x.x.x.x.x.x."), .2, .35); q.Timp(0, 40, R("x...............", "x...........x.x."), .5); q.Rise(12, 4, "march", .35, .3); q.Rise(28, 4, "march", .4, .35);
            foreach (int at in new int[] { 16, 32 }) { q.S.Tap(at * 16, "gran", .9, 0); q.S.Tap(at * 16, "crash", .4, 0); q.Stab(at, 8, R("W-------W-------", "W-------w-------"), .85, .62, .1); q.Kick("kick", at, 8, R("x.........x.....", "x.....x...x....."), .7, .6); q.Drum("snare", at, 8, R("........x......."), .5); q.Drum("gran", at, 8, R("x...............", "........x......."), .5); q.Drum("hat", at, 8, R("..x...x...x...x."), .24); q.Pad("strings", at, 8, .45, .5, .4); }
            return q;
        }

        bool torn = stage == 3;
        // ---- 2, 3, 4가 함께 쓰는 관현악
        q.S.Tap(0, "gran", .9, 0); q.S.Tap(0, "crash", .55, 0); List<Note> gate = q.Line("brass", open, 0, 1.15, 0, .35, .08, 0, main: true); q.Play("trumpet", gate, .6, .25, .3); q.Play("low", q.Below(gate, 8), .8, -.2, .3);
        List<Note> stride = q.Line(torn ? "synth" : hope ? "trumpet" : "horn", march, 4, 1.3, 0, .3, .12, hope || torn ? 0 : 0, main: true); q.Play("violin", stride, hope ? .8 : .55, .25, .35, .08); q.Play("brass", q.Below(stride, 3), hope ? .6 : .45, -.25, .3);
        foreach (int at in new int[] { 12, 28 })
        {
            string climb = hope ? "d---f---b---d'---|e---g---c'---e'---|f---a---d'---f'---|e'---c'---g---...." : "d---f---b---f---|e---g---c'---g---|f---a---d'---a---|e---a---^c'---....";
            q.Line("trumpet", climb, at, 1.5, .1, .3, .08, 0, main: true); q.Line("violin", climb, at, 1.05, -.25, .35); q.Choir(hope ? "d-------f-------|e-------g-------|f-------a-------|g-----------...." : "d-------f-------|e-------g-------|f-------a-------|e-----------....", at, "lux in te-ne-bris su-rge", .7, .45, 1, 0, false);
            q.Arp("spic", at, 3, new int[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 1, 0, .6, 0, .2, 0, .75); q.Low(at, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .42, .6); q.Kick("kick", at, 3, R("x...x...x...x..."), .7, .4); q.Rise(at, 4, "snare", .6, .5); q.TimpRoll(at * 16 + 32, 28, .15, .7);
        }
        foreach (int at in new int[] { 16, 32 })
        {
            bool last = at == 32; string tune = last ? fate2 : fate; q.S.Tap(at * 16, "gran", 1, 0); q.S.Tap(at * 16, "crash", .62, 0); q.S.Tap(at * 16, "boom", .4, 0); q.S.Tap((at + 4) * 16, "crash", .45, .2);
            List<Note> theme = q.Line("trumpet", tune, at, last ? 1.6 : 1.4, .05, .28, .1, last ? -12 : 0, main: true); q.Line("brass", tune, at, last ? 1.25 : 1.05, -.1, .28, 0, -12); q.Line("violin", tune, at, last ? 1.3 : .75, .25, .32, .08, last ? 0 : 12); q.Line("synth", tune, at, torn ? .8 : .45, 0, .2, .1);
            q.Choir(hope ? (last ? "f-------f-------|g-------e-------|e-------a-------|a-------f-------|f-------b-------|g-------c'-------|a-------c'-------|a---------------" : "f-------f-------|g-------e-------|e-------a-------|a-------f-------|d-------g-------|e-------g-------|a-------f-------|g-------e-------") : (last ? "f-------f-------|g-------e-------|e-------a-------|a-------f-------|g-------d-------|g-------e-------|f-------a-------|a---------------" : "f-------f-------|g-------e-------|e-------a-------|a-------f-------|g-------d-------|g-------e-------|e-------a-------|g-------e-------"), at, hope ? "lux ae-ter-na vi-vit spes in ma-nu no-stra vin-cit" : "stel-la ca-dit fi-nis ve-nit nos sta-mus con-tra noc-tem", last ? .9 : .75, .45, 1, 0, false);
            q.Stab(at, 8, torn ? R("x--x--x--x--x-x-", "u-----x--x--u---") : hope ? R("x--x--x-w-------", "x--x--x-x-u-----") : R("x--x--x-w-------", "x--x--x-v-------"), hope ? 1.05 : .95, hope ? 1 : .88, torn ? .42 : hope ? .06 : .24); q.Comp("low", at, 8, R("x-------........", "x-------x-----x-"), .5, -.1, .3, -12);
            q.Timp(at, 8, R("x.....x.x.......", "x.....x.x...x.x."), .65);
        }
        q.Pad("strings", 0, 12, .5, .5, .35); q.Pad("strings", 16, 8, .4, .5, .35); q.Pad("strings", 24, 4, .6, .5, .45); q.Pad("strings", 32, 8, .4, .5, .35);
        q.S.Tap(24 * 16, "gran", .8, 0); q.S.Sweep(24 * 16, 16, .35, true);

        if (!torn)
        {
            q.Arp("spic", 0, 12, new int[] { 0, 2, 1, 2, 3, 2, 1, 2 }, 1, 0, .62, 0, .22, 0, .75); q.Arp("spic", 16, 8, star, 1, 0, .5, 0, .2, 0, .75); q.Arp("spic", 32, 8, star, 1, 0, .5, 0, .2, 0, .75); q.Low(0, 12, R("x-x-..x-x-x-..x-", "x-x-..x-x-..o-5-"), .42, .7);
            q.Kick("kick", 0, 12, R("x...x...x...x...", "x...x...x...x.x."), .66, .4); q.Drum("snare", 4, 8, R("....x.......x...", "....x.......x..o"), .54); q.Drum("march", 0, 12, R("x..xx.x.x..xx.xx", "x..xx.x.x.xxx.rr"), .36); q.Drum("hat", 4, 8, R("x.x.x.x.x.x.x.x."), .28); q.Timp(0, 12, R("x.......x.......", "x.......x...x.x."), .55);
            foreach (int at in new int[] { 16, 32 }) { bool run = at == 32 || hope; q.Kick("kick", at, 8, run ? R("x...x...x...x...", "x...x...x...x.x.") : R("x..x..x...x.x...", "x..x..x...x..x.."), .76, .6); q.Drum("snare", at, 8, R("....x.......x...", "....x.......x..o"), .64); q.Drum("clap", at, 8, R("....x.......x..."), .32); q.Drum("open", at, 8, R("..x...x...x...x."), .24); q.Drum("hat", at, 8, R("xoxxxoxxxoxxxoxr"), .24); }
            q.Line("horn", still, 24, hope ? 1.5 : 1.15, 0, .45, .15, hope ? 0 : 0, main: true); if (!hope) { q.Line("choirS", still, 24, .7, -.2, .55, 0, 0, words: "ma-ne me-cum lux"); q.Pad("soft", 24, 4, .4, .4); q.Low(24, 4, R("x---------------"), .46, .3); q.Kick("soft", 24, 4, R("x.......x......."), .68, .3); q.Arp("bell", 24, 4, star, 2, 12, .3, .5, .4, .3); }
        }
        if (hope)
        {
            // 최종 발악: 온 우주가 함께 노래한다
            q.Choir(still, 24, "vi-vit lux vi-vit cor sur-ge no-bis-cum", .75, .5, 1, -12, false); q.Line("violin", still, 24, .8, .25, .4, .1, 0); q.Low(24, 4, R("x-------x-----o-"), .46, .4); q.Kick("kick", 24, 4, R("x.......x......."), .62, .35); q.Drum("march", 24, 4, R("o..oo.o.o..oo.oo", "o..oo.o.o.oorrrr"), .4); q.Arp("harp2", 24, 4, new int[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 1, 0, .6, .4, .35, .1);
            q.Line("tubular", "f---------------|................|................|c---------------", 0, .5, .3, .4); foreach (int at in new int[] { 16, 32 }) { q.Line("tubular", "f---------------|................|e---------------|................|d---------------|................|c'-------a-------|................", at, .5, .35, .4); q.Power(at, 8, R("x-----x-x-------", "x-----x---x-----"), .34); q.Arp("chip12", at, 8, new int[] { 0, 2, 4, 1, 3, 5, 2, 4 }, 1, 12, .2, .5); }
        }
        if (torn)
        {
            // 셋으로 갈라진 빛: 세 악기가 세 칸씩 돌아가며 같은 음형을 잇는다. 네 박과 어긋나 어디가 앞인지 잃는다
            foreach (int at in new int[] { 0, 16, 24, 32 })
            {
                int bars = at == 0 ? 12 : at == 24 ? 4 : 8; double v = at == 16 || at == 32 ? .62 : .85;
                q.Arp("spic", at, bars, new int[] { 0, 2, 4, -1, -1, -1, -1, -1, -1 }, 1, 0, v, -.6, .2, 0, .75); q.Arp("chip25", at, bars, new int[] { -1, -1, -1, 1, 3, 5, -1, -1, -1 }, 1, 0, v * .8, .1, .15, .1, .75); q.Arp("piano", at, bars, new int[] { -1, -1, -1, -1, -1, -1, 2, 4, 6 }, 1, 0, v, .6, .2, 0, .75);
            }
            q.Low(0, 12, R("x-xx-xx-xx-xx-x-", "x-xx-xx-xx-xo-5-"), .42, 1); q.Kick("kick", 0, 12, R("x..x..x..x..x.x.", "x..x..x..x..xxx."), .7, .45); q.Drum("snare", 0, 12, R("....x..o.o..x..o", "....x..o.o..x.xx"), .56); q.Drum("hat", 0, 12, R("xxxxxxxxxxxxxxxx", "xxxxxxxxxxxxxrxt"), .24); q.Drum("anvil", 4, 8, R("......x.........", "............x..."), .26, .4); q.Timp(0, 12, R("x..x..x..x..x...", "x.......x...x.x."), .5); q.Stab(4, 8, R("x-----....x--x--", "x--x--x--x--x-x-"), .6, .7, .36, 0);
            foreach (int at in new int[] { 16, 32 }) { q.Kick("kick", at, 8, R("x..x..x..x..x.x.", "x.x.x.x.x.x.x.x."), .74, .5); q.Drum("snare", at, 8, R("....x..o.o..x..o", "....x..o.o..x.xx"), .62); q.Drum("hat", at, 8, R("xxxxxxxxxxxxxrxt"), .24); q.Drum("anvil", at, 8, R("........x.......", "....x.......x..."), .28, .35); q.Power(at, 8, R("m.mm.mm.mm.mm.m.", "x--x--x--x--x-x-"), .4); }
            q.Line("synth", still, 24, 1.1, 0, .35, .2, main: true); q.Line("violin", still, 24, .7, .3, .4, .1, 12); q.Low(24, 4, R("x-xx-xx-xx-xx-x-"), .42, .9); q.Kick("kick", 24, 4, R("x..x..x..x..x..."), .66, .4); q.Drum("tick", 24, 4, R("xxxxxxxxxxxxxxxx"), .24, .3); q.Drum("snare", 24, 4, R("............x..."), .5);
        }
        return q;
    }
}
