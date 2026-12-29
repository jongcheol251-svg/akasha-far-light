// 실행기의 일: 새 판이 있는지 묻고, 받고, 맞는 파일인지 확인하고, 풀고, 켠다. 화면은 Window.cs
// 윈도에 들어 있는 컴파일러로 만든다(build.sh). 그래서 C# 5 문법만 쓴다. 보내는 정보는 없다: 공개된 배포 목록을 읽기만 한다
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Linq;
using System.Net;
using System.Reflection;
using System.Security.Cryptography;
using System.Text;
using System.Text.RegularExpressions;
using System.Web.Script.Serialization;

/// 배포판 하나
class Release
{
    public string Tag = "", Title = "", Notes = "", Date = "", Url = "", Sha = "", LauncherUrl = "", LauncherSha = "";
    public long Size, LauncherSize;
    public int Number { get { Match m = Regex.Match(Tag, @"(\d+)$"); return m.Success ? int.Parse(m.Value) : 0; } }
}

class Core
{
    public const string REPO = "jongcheol251-svg/akasha-far-light";
    public const string SELF = "AKASHA-Launcher.exe";
    public string Api = "https://api.github.com/repos/" + REPO, Web = "https://github.com/" + REPO;
    public string Home;
    public List<Release> Releases = new List<Release>();
    /// 목록을 새로 받지 못해 지난번 것을 보여 주는가
    public bool Offline;

    public Core(string home)
    {
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        Home = home ?? PickHome();
        Directory.CreateDirectory(Home);
    }

