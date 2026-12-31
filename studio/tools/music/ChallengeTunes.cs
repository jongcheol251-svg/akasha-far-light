// 보스 러시의 챌린지 보스 곡의 악보와 편곡. 적는 법은 Score.cs의 머리에 있다. 가락은 모두 새로 지었다.
// BossTunes.cs와 같은 틀(퓨처 베이스의 화음, 차오르기와 터지기)을 쓰되, 곡마다 박자와 주인공 악기가 다르다.
using System;
using System.Collections.Generic;

static class ChallengeTune
{
    public static readonly string[] All = { "boss_c_trinity", "boss_c_crab", "boss_c_stag", "boss_c_oni", "boss_c_void" };

    public static Score Make(string name)
    {
        switch (name) { case "boss_c_trinity": return Trinity(name); case "boss_c_crab": return Crab(name); case "boss_c_stag": return Stag(name); case "boss_c_oni": return Oni(name); default: return Void(name); }
    }

    static string[] R(params string[] rows) { return rows; }

    // ================================================================ 스타폴 시티: 트리니티
    // 세 기체의 악기(붉은 기타, 푸른 전자음, 초록 금관)가 차례로 나섰다가, 터지는 곳에서 한 가락으로 합쳐진다
    static Score Trinity(string name)
    {
        Score q = new Score(name, 174, 16, 4, 44, -1, 65);
        q.Chords(0, "Dm|Bb|C|A7"); q.Chords(4, "Dm|Dm|Bb|C|Gm|Dm|Bb|A7"); q.Chords(12, "Gm7|A7|Bb|C"); q.Chords(16, "Bb|C|Dm|F|Bb|C|A7|Dm"); q.Chords(24, "Gm|Dm|Eb|A7"); q.Chords(28, "Gm7|A7|Bb|C"); q.Chords(32, "Bb|C|Dm|F|Bb|C|A7|Dm|Bb|C|D|D");
        q.Section("도입", 0, 4, -3); q.Section("삼기", 4, 8, -3.4); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("분리", 24, 4, -5); q.Section("빌드업2", 28, 4, -2.6); q.Section("드롭2", 32, 12, 0);

        q.S.Tap(0, "crash", .6, 0); q.S.Tap(0, "gran", .6, 0);
        q.Line("brass", "d-dd.d-f-----e-d|f-ff.f-b-----a-f|g-gg.g-c'-----b-g|a---^c'---e'---....", 0, 1.15, 0, .3, .1, -12, main: true); q.Power(0, 4, R("x---mmx-mmx-mmmm", "x---mmx-x-x-x-x-"), .62); q.Low(0, 4, R("x---x-x-x-x-x-x-"), .4, .7); q.Arp("chip12", 0, 4, new int[] { 0, 2, 4, 5, 4, 2, 3, 1 }, 1, 12, .3, .4);
        q.Kick("kick", 0, 4, R("x...x.x...x.x..."), .72, .45); q.Drum("snare", 0, 4, R("....x.......x...", "....x..x..x.xxxx"), .6); q.Drum("anvil", 0, 4, R("x.......x......."), .3, .3); q.Drum("hat", 0, 4, R("x.x.x.x.x.x.x.x."), .3);

        // 삼기: 붉은 칼, 푸른 광선, 초록 포대가 두 마디씩 나선다
        q.S.Tap(64, "crash", .45, -.4);
        q.Line("guitar", "D-D-.D-F-A---G-F|A-----F---D-----", 4, 1.35, -.35, .15, .1, 0, main: true); q.Line("synth", "d-f-d-B-F---B-d-|e-----c---G-----", 6, 1.25, .35, .2, .2, 0, main: true); q.Line("trumpet", "G---B---d---B---|A---F-A-d-------", 8, 1.35, 0, .25, .1, 0, main: true); q.Line("horn", "G---B---d---B---|A---F-A-d-------", 8, .8, .1, .3, 0, -12);
        List<Note> all = q.Line("guitar", "f---d---B---f---|e---^c---A---....", 10, 1.2, -.3, .15, .1, 0, main: true); q.Play("synth", all, .7, .3, .2); q.Play("trumpet", q.Below(all, 3), .7, 0, .25);
        q.Power(4, 8, R("m.mmm.mmm.mmm.mm", "m.mmm.mmx--x--x-"), .55); q.Low(4, 8, R("x.xxx.xxx.xxx.xx", "x.xxx.xxx--x--x-"), .36, .8); q.Pad("strings", 4, 8, .4, .5, .3); q.Arp("chip25", 6, 2, new int[] { 0, 1, 2, 3, 4, 3, 2, 1 }, 1, 12, .3, .5);
        q.Kick("kick", 4, 8, R("x...x.x...x.x...", "x.x...x...x.x.x."), .7, .4); q.Drum("snare", 4, 8, R("....x.......x...", "....x.......x.o.", "....x.......x...", "....x..o.o..x.xx"), .58); q.Drum("hat", 4, 8, R("x.x.x.x.x.x.x.x."), .32);

        Lock(q, 12); Union(q, 16, 8, false);

        // 분리: 합체가 풀리고 신호음만 남는다
        q.S.Tap(24 * 16, "boom", .6, 0); q.S.Sweep(24 * 16, 16, .35, true); q.Line("horn", "d-------B---G---|A-----------F---|B-------e-------|^c-------e-------", 24, 1.3, 0, .45, .3, -12, main: true); q.Line("synth", "d-d-....d-d-....|A-A-....A-A-....|B-B-....e-e-....|^c-^c-....e-e-e-e-", 24, .6, .4, .3, .4);
        q.Pad("soft", 24, 4, .5, .4, .4); q.Low(24, 4, R("x-------------x-"), .45, .2); q.Kick("soft", 24, 4, R("x.........x....."), .66, .3); q.Drum("tick", 24, 4, R("x...x...x...x...", "x.x.x.x.x.x.x.x."), .3, .3); q.Timp(26, 2, R("x.......x...x.x."), .5);

        Lock(q, 28); Union(q, 32, 12, true);
        return q;
    }

