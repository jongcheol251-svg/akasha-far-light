"""브린의 계약과 시리우스의 외상이 승률을 얼마나 바꾸는지 같은 시드로 비교한다.
실행: python studio/tools/pact-check.py [--runs 96] [--mix 384] [--first 1] [--level novice] [--only none,mix,dark_berry+thin_stem] [--tune 이름=값 ...]
mix는 얻는 것 8개와 대가 8개의 64가지 짝을 고르게 돌려, 얻는 것마다 대가마다의 승률을 한꺼번에 잰다(64의 배수로).
기준: 얻는 것과 대가마다 거절한 판과의 승률 차이가 7%p 안. 다른 프로그램을 방해하지 않게 낮은 우선순위로 돌린다. 동시에 돌리는 수는 --jobs."""
import argparse, json, math, os, re, subprocess, tempfile
from concurrent.futures import ThreadPoolExecutor

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
GODOT = r"C:\Users\Laptop\Tools\Godot\Godot_v4.8-stable_win64_console.exe"
CHUNK = 8


def main():
    a = argparse.ArgumentParser()
    a.add_argument("--runs", type=int, default=96)
    a.add_argument("--jobs", type=int, default=6)
    a.add_argument("--resume", default="", help="멈춘 측정의 폴더. 끝난 묶음은 다시 돌리지 않는다")
    a.add_argument("--mix", type=int, default=384)
    a.add_argument("--first", type=int, default=1)
    a.add_argument("--level", default="novice")
    a.add_argument("--only", default="")
    a.add_argument("--tune", nargs="*", default=[])
    o = a.parse_args()
    text = open(os.path.join(ROOT, "game", "scripts", "data", "pacts.gd"), encoding="utf-8").read()
    names = dict(re.findall(r'^\t"(\w+)": \{"name": "([^"]+)"', text, re.M))
    cases = {"skip": ["pact=skip", "loan=none"], "none": ["pact=none", "loan=none"], "loan": ["pact=none", "loan=always"], "mix": ["pact=mix", "loan=none"]}
    names.update({"skip": "정원을 지나침", "none": "거절(기준)", "loan": "외상만 사용", "mix": "계약 전체"})
    if o.only:
        cases = {k: cases.get(k, ["pact=" + k, "loan=none"]) for k in o.only.split(",")}
    folder = o.resume or tempfile.mkdtemp(prefix="pact-")
    print("결과 폴더:", folder, flush=True)

    def play(job, again=True):
        case, first = job
        out = os.path.join(folder, f"{case}-{first}.jsonl")
        if os.path.exists(out):
            done = open(out, encoding="utf-8").read().splitlines()
            if len(done) == CHUNK:
                return case, [json.loads(l) for l in done]
        r = subprocess.run([GODOT, "--headless", "--path", os.path.join(ROOT, "game"), "--script", "res://tests/run_sim.gd", "--",
                            o.level, str(first), str(CHUNK), out, "progress=standard", *cases[case], *o.tune], capture_output=True, timeout=1800, creationflags=subprocess.IDLE_PRIORITY_CLASS)
        bad = [l for l in r.stderr.decode("utf-8", "replace").splitlines() if "ERROR" in l]
        if bad:
            print("오류", case, first, bad[0])
        lines = open(out, encoding="utf-8").read().splitlines() if os.path.exists(out) else []
        if len(lines) < CHUNK:
            print(f"결과가 모자람: {case} {first} ({len(lines)}판, 종료 {r.returncode})" + (" 다시 돌림" if again else ""), flush=True)
            if again:
                return play(job, False)
        return case, [json.loads(l) for l in lines]

    jobs = [(c, o.first + i) for c in cases for i in range(0, o.mix if c == "mix" else o.runs, CHUNK)]
    got = {c: [] for c in cases}
    with ThreadPoolExecutor(o.jobs) as pool:
        for case, rows in pool.map(play, jobs):
            got[case] += rows
    base = sum(r["won"] for r in got["none"]) / len(got["none"]) if got.get("none") else 0
    for part in range(2) if got.get("mix") else []:
        for r in got["mix"]:
            if r["pact"]:
                got.setdefault(r["pact"][0].split("+")[part], []).append(r)
    for c, rows in got.items():
        n = len(rows)
        win = sum(r["won"] for r in rows) / n
        took = sum(bool(r["pact"]) for r in rows) / n
        r3 = sum(r["region"] >= 3 for r in rows) / n
        spent = sum(r["requests"].get("sirius", 0) for r in rows) / n
        err = math.sqrt(max(win * (1 - win), 0.01) / n)
        stuck = sum(bool(r["problem"]) for r in rows)
        print(f"{names.get(c, c):10} {n}판 승률 {win:4.0%} ({(win - base) * 100:+.0f}%p, 오차 ±{err * 100:.0f}) 지역4 도달 {r3:4.0%} 계약한 판 {took:4.0%} 상점에서 쓴 크레딧 {spent:.0f}" + (f" 문제 {stuck}" if stuck else ""))


main()