    /// 실행기 옆의 폴더. 쓸 수 없는 곳이면 사용자 폴더
    static string PickHome()
    {
        string beside = Path.Combine(Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location), "AKASHA-game");
        try
        {
            Directory.CreateDirectory(beside);
            string probe = Path.Combine(beside, ".probe"); File.WriteAllText(probe, ""); File.Delete(probe);
            return beside;
        }
        catch (Exception) { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "AKASHA-game"); }
    }

    static HttpWebRequest Ask(string url)
    {
        HttpWebRequest r = (HttpWebRequest)WebRequest.Create(url);
        r.UserAgent = "AKASHA-Launcher"; r.Timeout = 12000; r.ReadWriteTimeout = 20000;
        return r;
    }

    string Cache { get { return Path.Combine(Home, "releases.json"); } }

    /// 배포 목록을 읽는다. 막히면 가장 새 판의 이름만이라도 알아내고, 그것도 안 되면 지난번 목록을 쓴다
    public void Check()
    {
        Offline = false;
        try
        {
            HttpWebRequest r = Ask(Api + "/releases?per_page=30"); r.Accept = "application/vnd.github+json";
            string text;
            using (WebResponse a = r.GetResponse()) using (StreamReader s = new StreamReader(a.GetResponseStream(), Encoding.UTF8)) text = s.ReadToEnd();
            List<Release> got = Read(text);
            if (got.Count == 0) throw new InvalidDataException("배포 목록이 비어 있습니다.");
            Releases = got;
            File.WriteAllText(Cache, text, new UTF8Encoding(false));
            return;
        }
        catch (Exception) { }
        if (File.Exists(Cache)) try { Releases = Read(File.ReadAllText(Cache, Encoding.UTF8)); } catch (Exception) { }
        try
        {
            // 한 곳에서 여럿이 물으면 목록을 잠시 못 받는다(PC방). 가장 새 판의 주소는 언제나 열려 있다
            HttpWebRequest r = Ask(Web + "/releases/latest"); r.AllowAutoRedirect = false;
            using (WebResponse a = r.GetResponse())
            {
                string tag = (a.Headers["Location"] ?? "").Split('/').Last();
                if (!Regex.IsMatch(tag, @"^playtest-\d+$")) throw new InvalidDataException("새 판을 알 수 없습니다.");
                if (!Releases.Any(x => x.Tag == tag))
                    Releases.Insert(0, new Release { Tag = tag, Title = "AKASHA " + tag, Notes = "바뀐 점을 아직 받지 못했습니다. 잠시 뒤에 다시 확인해 주세요.", Url = Web + "/releases/download/" + tag + "/AKASHA-" + tag + "-debug.zip" });
            }
        }
        catch (Exception) { Offline = true; }
    }

    static List<Release> Read(string text)
    {
        JavaScriptSerializer json = new JavaScriptSerializer(); json.MaxJsonLength = 32 * 1024 * 1024;
        List<Release> all = new List<Release>();
        foreach (object one in (object[])json.DeserializeObject(text))
        {
            Dictionary<string, object> d = (Dictionary<string, object>)one;
            if (true.Equals(d["draft"])) continue;
            Release r = new Release { Tag = (string)d["tag_name"], Title = d["name"] as string ?? "", Notes = d["body"] as string ?? "", Date = (d["published_at"] as string ?? "").Split('T')[0] };
            foreach (object a in (object[])d["assets"])
            {
                Dictionary<string, object> f = (Dictionary<string, object>)a;
                string name = (string)f["name"], sha = f.ContainsKey("digest") ? f["digest"] as string ?? "" : "";
                sha = sha.StartsWith("sha256:") ? sha.Substring(7) : "";
                if (name == SELF) { r.LauncherUrl = (string)f["browser_download_url"]; r.LauncherSha = sha; r.LauncherSize = Convert.ToInt64(f["size"]); }
                else if (name.StartsWith("AKASHA-") && name.EndsWith(".zip")) { r.Url = (string)f["browser_download_url"]; r.Sha = sha; r.Size = Convert.ToInt64(f["size"]); }
            }
            if (r.Url != "") all.Add(r);
        }
        return all.OrderByDescending(x => x.Number).ToList();
    }

    public Release Latest { get { return Releases.FirstOrDefault(); } }

    // ---- 받아 둔 게임 ----

    string FolderOf(string tag) { return Path.Combine(Home, tag); }

    public string GameOf(string tag)
    {
        string folder = FolderOf(tag);
        return Directory.Exists(folder) ? Directory.GetFiles(folder, "AKASHA.exe", SearchOption.AllDirectories).FirstOrDefault() : null;
    }

    /// 받아 둔 것 가운데 가장 새 판. 없으면 ""
    public string Installed()
    {
        return Directory.GetDirectories(Home, "playtest-*").Select(Path.GetFileName).Where(x => Regex.IsMatch(x, @"^playtest-\d+$") && GameOf(x) != null)
            .OrderByDescending(x => int.Parse(x.Substring(9))).FirstOrDefault() ?? "";
    }

    static string Hash(string path)
    {
        using (SHA256 h = SHA256.Create()) using (FileStream f = File.OpenRead(path)) return BitConverter.ToString(h.ComputeHash(f)).Replace("-", "").ToLowerInvariant();
    }

    /// 받는다. 끊겼다가 다시 하면 받은 데서부터 잇는다. say(하는 일, 0~1)가 false를 돌려주면 멈춘다
    void Fetch(string url, string path, long size, string sha, Func<string, double, bool> say)
    {
        string part = path + ".part";
        long have = File.Exists(part) ? new FileInfo(part).Length : 0;
        if (size > 0 && have > size) { File.Delete(part); have = 0; }
        if (size == 0 || have < size)
        {
            HttpWebRequest r = Ask(url);
            if (have > 0) r.AddRange(have);
            using (HttpWebResponse a = (HttpWebResponse)r.GetResponse())
            {
                if (a.StatusCode != HttpStatusCode.PartialContent) have = 0;
                long all = a.ContentLength > 0 ? have + a.ContentLength : size;
                using (Stream from = a.GetResponseStream()) using (FileStream to = new FileStream(part, have > 0 ? FileMode.Append : FileMode.Create))
                {
                    byte[] box = new byte[1 << 17]; int n;
                    DateTime begin = DateTime.UtcNow; long first = have;
                    while ((n = from.Read(box, 0, box.Length)) > 0)
                    {
                        to.Write(box, 0, n); have += n;
                        double secs = (DateTime.UtcNow - begin).TotalSeconds, speed = secs > .5 ? (have - first) / secs : 0;
                        string left = speed > 0 && all > have ? (all - have) / speed < 60 ? "  1분 안에 끝납니다" : string.Format("  약 {0:0}분 남음", Math.Ceiling((all - have) / speed / 60)) : "";
                        if (!say(string.Format("받는 중  {0:0} / {1:0}MB{2}", have / 1048576.0, all / 1048576.0, left), all > 0 ? have / (double)all * .92 : 0)) throw new OperationCanceledException();
                    }
                    if (all > 0 && have != all) throw new IOException("받다가 끊겼습니다. 다시 누르면 이어서 받습니다.");
                }
            }
        }
        say("받은 파일을 확인하는 중", .93);
        if (size > 0 && new FileInfo(part).Length != size || sha != "" && Hash(part) != sha) { File.Delete(part); throw new InvalidDataException("받은 파일이 온전하지 않습니다. 다시 받아 주세요."); }
        if (File.Exists(path)) File.Delete(path);
        File.Move(part, path);
    }

    /// 새 판을 받아 푼다. 다 풀린 뒤에만 제 이름을 붙이므로, 도중에 꺼져도 반쯤 풀린 게임이 켜지지 않는다
    public void Install(Release r, Func<string, double, bool> say)
    {
        string zip = Path.Combine(Home, r.Tag + ".zip"), draft = FolderOf(r.Tag) + ".new";
        if (Directory.Exists(draft)) Directory.Delete(draft, true);
        Fetch(r.Url, zip, r.Size, r.Sha, say);
        string top = Path.GetFullPath(draft) + Path.DirectorySeparatorChar;
        using (ZipArchive z = ZipFile.OpenRead(zip))
        {
            int done = 0;
            foreach (ZipArchiveEntry e in z.Entries)
            {
                string to = Path.GetFullPath(Path.Combine(draft, e.FullName));
                if (!to.StartsWith(top, StringComparison.OrdinalIgnoreCase)) throw new InvalidDataException("압축 파일의 내용이 이상합니다.");
                if (!say("압축을 푸는 중", .94 + .06 * done++ / Math.Max(1, z.Entries.Count))) throw new OperationCanceledException();
                if (e.FullName.EndsWith("/") || e.FullName.EndsWith("\\")) { Directory.CreateDirectory(to); continue; }
                Directory.CreateDirectory(Path.GetDirectoryName(to));
                e.ExtractToFile(to, true);
            }
        }
        if (Directory.GetFiles(draft, "AKASHA.exe", SearchOption.AllDirectories).Length == 0) throw new InvalidDataException("압축 파일 안에 게임이 없습니다.");
        if (Directory.Exists(FolderOf(r.Tag))) Directory.Delete(FolderOf(r.Tag), true);
        Directory.Move(draft, FolderOf(r.Tag));
        File.Delete(zip);
        Tidy(r.Tag);
        say("준비됐습니다", 1);
    }

    /// 실행기가 받아 둔 옛 판을 치운다. 바로 앞의 것 하나는 남긴다. 저장은 다른 곳에 있어 지워지지 않는다
    void Tidy(string now)
    {
        foreach (string old in Directory.GetDirectories(Home, "playtest-*").Select(Path.GetFileName).Where(x => Regex.IsMatch(x, @"^playtest-\d+$") && x != now)
            .OrderByDescending(x => int.Parse(x.Substring(9))).Skip(1))
            try { Directory.Delete(FolderOf(old), true); } catch (Exception) { } // 켜져 있으면 다음에
    }

    // ---- 실행기 자신 ----

    static string Me { get { return Assembly.GetExecutingAssembly().Location; } }

    public bool SelfOld { get { Release r = Latest; return !Offline && r != null && r.LauncherSha != "" && r.LauncherSha != Hash(Me); } }

    /// 새 실행기를 받아 제자리에 둔다. 쓰던 것은 .old로 물러나고 다음에 켤 때 지운다
    public void RenewSelf(Func<string, double, bool> say)
    {
        string fresh = Path.Combine(Home, SELF);
        Fetch(Latest.LauncherUrl, fresh, Latest.LauncherSize, Latest.LauncherSha, say);
        string old = Me + ".old";
        if (File.Exists(old)) File.Delete(old);
        File.Move(Me, old);
        try { File.Move(fresh, Me); } catch (Exception) { File.Move(old, Me); throw; }
    }

    public static void ForgetOld() { try { if (File.Exists(Me + ".old")) File.Delete(Me + ".old"); } catch (Exception) { } }

    /// 배포 글에서 압축 파일 안내와 표시 글자를 덜어 낸 바뀐 점
    public static List<string> Lines(string notes)
    {
        List<string> all = new List<string>();
        foreach (string raw in (notes ?? "").Replace("\r", "").Split('\n'))
        {
            string s = raw.TrimEnd().Replace("**", "").Replace("`", "");
            if (s.StartsWith("아래 Assets의") || s.Contains("압축을 풀고 AKASHA.exe")) continue;
            // 적힌 줄이 창의 너비에 맞춰 끊겨 있으므로 한 문장으로 다시 잇는다
            if (s.StartsWith("  ") && all.Count > 0 && all[all.Count - 1].StartsWith("- ")) { all[all.Count - 1] += " " + s.Trim(); continue; }
            if (s.Trim() == "" && (all.Count == 0 || all[all.Count - 1] == "")) continue;
            all.Add(s.Trim());
        }
        while (all.Count > 0 && all[all.Count - 1] == "") all.RemoveAt(all.Count - 1);
        return all;
    }
}
