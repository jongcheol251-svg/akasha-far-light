// 폴더를 고르는 창. .NET에 들어 있는 것은 좁은 나무 모양이라, 윈도가 파일을 열 때 쓰는 창을 부른다. 안 되면 옛 창을 쓴다
using System;
using System.Runtime.InteropServices;
using System.Windows.Forms;

static class Folder
{
    public static string Pick(IntPtr owner, string title, string ok, string start)
    {
        try { return Modern(owner, title, ok, start); }
        catch (Exception)
        {
            using (FolderBrowserDialog d = new FolderBrowserDialog { Description = title, SelectedPath = start }) return d.ShowDialog() == DialogResult.OK ? d.SelectedPath : null;
        }
    }

    static string Modern(IntPtr owner, string title, string ok, string start)
    {
        IFileDialog d = (IFileDialog)new Dialog();
        try
        {
            uint o; d.GetOptions(out o); d.SetOptions(o | 0x20 | 0x40 | 0x800); // 폴더만, 실제로 있는 곳만
            d.SetTitle(title); d.SetOkButtonLabel(ok);
            IShellItem at; Guid id = typeof(IShellItem).GUID;
            if (SHCreateItemFromParsingName(start, IntPtr.Zero, ref id, out at) == 0) d.SetFolder(at);
            int r = d.Show(owner);
            if (r == unchecked((int)0x800704C7)) return null; // 취소
            Marshal.ThrowExceptionForHR(r);
            IShellItem got; string path; d.GetResult(out got); got.GetDisplayName(0x80058000, out path);
            return path;
        }
        finally { Marshal.ReleaseComObject(d); }
    }

    [DllImport("shell32.dll", CharSet = CharSet.Unicode)]
    static extern int SHCreateItemFromParsingName(string path, IntPtr context, ref Guid id, out IShellItem item);

    [ComImport, Guid("DC1C5A9C-E88A-4dde-A5A1-60F82A20AEF7")] class Dialog { }

    [ComImport, Guid("43826D1E-E718-42EE-BC55-A1E261C37BFE"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellItem
    {
        void BindToHandler(IntPtr context, ref Guid handler, ref Guid id, out IntPtr result);
        void GetParent(out IShellItem parent);
        void GetDisplayName(uint kind, [MarshalAs(UnmanagedType.LPWStr)] out string name);
    }

    [ComImport, Guid("42f85136-db7e-439c-85f1-e4075d135fc8"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IFileDialog
    {
        [PreserveSig] int Show(IntPtr owner);
        void SetFileTypes(uint count, IntPtr types);
        void SetFileTypeIndex(uint index);
        void GetFileTypeIndex(out uint index);
        void Advise(IntPtr events, out uint cookie);
        void Unadvise(uint cookie);
        void SetOptions(uint options);
        void GetOptions(out uint options);
        void SetDefaultFolder(IShellItem item);
        void SetFolder(IShellItem item);
        void GetFolder(out IShellItem item);
        void GetCurrentSelection(out IShellItem item);
        void SetFileName([MarshalAs(UnmanagedType.LPWStr)] string name);
        void GetFileName([MarshalAs(UnmanagedType.LPWStr)] out string name);
        void SetTitle([MarshalAs(UnmanagedType.LPWStr)] string title);
        void SetOkButtonLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
        void SetFileNameLabel([MarshalAs(UnmanagedType.LPWStr)] string text);
        void GetResult(out IShellItem item);
    }
}
