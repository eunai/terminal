# Load a font file installed for the current user into this session and tell running apps, as
# Windows' own font install does: AddFontResource, then a WM_FONTCHANGE broadcast. install.sh runs it
# after copying the font and registering it, so the font works before the next sign-in.
#   powershell.exe -NoProfile -ExecutionPolicy Bypass -File load-font.ps1 C:\path\to\font.ttf
param([Parameter(Mandatory = $true)][string]$Path)

Add-Type -Namespace TerminalInstall -Name Font -MemberDefinition @'
[DllImport("gdi32.dll", CharSet = CharSet.Unicode)]
public static extern int AddFontResource(string path);
[DllImport("user32.dll", CharSet = CharSet.Unicode)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint msg, UIntPtr wParam, IntPtr lParam, uint flags, uint timeout, out UIntPtr result);
'@

if ([TerminalInstall.Font]::AddFontResource($Path) -eq 0) {
    [Console]::Error.WriteLine("could not load $Path")
    exit 1
}
$HWND_BROADCAST = [IntPtr]0xffff
$WM_FONTCHANGE = 0x001D
$SMTO_ABORTIFHUNG = 0x0002
$result = [UIntPtr]::Zero
[void][TerminalInstall.Font]::SendMessageTimeout($HWND_BROADCAST, $WM_FONTCHANGE, [UIntPtr]::Zero, [IntPtr]::Zero, $SMTO_ABORTIFHUNG, 1000, [ref]$result)
