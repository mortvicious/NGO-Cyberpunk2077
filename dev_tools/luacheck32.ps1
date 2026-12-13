# Compile-only syntax check of Lua files with a 32-bit Lua 5.3 library already on this PC (nothing is run).
# Must be started with the 32-bit PowerShell (SysWOW64). usage: luacheck32.ps1 <file.lua> [more...]
$src = @'
using System;
using System.Runtime.InteropServices;
public static class Lua53 {
    const string D = @"C:\Windows\Installer\Razer\Razer Synapse\lua5.3.dll";
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern IntPtr luaL_newstate();
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern int luaL_loadbufferx(IntPtr L, byte[] buff, UIntPtr sz, string name, string mode);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern IntPtr lua_tolstring(IntPtr L, int idx, IntPtr len);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern void lua_settop(IntPtr L, int idx);
    [DllImport(D, CallingConvention = CallingConvention.Cdecl)] public static extern void lua_close(IntPtr L);
    public static string Check(IntPtr L, string path) {
        byte[] b = System.IO.File.ReadAllBytes(path);
        string name = "@" + System.IO.Path.GetFileName(path);
        int rc = luaL_loadbufferx(L, b, (UIntPtr)b.Length, name, "t");
        string msg = null;
        if (rc != 0) { msg = Marshal.PtrToStringAnsi(lua_tolstring(L, -1, IntPtr.Zero)); }
        lua_settop(L, 0);
        return msg;
    }
}
'@
Add-Type -TypeDefinition $src
$L = [Lua53]::luaL_newstate()
$bad = 0
foreach ($f in $args) {
    $m = [Lua53]::Check($L, $f)
    if ($m) { $bad++; "FAIL  $m" } else { "ok    " + [System.IO.Path]::GetFileName($f) + "  (" + (Get-Item -LiteralPath $f).Length + " bytes)" }
}
[Lua53]::lua_close($L)
exit $bad
