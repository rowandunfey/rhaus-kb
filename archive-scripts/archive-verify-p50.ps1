# Launcher for archive-verify-p50.sh: keeps the PC awake while it runs, then lets it sleep again.
Add-Type -Namespace RHaus -Name Power -MemberDefinition '[System.Runtime.InteropServices.DllImport("kernel32.dll")] public static extern uint SetThreadExecutionState(uint f);'
$ErrorActionPreference = 'Stop'
[RHaus.Power]::SetThreadExecutionState([uint32]2147483649) | Out-Null   # 0x80000001 = ES_CONTINUOUS | ES_SYSTEM_REQUIRED
$ErrorActionPreference = 'Continue'
try {
    & wsl.exe -d Ubuntu -u root -- bash /mnt/c/Users/rowan/Documents/HDD_Archive/archive-verify-p50.sh
} finally {
    [RHaus.Power]::SetThreadExecutionState([uint32]2147483648) | Out-Null   # 0x80000000 = ES_CONTINUOUS (clear)
}
