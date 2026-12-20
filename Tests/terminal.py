"""Use a pseudo-terminal and a fake contact helper. No sensor activation."""
import fcntl, os, pty, select, shutil, signal, struct, subprocess, tempfile, termios, time
from pathlib import Path

def exercise(mode):
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp)/'dodge'
        shutil.copy('.build/NeonDodge/dodge', exe)
        helper = Path(tmp)/'contact'
        helper.write_text('#!/bin/sh\nread action\n[ "$action" = start ] || exit 1\n' +
            ('exit 3\n' if mode == 'unsupported' else
             'echo ready\nsleep 0.15\necho left\nsleep 0.15\necho ready\ncat >/dev/null\n'))
        helper.chmod(0o700)
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH',24,80,0,0))
        before = termios.tcgetattr(slave)
        p = subprocess.Popen([str(exe)], stdin=slave, stdout=slave, stderr=slave)
        buf = b''
        def expect(token):
            nonlocal buf
            deadline = time.monotonic()+5
            while token not in buf:
                assert time.monotonic()<deadline, (mode,buf[-250:])
                if select.select([master],[],[],.1)[0]:
                    buf += os.read(master,8192)
            buf = buf.split(token,1)[1]
        try:
            expect(b'Keyboard')
            os.write(master,b'k' if mode in ('keys','signal') else b't')
            if mode=='unsupported':
                expect(b'Unsupported Mac')
            else:
                expect(b'0/19 gates')
                if mode=='keys':
                    os.write(master,b'\x1b[D')
                    expect('│\x1b[0m\x1b[1;96m     /▲\\     \x1b[0m\x1b[90m│\x1b[0m\x1b[90m  ─'.encode())
                    os.write(master,b'd')
                if mode=='touch':
                    expect(b'Lift and wait for READY')
                    expect(b'READY   Swipe')
            if mode=='signal': p.send_signal(signal.SIGINT)
            else: os.write(master,b'q')
            expect(b'\x1b[?1049l')
            assert p.wait(timeout=3)==0
            assert termios.tcgetattr(slave)==before, (before,termios.tcgetattr(slave))
            print('PASS',mode)
        finally:
            if p.poll() is None: p.kill(); p.wait()
            os.close(master);os.close(slave)
for mode in ('keys','signal','touch','unsupported'): exercise(mode)
