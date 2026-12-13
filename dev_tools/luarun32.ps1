# Run one Lua script with a 32-bit Lua 5.3 library already on this PC (for the offline mock test).
# Must be started with the 32-bit PowerShell (SysWOW64). usage: luarun32.ps1 <script.lua>
$src = @'
using System;
using System.Runtime.InteropServices;
public static class Lua53Run {
    const string D = @"C:\Windows\Installer\Razer\Razer Synapse\lua5.3.dll";
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern IntPtr luaL_newstate();
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern void luaL_openlibs(IntPtr L);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern int luaL_loadfilex(IntPtr L, string filename, string mode);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern int lua_pcallk(IntPtr L, int nargs, int nresults, int errfunc, IntPtr ctx, IntPtr k);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern IntPtr lua_tolstring(IntPtr L, int idx, IntPtr len);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern void lua_close(IntPtr L);
    public static string Run(string path) {
        IntPtr L = luaL_newstate();
        luaL_openlibs(L);
        int rc = luaL_loadfilex(L, path, "t");
        if (rc == 0) { rc = lua_pcallk(L, 0, 0, 0, IntPtr.Zero, IntPtr.Zero); }
        string msg = null;
        if (rc != 0) { msg = Marshal.PtrToStringAnsi(lua_tolstring(L, -1, IntPtr.Zero)); }
        lua_close(L);
        return msg;
    }
}
'@
Add-Type -TypeDefinition $src
$m = [Lua53Run]::Run($args[0])
if ($m) { "SCRIPT ERROR: $m"; exit 1 } else { "script finished"; exit 0 }
