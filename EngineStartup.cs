using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

public static class EngineStartup {
    const string Lib = "winsqlite3.dll";
    [UnmanagedFunctionPointer(CallingConvention.Cdecl)]
    delegate int Row(IntPtr ctx, int n, IntPtr values, IntPtr names);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)]
    static extern int sqlite3_open_v2(byte[] path, out IntPtr db, int flags, IntPtr vfs);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)]
    static extern int sqlite3_exec(IntPtr db, string sql, Row callback, IntPtr ctx, IntPtr error);
    [DllImport(Lib, CallingConvention=CallingConvention.Cdecl)]
    static extern int sqlite3_close(IntPtr db);

    static void Exec(IntPtr db, string sql, Row callback=null) {
        int rc=sqlite3_exec(db,sql,callback,IntPtr.Zero,IntPtr.Zero);
        if(rc!=0) throw new IOException("GG 数据库无法操作，请检查版本、文件权限或稍后重试。SQLite "+rc);
    }
    static int Read(IntPtr db) {
        int result=-1, count=0;
        Row cb=delegate(IntPtr ctx,int n,IntPtr values,IntPtr names){
            count++;
            string value=Marshal.PtrToStringAnsi(Marshal.ReadIntPtr(values));
            result=value=="1"?1:value=="0"?0:-1;
            return 0;
        };
        Exec(db,"SELECT CASE WHEN typeof(auto_start)='integer' THEN auto_start ELSE -1 END FROM sub_apps WHERE name='engine'",cb);
        if(count!=1 || result<0) throw new InvalidDataException("无法识别 Engine 自启配置，已停止。");
        return result;
    }
    // -1 = read only. No database creation or schema changes.
    public static int Apply(string path,int wanted,string backup) {
        if(wanted != -1 && wanted != 1) throw new ArgumentException();
        IntPtr db=IntPtr.Zero;
        try {
            int rc=sqlite3_open_v2(Encoding.UTF8.GetBytes(path+"\0"),out db,wanted<0?1:2,IntPtr.Zero);
            if(rc!=0) throw new IOException("无法打开配置，请检查 GG 安装路径及访问权限。");
            if(wanted<0) return Read(db);
            Exec(db,"BEGIN IMMEDIATE");
            int old=Read(db);
            if(old!=wanted){
                Directory.CreateDirectory(backup);
                string file=Path.Combine(backup,"Engine-"+DateTime.Now.ToString("yyyyMMdd-HHmmss-fffffff")+".txt");
                using(var writer=new StreamWriter(new FileStream(file,FileMode.CreateNew,FileAccess.Write)))
                    writer.WriteLine("engine.auto_start="+old);
                Exec(db,"UPDATE sub_apps SET auto_start="+wanted+" WHERE name='engine' AND auto_start="+old);
                if(Read(db)!=wanted) throw new IOException("写入校验失败。");
            }
            Exec(db,"COMMIT");
            return wanted;
        } finally {
            // Closing rolls back any unfinished transaction.
            if(db!=IntPtr.Zero) sqlite3_close(db);
        }
    }
}
