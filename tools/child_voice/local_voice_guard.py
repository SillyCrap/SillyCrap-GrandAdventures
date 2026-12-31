"""Fail-closed OS network guard for optional speech workers, before ONNX import.
Linux: immutable inherited seccomp restrictions, no networking descriptors.
Windows: verify active explicit outbound block rules for this interpreter.
No socket connection, network discovery, firewall mutation or private logs.
"""
import ctypes
import ctypes.util
import errno
import json
import os
import pathlib
import stat
import subprocess
import sys

_DENY = (
    "socket", "socketpair", "socketcall", "connect", "bind", "listen",
    "accept", "accept4", "sendto", "sendmsg", "sendmmsg",
    "recvfrom", "recvmsg", "recvmmsg", "getsockname", "getpeername",
    "setsockopt", "getsockopt", "shutdown",
    "io_uring_setup", "io_uring_enter", "io_uring_register",
)
_linux_locked = False

def enforce():
    if sys.platform.startswith("linux"):
        _linux()
    elif sys.platform == "win32":
        _windows()
    else:
        raise RuntimeError("No verified offline voice guard on this platform.")

def _linux():
    global _linux_locked
    if _linux_locked:
        return
    # A worker uses only stdin/stdout/stderr pipes; never inherit a socket
    # that could be written using an otherwise permitted write() syscall.
    for fd in range(3):
        if stat.S_ISSOCK(os.fstat(fd).st_mode):
            raise RuntimeError("Untrusted network descriptor")
    fd_names = os.listdir("/proc/self/fd")
    for value in fd_names:
        fd = int(value)
        if fd > 2:
            try:
                os.close(fd)
            except OSError as exc:
                if exc.errno != errno.EBADF:
                    raise
    library = ctypes.util.find_library("seccomp")
    if not library:
        raise RuntimeError("libseccomp missing")
    sec = ctypes.CDLL(library)
    sec.seccomp_init.argtypes = [ctypes.c_uint32]
    sec.seccomp_init.restype = ctypes.c_void_p
    sec.seccomp_syscall_resolve_name.argtypes = [ctypes.c_char_p]
    sec.seccomp_syscall_resolve_name.restype = ctypes.c_int
    sec.seccomp_rule_add.argtypes = [ctypes.c_void_p, ctypes.c_uint32, ctypes.c_int, ctypes.c_uint]
    sec.seccomp_rule_add.restype = ctypes.c_int
    sec.seccomp_load.argtypes = [ctypes.c_void_p]
    sec.seccomp_load.restype = ctypes.c_int
    sec.seccomp_release.argtypes = [ctypes.c_void_p]
    sec.seccomp_release.restype = None
    context = sec.seccomp_init(0x7FFF0000)  # SCMP_ACT_ALLOW
    if not context:
        raise RuntimeError("Unable to initialize seccomp")
    try:
        denied = set()
        for name in _DENY:
            number = sec.seccomp_syscall_resolve_name(name.encode("ascii"))
            if number < 0:
                if name in ("socket", "connect", "sendto"):
                    raise RuntimeError("Incomplete network syscall coverage")
                continue
            if number not in denied:
                if sec.seccomp_rule_add(context, 0x00050000 | errno.EPERM, number, 0) != 0:
                    raise RuntimeError("Cannot deny a network syscall")
                denied.add(number)
        if sec.seccomp_load(context) != 0:
            raise RuntimeError("Unable to enforce offline process")
    finally:
        sec.seccomp_release(context)
    # In-process verification: create NO connection and use NO destination.
    # Any ability to create an AF_INET socket is an immediate fail-closed.
    import socket
    try:
        unsupported = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    except OSError as exc:
        if exc.errno not in (errno.EPERM, errno.EACCES):
            raise RuntimeError("Unexpected network guard result") from exc
    else:
        unsupported.close()
        raise RuntimeError("Offline process guard was ineffective")
    _linux_locked = True

def _windows():
    # Only verify, never create a new rule or grant privileges. User setup
    # installs explicit per-program blocks and warns about shared Python.
    paths = sorted({str(pathlib.Path(sys.executable).resolve()).lower(),
                    str(pathlib.Path(getattr(sys, "_base_executable", sys.executable)).resolve()).lower()})
    script = r"""
$ErrorActionPreference='Stop'
$profiles=@(Get-NetFirewallProfile -PolicyStore ActiveStore)
if ($profiles.Count -ne 3 -or @($profiles | Where-Object { $_.Enabled -ne $true }).Count -ne 0) { exit 2 }
$rules=Get-NetFirewallRule -PolicyStore ActiveStore -Enabled True -Direction Outbound -Action Block |
 Where-Object { $_.Profile -eq 'Any' -and $_.DisplayName -like 'SillyCrap local speech offline*' }
$apps=@()
foreach($rule in $rules) {
  $port=$rule | Get-NetFirewallPortFilter
  $addr=$rule | Get-NetFirewallAddressFilter
  $service=$rule | Get-NetFirewallServiceFilter
  $iface=$rule | Get-NetFirewallInterfaceTypeFilter
  if ($port.Protocol -eq 'Any' -and $port.LocalPort -eq 'Any' -and $port.RemotePort -eq 'Any' -and
      $addr.LocalAddress -eq 'Any' -and $addr.RemoteAddress -eq 'Any' -and
      $service.Service -eq 'Any' -and $iface.InterfaceType -eq 'Any') {
      $apps+=($rule | Get-NetFirewallApplicationFilter | ForEach-Object { $_.Program })
  }
}
ConvertTo-Json -Compress -InputObject $apps
"""
    exe = pathlib.Path(os.environ.get("SystemRoot", r"C:\Windows")) / "System32" / "WindowsPowerShell" / "v1.0" / "powershell.exe"
    if not exe.is_file():
        raise RuntimeError("Firewall verification unavailable")
    result = subprocess.run([str(exe), "-NoProfile", "-NonInteractive", "-Command", script],
                            capture_output=True, text=True, timeout=12, check=True)
    blocked = json.loads(result.stdout)
    if isinstance(blocked, str):
        blocked = [blocked]
    if not isinstance(blocked, list):
        raise RuntimeError("Invalid firewall verification result")
    blocked = {str(pathlib.Path(p).resolve()).lower() for p in blocked}
    if not set(paths).issubset(blocked):
        raise RuntimeError("Required local speech outbound block is absent")