    static void Lock(Score q, int at)
    {
        const string CLIMB = "G-G-G-B-G-G-B-d-|A-A-A-^c-A-A-^c-e-|B-B-B-d-B-B-d-f-|c-e-g-c'-g-......";
        List<Note> up = q.Line("guitar", CLIMB, at, 1.15, -.25, .15, .1, 0, main: true); q.Play("synth", up, .6, .3, .2); q.Play("trumpet", q.Below(up, 3), .7, 0, .25);
        q.Power(at, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-......"), .5); q.Low(at, 4, R("x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-......"), .4, .6); q.Kick("kick", at, 3, R("x...x...x...x..."), .72, .4); q.Rise(at, 4, "snare", .6, .5);
    }

    static void Union(Score q, int at, int bars, bool last)
    {
        const string ONE = "f---f-d-f---b-a-|g---g-e-g---c'---|a-----f-a---d'---|c'-----a-f---c'-a-|b---b-a-b---d'---|c'---b-a-g---e---|^c'---e'---^c'---a-g-|a-------d-e-f-g-";
        string tune = last ? ONE + "|f---f-d-f---b-a-|g---g-b-c'---e'---|d'---------------|d'-------a---^f---" : ONE;
        q.S.Tap(at * 16, "crash", .65, 0); q.S.Tap(at * 16, "boom", .45, 0); q.S.Tap(at * 16, "gran", .6, 0);
        List<Note> one = q.Line("guitar", tune, at, 1.3, -.1, .2, .15, 0, main: true); q.Play("synth", one, .7, .15, .2, .1); q.Line("brass", tune, at, 1.0, 0, .25, 0, -12); q.Play("trumpet", q.Below(one, 3), last ? .75 : .5, .3, .25); if (last) q.Line("violin", tune, at, .5, -.35, .35, .1);
        q.Stab(at, bars, R("x--x--x-w-------", "x--x--x-x-u-----", "x--x--x-w-------", "x--x--x---v-----"), 1.0, .95, .18); q.Power(at, bars, R("x-----x-x-------", "x-----x---x-----"), .5); q.Arp("chip12", at, bars, new int[] { 0, 2, 4, 1, 3, 5, 2, 4 }, 1, 12, .24, .5);
        q.Kick("kick", at, bars, last ? R("x...x...x...x...", "x...x...x...x.x.") : R("x..x..x...x.x...", "x..x..x...x...x."), .76, .62); q.Drum("snare", at, bars, R("....x.......x...", "....x.......x..o", "....x.......x...", "....x.......x.xx"), .66); q.Drum("clap", at, bars, R("....x.......x..."), .36); q.Drum("open", at, bars, R("..x...x...x...x."), .24); q.Drum("hat", at, bars, R("xoxxxoxxxoxxxoxr"), .24); q.Drum("anvil", at, bars, R("x...............", "........x......."), .24, .35);
        for (int k = 4; k < bars; k += 4) q.S.Tap((at + k) * 16, "crash", .42, .2); q.Roll("tom", (at + bars - 1) * 16 + 8, 8, 1, .3, .55); q.Timp(at, bars, R("x.......x.......", "x.......x...x.x."), .4);
    }

    // ================================================================ 오숀: 엠페러 킹크랩
    // 여섯 박으로 흔들리는 뱃노래를 황제의 행진으로 부풀렸다. 집게가 딱딱거리며 박을 맞춘다. 한 마디가 열두 칸이다
    static Score Crab(string name)
    {
        Score q = new Score(name, 172, 12, 6, 68, -2, 65);
        q.Chords(0, "Gm|Eb|Cm|D7"); q.Chords(4, "Gm|Gm|F|F|Eb|Eb|D7|D7|Gm|Gm|F|F|Cm|Cm|D7|D7"); q.Chords(20, "Cm7|D7|Eb|F"); q.Chords(24, "Gm|Gm|Eb|Eb|Bb|Bb|F|F|Gm|Gm|Eb|Eb|Cm|D7|Gm|Gm"); q.Chords(40, "Gm|Gm|Cm|Cm|Eb|Eb|D7|D7"); q.Chords(48, "Cm7|D7|Eb|F"); q.Chords(52, "Gm|Gm|Eb|Eb|Bb|Bb|F|F|Gm|Gm|Eb|Eb|Cm|D7|Gm|Gm");
        q.Section("등장", 0, 4, -3); q.Section("뱃노래", 4, 16, -3.4); q.Section("밀물", 20, 4, -3); q.Section("드롭", 24, 16, 0); q.Section("거품", 40, 8, -5); q.Section("밀물2", 48, 4, -2.6); q.Section("드롭2", 52, 16, 0);

        q.S.Surf(0, 36, .55, false); q.S.Tap(0, "gran", .7, 0); q.S.Tap(0, "crash", .5, 0);
        q.Line("brass", "g-----d'-----|e'-----b-----|c'-----e'-----|d'-----^f-----", 0, 1.25, 0, .4, .15, -12, main: true); q.Line("horn", "G-----d-----|e-----B-----|c-----e-----|d-----^F-----", 0, .9, -.2, .4, 0, -12); q.Timp(0, 4, R("x.....x.....", "x.....x.x.x."), .6); q.Drum("clack", 0, 4, R("..........xx", "....xx....xx"), .4, .4); q.Low(0, 4, R("x-----------"), .5, .3); q.Pad("strings", 0, 4, .5, .5, .4);

        // 뱃노래: 바다의 늙은 뱃사람이 황제를 노래한다
        q.S.Tap(48, "crash", .4, .2);
        List<Note> song = q.Line("fiddle", "d---d-d---B-|G---B-d-----|c---c-c---A-|F---A-c-----|B---B-B---G-|E---G-B-----|A---A-^F---A-|d-----------|g---g-g---d-|B---d-g-----|f---f-f---c-|A---c-f-----|e---e-e---c-|G---c-e-----|d---c-A---^F-|A-----d-----", 4, 1.35, .05, .22, .1, 0, main: true);
        q.Play("steel", song, .4, .35, .25); q.Play("horn", q.Below(song, 5), .55, -.25, .3); q.Comp("organ", 4, 16, R("....x-....x-"), .4, -.2, .15); q.Low(4, 16, R("x---x-5---5-", "x---x-5-o-5-"), .46, .5);
        q.Kick("kick", 4, 16, R("x.....x.....", "x.....x...x."), .68, .4); q.Drum("snare", 4, 16, R("......x.....", "......x...oo"), .5); q.Drum("stomp", 4, 16, R("x.....x....."), .4); q.Drum("tamb", 4, 16, R("x.o.o.x.o.o."), .24); q.Drum("clack", 4, 16, R("..........xx", "............"), .4, .4); q.S.Surf(12 * 12 - 10, 30, .5, true);

        Swell(q, 20); March(q, 24, false);

        // 거품: 옆걸음으로 살금살금
        q.S.Tap(40 * 12, "boom", .5, 0); q.S.Surf(40 * 12, 40, .5, false);
        q.Line("marimba", "G-.G-.B-.B-.|d-.B-.G-....|c-.c-.e-.e-.|g-.e-.c-....|B-.B-.e-.e-.|g-.e-.B-....|A-.A-.d-.d-.|^f-.d-.A-....", 40, 1.3, .1, .25, .2, 0, main: true); q.Root("low", 40, 8, R("x-....5-....", "x-....5-o-5-"), .7, 36, -.2);
        q.Drum("bubble", 40, 8, R("...x.....o..", ".o....x..o.x"), .5, .4); q.Drum("clack", 40, 8, R("......xx....", "......x.x.xx"), .36, -.4); q.Drum("shaker", 40, 8, R("x.oo.ox.oo.o"), .24); q.Kick("soft", 40, 8, R("x..........."), .62, .3); q.Pad("glass", 40, 8, .35, .4, .4); q.Arp("drop", 44, 4, new int[] { 0, 1, 2, 3, 4, 5 }, 2, 12, .4, .5, .4, .3);

        Swell(q, 48); March(q, 52, true);
        return q;
    }

    static void Swell(Score q, int at)
    {
        List<Note> up = q.Line("brass", "c-----e-----|d-----^f-----|e-----g-----|f-----......", at, 1.2, 0, .3, .1, 0, main: true); q.Play("fiddle", q.Below(up, 3), .6, .3, .3); q.Arp("drop", at, 3, new int[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 1, 0, .5, .5, .3, .2);
        q.Low(at, 4, R("x-x-x-x-x-x-", "x-x-x-x-x-x-", "x-x-x-x-x-x-", "x-x-x-......"), .42, .5); q.Kick("kick", at, 3, R("x.....x....."), .7, .4); q.Rise(at, 4, "snare", .58, .5); q.S.Surf(at * 12 + 14, 56, .9, true); q.Timp(at, 3, R("x.....x.....", "x..x..x..x.."), .45);
    }

    static void March(Score q, int at, bool last)
    {
        const string CROWN = "g-----d---g-|b-----a---g-|g-----e---g-|b-------g---|f-----d---f-|b-----d'-----|c'-----a---f-|a-----c'-----|d'-----b---g-|b---a-g-----|e-----g---b-|b-----g-----|c'-----g---e-|^f-----a-----|g-----------|g-----d-----";
        q.S.Tap(at * 12, "crash", .62, 0); q.S.Tap(at * 12, "boom", .5, 0); q.S.Tap(at * 12, "gran", .6, 0);
        List<Note> crown = q.Line("brass", CROWN, at, 1.35, 0, .25, .12, 0, main: true); q.Play("synth", crown, .6, .1, .2, .1); q.Line("horn", CROWN, at, .8, -.2, .3, 0, -12); q.Line("fiddle", CROWN, at, last ? .8 : .5, .35, .25, .1); if (last) q.Play("choirS", q.Below(crown, 3), .45, 0, .5);
        q.Stab(at, 16, last ? R("x---x-x---x-", "x---x-W-----") : R("x---x-W-----", "x---x-x---x-"), 1.0, .95, .16); q.Power(at, 16, R("x-----x-----"), .42); q.Comp("organ", at, 16, R("....x-....x-"), .36, .2, .15, 12);
        q.Kick("kick", at, 16, R("x.....x.....", "x.....x...x."), .76, .6); q.Drum("snare", at, 16, R("......x.....", "......x...xx"), .64); q.Drum("clap", at, 16, R("......x....."), .36); q.Drum("stomp", at, 16, R("x.....x....."), .4); q.Drum("hat", at, 16, R("x.o.x.x.o.x."), .26); q.Drum("tamb", at, 16, R("..x...x...x."), .24); q.Drum("clack", at, 16, R("..........xx", "....xx....xx"), .4, .4);
        for (int k = 0; k < 16; k += 4) { q.S.Surf((at + k) * 12 - 6, 24, .5, k % 8 == 0); if (k > 0) q.S.Tap((at + k) * 12, "crash", .4, .2); } q.Timp(at, 16, R("x.....x.....", "x.....x.x.x."), .42); q.Roll("tom", (at + 15) * 12 + 6, 6, 1, .3, .5);
    }

    // ================================================================ 무툴루손: 케르누스
    // 달빛이 드는 숲의 느린 춤. 피리와 하프가 앞서고, 터지는 곳에서는 박이 절반으로 느려져 발굽이 무겁게 울린다
    static Score Stag(string name)
    {
        Score q = new Score(name, 148, 16, 4, 44, 2, 66);
        q.Chords(0, "Bm|G|D|A"); q.Chords(4, "Bm|Bm|G|A|Bm|D|Em|F#7"); q.Chords(12, "Em7|F#m7|G|A"); q.Chords(16, "G|A|Bm|D|G|A|F#m7|Bm"); q.Chords(24, "GM7|D/F#|Em7|F#7|GM7|D/F#|Em7|F#7"); q.Chords(32, "Em7|F#m7|G|A"); q.Chords(36, "G|A|Bm|D|G|A|F#m7|Bm");
        q.Section("숲", 0, 4, -4.5); q.Section("춤", 4, 8, -3.4); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("달빛", 24, 8, -5); q.Section("빌드업2", 32, 4, -2.6); q.Section("드롭2", 36, 8, 0);

        q.Line("flute2", "f-------d---B---|d-----~e-d-------|f---a---f---d---|e-----------....", 0, 1.2, .1, .5, .3, 0, main: true); q.Arp("harp", 0, 4, new int[] { 0, 2, 4, 5, 4, 2, 3, 1 }, 2, 0, .8, .4, .4, .2); q.Pad("glass", 0, 4, .45, .5, .5); q.Pad("strings", 0, 4, .4, .4, .4); q.Drum("bodhran", 0, 4, R("x.....o.x...o...", "x.....o.x.o.o.oo"), .5); q.Low(0, 4, R("x---------------"), .45, .1);

        q.S.Tap(64, "crash", .35, .2);
        List<Note> dance = q.Line("fiddle", "B---d---f-----e-|d---B-------F---|G---B---d-----e-|e---c---A-------|f---e-d-f---b---|a-----f-d-------|g---f-e-B---e---|f-------^A---c---", 4, 1.35, 0, .3, .15, 0, main: true);
        q.Play("flute2", dance, .45, .35, .4, .2); q.Play("strings", q.Below(dance, 3), .5, -.3, .3); q.Arp("lute", 4, 8, new int[] { 0, 2, 4, 2, 3, 1, 2, 4 }, 2, 0, .75, .4, .2); q.Low(4, 8, R("x-----x-x---5---", "x-----x-x-o-5---"), .44, .4); q.Kick("kick", 4, 8, R("x.....x.x.......", "x.....x.x.....x."), .66, .4); q.Drum("bodhran", 4, 8, R("x.oox.o.x.oox.o.", "x.oox.o.x.oxxoxx"), .42, -.2); q.Drum("clap", 4, 8, R("....x.......x..."), .36); q.Drum("shaker", 4, 8, R("x.oxx.oxx.oxx.ox"), .22);

        Bud(q, 12); Hooves(q, 16, false);

        // 달빛: 북이 멎고, 숲이 숨을 죽인다
        q.S.Tap(24 * 16, "boom", .5, 0); q.S.Sweep(24 * 16, 16, .3, true);
        q.Line("siren", "f-----------d---|a-------f-------|g-----f-e---B---|^A-----------c---|d-------f-------|a-----------f---|g---b---g---e---|f-------^a-------", 24, 1.15, 0, .55, .35, 0, main: true); q.Arp("harp", 24, 8, new int[] { 0, 1, 2, 3, 4, 5, 6, 5 }, 2, 0, .8, .45, .4, .25); q.Pad("choir", 24, 8, .4, .4, .5); q.Pad("glass", 24, 8, .4, .5, .5); q.Arp("kalimba", 28, 4, new int[] { 4, -1, 2, -1, 5, -1, 3, -1 }, 2, 12, .5, .5, .4, .3); q.Low(24, 8, R("x---------------"), .46, .1); q.Kick("soft", 24, 8, R("x.........x....."), .6, .3); q.Drum("wood", 24, 8, R("............x...", "....x.......x.x."), .3, .4);

        Bud(q, 32); Hooves(q, 36, true);
        return q;
    }

    static void Bud(Score q, int at)
    {
        List<Note> up = q.Line("fiddle", "e---g---e---g---|f---a---f---a---|g---b---g---b---|a---c'---e'---....", at, 1.2, 0, .3, .1, 0, main: true); q.Play("horn", q.Below(up, 5), .6, -.2, .3); q.Arp("harp", at, 3, new int[] { 0, 1, 2, 3, 4, 5, 6, 7 }, 1, 0, .7, .4, .3); q.Low(at, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .42, .5); q.Kick("kick", at, 3, R("x...x...x...x..."), .68, .4); q.Drum("bodhran", at, 3, R("x.xxx.xxx.xxx.xx"), .4); q.Rise(at, 4, "snare", .56, .55);
    }

    static void Hooves(Score q, int at, bool last)
    {
        string tune = "b-----a-g---d---|a-----g-e---c---|d---f---b---f---|a-------f---d---|b-----d'-b---g---|a---e---a---c'---|c'-----a-f---a---|" + (last ? "b---------------" : "b-------f---b---");
        q.S.Tap(at * 16, "crash", .6, 0); q.S.Tap(at * 16, "boom", .55, 0);
        List<Note> moon = q.Line("synth", tune, at, 1.05, 0, .3, .2, 0, main: true); q.Play("flute2", moon, .9, .2, .4, .2); q.Play("siren", moon, .7, -.1, .45, .2); q.Play("fiddle", q.Below(moon, 3), last ? .8 : .5, .35, .3); q.Line("horn", tune, at, .7, -.25, .35, 0, -12);
        q.Stab(at, 8, last ? R("6-----6-----w---", "6-----w---x-u---") : R("W-------w-------", "6-----6-----w---"), 1.05, .95, .12); q.Arp("harp", at, 8, new int[] { 0, 2, 4, 5, 6, 5, 4, 2 }, 1, 0, .5, .5, .25); q.Pad("choir", at, 8, .4, .5, .4);
        q.Kick("kick", at, 8, last ? R("x.....x...x.....", "x.....x...x...xx") : R("x.....x...x....."), .8, .7); q.Drum("snare", at, 8, R("........x.......", "........x......o"), .7); q.Drum("clap", at, 8, R("........x......."), .42); q.Drum("tom", at, 8, R("............x.x.", "....x.x.....xxxx"), .3, .2); q.Drum("hat", at, 8, R("x.xox.xox.xox.xr"), .24); q.Drum("bodhran", at, 8, R("x.ooxoo.x.ooxoxo"), .3, -.3); q.S.Tap((at + 4) * 16, "crash", .42, .25); q.Timp(at, 8, R("x...............", "x.........x.x..."), .4);
    }

    // ================================================================ 아키츠: 슈텐
    // 큰북이 이끄는 귀신의 잔치. 가운데에서는 술에 취한 색소폰이 비틀거린다
    static Score Oni(string name)
    {
        Score q = new Score(name, 164, 16, 4, 44, 1, 64);
        q.Chords(0, "Em|Em|Em|B7"); q.Chords(4, "Em|Em|D|D|C|C|B7|B7"); q.Chords(12, "Am|B7|C|D"); q.Chords(16, "Em|C|D|Bm|Em|C|Am|B7"); q.Chords(24, "Am|Em|Am|Em|C|G|F#m7b5|B7"); q.Chords(32, "Am|B7|C|D"); q.Chords(36, "Em|C|D|Bm|Am|B7|Em|Em");
        q.Section("큰북", 0, 4, -3); q.Section("잔치", 4, 8, -3.2); q.Section("빌드업", 12, 4, -3); q.Section("드롭", 16, 8, 0); q.Section("술판", 24, 8, -4.5); q.Section("빌드업2", 32, 4, -2.6); q.Section("드롭2", 36, 8, 0);

        q.S.Tap(0, "odaiko", 1, 0); q.Line("fue", "e-------~g-e-B---|e---------------|e-------~g-a-b---|b-------^d'---....", 0, 1.1, .1, .45, .3, 0, main: true); q.Drum("odaiko", 0, 4, R("x.....x.x...x...", "x.....x.x.x.x.xx", "x..x..x.x..x..x.", "x.x.x.x.xxxxxxxx"), .75); q.Drum("taiko", 0, 4, R("..xx..x...xx..x."), .5, .3); q.Drum("kane", 0, 4, R("x...x...x...x..."), .26, .4); q.Low(0, 4, R("x---------------"), .5, .4); q.S.Tap(0, "gran", .5, 0);

        q.S.Tap(64, "crash", .4, .2);
        List<Note> feast = q.Line("shami", "E-E-G-E-B-A-G---|B-B-d-B-e-d-B---|A-A-d-A-f-e-d---|d-A-F-A-D-------|G-G-c-G-e-d-c---|e-c-G-c-E-------|F-F-B-F-^d-c-B---|B-^d-f-a-b-------", 4, 1.45, .1, .15, .1, 0, main: true);
        q.Play("koto2", feast, .55, -.35, .25, .1); q.Line("fue", "................|............~b---|................|............~a---|................|............~g---|................|b-------^d'---....", 4, .7, .3, .45, .25); q.Power(4, 8, R("m.mmm.mmm.mmm.mm", "m.mmm.mmx--x--x-"), .5); q.Low(4, 8, R("x-x-..x-x-..x-x-", "x-x-..x-x-..5-5-"), .42, .8);
        q.Kick("kick", 4, 8, R("x...x...x...x..."), .7, .45); q.Drum("odaiko", 4, 8, R("x.....x...x.....", "x.....x...x.x.xx"), .5); q.Drum("taiko", 4, 8, R("..x...x...x...x.", "..xx..xx..xx.xxx"), .36, -.3); q.Drum("snare", 4, 8, R("....x.......x..."), .5); q.Drum("clack", 4, 8, R("............x.x.", "....x.......x..."), .3, .35); q.Drum("kane", 4, 8, R("..o...o...o...o."), .16, .4);

        Drums(q, 12); Brawl(q, 16, false);

        // 술판: 발이 풀리고 북이 비틀거린다
        q.S.Tap(24 * 16, "odaiko", .8, 0); q.Line("sax", "c-----B-A---E---|G-----F-E-------|c-----d-e---c---|B-----------....|e-----d-c---G---|B-----A-G---D---|A-----G-F---A---|B---^d---f-------", 24, 1.35, .05, .35, .25, 0, main: true);
        q.Comp("piano", 24, 8, R("....x-....x-....", "..x-....x-....x-"), .45, -.3, .2); q.Root("low", 24, 8, R("x-----5-x---5---"), .6, 36, 0); q.Drum("brush", 24, 8, R("x..xx..xx..xx..x"), .3); q.Drum("tsuzumi", 24, 8, R("x.....x....x....", "x...x.....x..xx."), .45, .3); q.Drum("clack", 24, 8, R("....x.......x..."), .3, -.3); q.Kick("soft", 24, 8, R("x.......x......."), .6, .3); q.Arp("koto2", 28, 4, new int[] { 0, 2, 4, 3, 5, 4 }, 2, 12, .4, .4, .3, .2); q.Drum("odaiko", 28, 4, R("x..........x....", "x.......x..x.x.x"), .5);

        Drums(q, 32); Brawl(q, 36, true);
        return q;
    }

    static void Drums(Score q, int at)
    {
        List<Note> up = q.Line("trumpet", "A---c---e---a---|B---^d---f---b---|c---e---g---c'---|d---f---a---....", at, 1.2, 0, .28, .1, 0, main: true); q.Play("shami", up, .9, .3, .2); q.Play("horn", q.Below(up, 5), .6, -.2, .3); q.Low(at, 4, R("x---x---x---x---", "x---x---x---x---", "x-x-x-x-x-x-x-x-", "x-x-x-x-x-x-...."), .42, .6); q.Kick("kick", at, 3, R("x...x...x...x..."), .7, .4); q.Drum("odaiko", at, 3, R("x...x...x...x...", "x.x.x.x.x.x.x.x.", "xxxxxxxxxxxxxxxx"), .5); q.Rise(at, 4, "snare", .58, .5);
    }

    static void Brawl(Score q, int at, bool last)
    {
        string tune = "e-e-g-e-b---a-g-|g-g-a-g-e---c---|f-f-a-f-d'---b-a-|b-----a-f---d---|" + (last ? "a---c'-b-a---e---|b-----a-f---^d'---|e'---------------|e'-------b---g---" : "e-e-g-e-b---e'---|c'-----b-g---e---|a---c'-b-a---e---|f---a---b---^d---");
        q.S.Tap(at * 16, "crash", .62, 0); q.S.Tap(at * 16, "boom", .5, 0); q.S.Tap(at * 16, "odaiko", 1, 0);
        List<Note> brawl = q.Line("guitar", tune, at, 1.3, -.1, .2, .15, 0, main: true); q.Play("fue", brawl, .85, .25, .35, .15); q.Play("shami", brawl, .9, .15, .15); q.Line("brass", tune, at, .9, 0, .25, 0, -12); if (last) q.Play("trumpet", q.Below(brawl, 3), .75, .3, .25);
        q.Stab(at, 8, last ? R("x--x--x-x-u-----", "x--x--x-w---x-x-") : R("x--x--x-w-------", "x--x--x-x-u-----"), 1.0, .95, .18); q.Power(at, 8, R("x-----x-x-------", "x-----x---x-x-x-"), .5); q.Arp("koto2", at, 8, new int[] { 5, 4, 2, 4, 3, 2, 1, 2 }, 1, 12, .36, .5, .15);
        q.Kick("kick", at, 8, last ? R("x...x...x...x...", "x...x...x...x.x.") : R("x..x..x...x.x...", "x..x..x...x..x.."), .78, .62); q.Drum("snare", at, 8, R("....x.......x...", "....x.......x..o"), .64); q.Drum("odaiko", at, 8, R("x..x..x...x.x...", "x..x..x...x.x.xx"), .5); q.Drum("taiko", at, 8, R("..x..x..x.x..x.x", "..x..x..xxx.xxxx"), .34, -.3); q.Drum("kane", at, 8, R("x...x...x...x..."), .2, .4); q.Drum("open", at, 8, R("..x...x...x...x."), .22); q.S.Tap((at + 4) * 16, "crash", .42, .25); q.Roll("taiko", (at + 7) * 16 + 8, 8, 1, .3, .6);
    }

    // ================================================================ 외우주: 이름 없는 공허 신
    // 다섯 박으로 걸려 넘어지는 의식. 오르간과 합창이 이름을 부르려다 끝내 부르지 못한다. 한 마디가 스무 칸이다
    static Score Void(string name)
    {
        Score q = new Score(name, 138, 20, 4, 36, -3, 64);
        q.Chords(0, "Cm|Ab|Fm|G7"); q.Chords(4, "Cm|Ab|Cm|Db|Fm|G7"); q.Chords(10, "Ab|G7"); q.Chords(12, "Cm|Ab|Eb|Bb|Cm|Ab|Fm|G7"); q.Chords(20, "DbM7|Cm|DbM7|G7|DbM7|G7"); q.Chords(26, "Ab|G7"); q.Chords(28, "Cm|Ab|Eb|Bb|Fm|G7|Cm|Cm");
        q.Section("정적", 0, 4, -4.5); q.Section("의식", 4, 6, -3.2); q.Section("빌드업", 10, 2, -3); q.Section("드롭", 12, 8, 0); q.Section("심연", 20, 6, -5); q.Section("빌드업2", 26, 2, -2.6); q.Section("드롭2", 28, 8, 0);

        q.S.Tap(0, "boom", .7, 0); q.Choir("c-------------------|c-----------e-------|c---------------A---|=B-------------------", 0, "a a o o u", .9, .6); q.Line("tubular", "C...................|C...................|C...................|D...................", 0, .8, .3, .6, .4); q.Line("whale", "C-------------------|................_A,---|F-------------------|G-------------------", 0, .7, -.3, .6, .4, -12); q.Pad("glass", 0, 4, .4, .3, .6); q.Low(0, 4, R("x-------------------"), .5, .1); q.Drum("tick", 0, 4, R("x...x...x...x...x..."), .24, .35);

        // 의식: 다섯 걸음마다 한 번씩 헛디딘다
        q.S.Tap(80, "crash", .4, 0); List<Note> rite = q.Line("violin", "G-------c-------e---|e-------c-------A---|G-------c-------g---|f-------_d-------A---|A-------c-------f---|g-------f-------d---", 4, 1.4, 0, .4, .2, 0, main: true); q.Play("choirT", q.Below(rite, 5), .6, -.2, .5);
        q.Arp("organ", 4, 6, new int[] { 0, 2, 4, 1, 3, 5, 4, 2, 3, 1 }, 1, 0, .6, .3, .25); q.Arp("piano", 4, 6, new int[] { 0, -1, 2, 0, -1, 4, 0, 3, -1, 2 }, 2, -12, .5, .2, .3); q.Low(4, 6, R("x---x---x-----x---x-"), .46, .6); q.Kick("kick", 4, 6, R("x.......x.....x.....", "x.......x.....x...x."), .7, .45); q.Drum("snare", 4, 6, R("....x.......x.......", "....x.......x....oxx"), .52); q.Drum("hat", 4, 6, R("x.xox.xox.xox.xox.xr"), .24); q.Timp(4, 6, R("x.............x.....", "x.......x.....x.x.x."), .42);

        Gaze(q, 10); Name(q, 12, false);

        // 심연: 이름이 하나씩 지워진다
        q.S.Tap(400, "boom", .7, 0); q.S.Sweep(400, 20, .35, true); q.Line("siren", "c-------f-------_a---|g---------------e---|f-------_d-------c---|=B-----------d-------|c-------_a-------f---|g-------=b-------d'---", 20, 1.2, .05, .6, .4, 0, main: true); q.Pad("choir", 20, 6, .5, .4, .6, -12); q.Pad("glass", 20, 6, .4, .4, .5); q.Low(20, 6, R("x-------------------"), .55, .1); q.Arp("bell", 20, 6, new int[] { 4, -1, -1, 2, -1, 5, -1, -1, 3, -1 }, 2, 12, .32, .6, .5, .4); q.Kick("soft", 20, 6, R("x...........x......."), .62, .3); q.Drum("tick", 20, 6, R("x...x...x...x...x..."), .3, -.35); q.Line("tubular", "................C...|C...................|................C...|D...................|................C...|D...................", 20, .7, .3, .6, .3);

        Gaze(q, 26); Name(q, 28, true);
        return q;
    }

    static void Gaze(Score q, int at)
    {
        List<Note> up = q.Line("violin", "c---e---a---c'---e'---|d'---=b---g---d'---....", at, 1.2, 0, .35, .1, 0, main: true); q.Play("choirS", up, .6, .2, .5); q.Play("brass", q.Below(up, 5), .8, -.2, .3); q.Arp("organ", at, 1, new int[] { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9 }, 1, 0, .6, .3, .3); q.Low(at, 2, R("x---x---x---x---x---", "x-x-x-x-x-x-x-x-...."), .44, .6); q.Kick("kick", at, 1, R("x...x...x...x...x..."), .72, .4); q.Rise(at, 2, "snare", .6, .6);
    }

    static void Name(Score q, int at, bool last)
    {
        string tune = "g-----e-c---g---c'---|c'-----b-a---e---a---|b-----g-e---b---e'---|d'-----b-f---b---d'---|" + (last ? "c'---a---f---a---c'---|=b---d'---g'---f'---d'---|c'-------------------|c'-------g-------e---" : "e'---d'-c'-g---e---g---|a---b-c'-e'---c'---a---|c'---a---f---a---c'---|=b---d'---g'---f'---d'---");
        q.S.Tap(at * 20, "crash", .65, 0); q.S.Tap(at * 20, "boom", .55, 0); q.S.Tap(at * 20, "gran", .6, 0);
        List<Note> name = q.Line("synth", tune, at, 1.1, 0, .28, .15, 0, main: true); q.Play("violin", name, .85, .2, .35, .15); q.Line("brass", tune, at, 1.0, -.1, .3, 0, -12); q.Play("choirS", name, last ? .7 : .45, .1, .5); q.Play("choirT", q.Below(name, 5), last ? .7 : .5, -.2, .5);
        q.Stab(at, 8, last ? R("x--x--x---x-w-------", "x--x--x---x-x-u-----") : R("x--x--x---x-w-------"), 1.0, .95, .18); q.Arp("organ", at, 8, new int[] { 0, 2, 4, 1, 3, 5, 4, 2, 3, 1 }, 1, 12, .36, .4, .2); q.Power(at, 8, R("x-----x---x---------"), .46);
        q.Kick("kick", at, 8, last ? R("x...x...x...x...x...") : R("x..x..x...x...x.....", "x..x..x...x...x...x."), .78, .64); q.Drum("snare", at, 8, R("....x.......x.......", "....x.......x...x.xx"), .66); q.Drum("clap", at, 8, R("....x.......x......."), .36); q.Drum("open", at, 8, R("..x...x...x...x...x."), .24); q.Drum("hat", at, 8, R("xoxxxoxxxoxxxoxxxoxr"), .22); q.Timp(at, 8, R("x.........x.........", "x.........x...x.x.x."), .44); q.S.Tap((at + 4) * 20, "crash", .42, .2); q.Roll("tom", (at + 7) * 20 + 12, 8, 1, .3, .55);
    }
}
