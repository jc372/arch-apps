#!/usr/bin/env python3
"""Runs arch-apps inside a VM installed by arch-minimal's VM test, never on this computer.

Needs arch-minimal next to this repo, after `python3 test/vm-test.py install` there: its build/test/windows.img then
holds an installed system (user tester). This boots that disk, unlocks it, logs in on the serial console, fetches
this checkout from a web server on the host (in QEMU's user network the VM's default gateway is the host), and installs, runs
and removes catalog items with bin/arch-apps, answering sudo's password prompts. The console goes to
arch-minimal/build/test/apps.log.
"""
import http.server, importlib.util, os, socketserver, subprocess, sys, tarfile, threading, time

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MINIMAL = os.path.join(os.path.dirname(HERE), "arch-minimal")
spec = importlib.util.spec_from_file_location("vmtest", os.path.join(MINIMAL, "test", "vm-test.py"))
vmtest = importlib.util.module_from_spec(spec); spec.loader.exec_module(vmtest)

# This checkout's tracked and new files, as a tarball served on the host's loopback only.
serve = os.path.join(MINIMAL, "build", "test", "serve")
os.makedirs(serve, exist_ok=True)
files = subprocess.run(["git", "ls-files", "-co", "--exclude-standard"], cwd=HERE, text=True, capture_output=True).stdout.split()
with tarfile.open(os.path.join(serve, "arch-apps.tar.gz"), "w:gz") as tar:
    for f in files:
        if not f.startswith(("build/", "test/")):
            tar.add(os.path.join(HERE, f), arcname="arch-apps/" + f)
handler = lambda *a, **k: http.server.SimpleHTTPRequestHandler(*a, directory=serve, **k)
server = socketserver.TCPServer(("127.0.0.1", 0), handler)
port = server.server_address[1]
threading.Thread(target=server.serve_forever, daemon=True).start()

STEPS = sys.argv[1:] or [
    "list",
    "install moonlight gaming-tools oomd",
    "install obsidian",
    "install sunshine-virtual-monitor",
    "install shrew",
    "run remove-orphans clear-package-cache",
    "remove moonlight",
    "list",
]

vm = vmtest.VM("apps", ["windows.img"], live=False)
results = []
try:
    vm.answer(r"(?i)passphrase for", vmtest.PASSPHRASE, timeout=300)
    vm.answer(r"testbox login:", "tester", timeout=300)
    vm.answer(r"Password:", vmtest.PASSWORD, timeout=60)
    vm.expect(r"\$ ", timeout=60)
    vm.send(f"curl -fsS http://$(ip route | awk '/^default/ {{print $3}}'):{port}/arch-apps.tar.gz | tar -xz && cd arch-apps && echo FETCHED-$((6*7))\r")
    vm.expect(r"FETCHED-42", timeout=120)
    asked = False
    for step in STEPS:
        # A step starting with ! is a shell command (the x86 scripts); anything else is an arch-apps command.
        command = step[1:] if step.startswith("!") else f"bin/arch-apps {step}"
        vm.send(f"{command}; echo STEP-DONE-$((6*7))=$?\r")
        while True:
            found = vm.expect(r"(\[sudo\] password for tester|STEP-DONE-42=(\d+))", timeout=3600)
            if found.group(2) is not None:
                results.append((step, int(found.group(2))))
                print(f"{'ok  ' if found.group(2) == '0' else 'FAIL'}  {step}  (exit {found.group(2)})", flush=True)
                break
            vm.send(vmtest.PASSWORD + "\r")
    vm.send("sudo poweroff\r")
    try:
        vm.answer(r"password for tester", vmtest.PASSWORD, timeout=20)
    except TimeoutError:
        pass
    vm.process.wait(timeout=120)
finally:
    vm.stop()
    server.shutdown()
sys.exit(1 if any(code for step, code in results if "shrew" not in step) else 0)
