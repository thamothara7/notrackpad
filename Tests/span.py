"""Drive Span in a pseudo-terminal with a fake contact helper. No sensor activation."""
import fcntl, os, pty, select, shutil, signal, struct, subprocess, tempfile, termios, time
from pathlib import Path

FAKE = {
    # One held contact of 0.4 s grows a 7-column bridge, then the finger lifts.
    'touch': 'echo up\nsleep 0.3\necho tap\nsleep 0.4\necho up\ncat >/dev/null\n',
    'unsupported': 'exit 3\n',
    'early': 'echo up\nsleep 0.3\nexit 4\n',
}

def exercise(mode):
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp)/'span'
        shutil.copy('.build/Span/span', exe)
        helper = Path(tmp)/'contact'
        helper.write_text('#!/bin/sh\n[ "$1" = --check ] && exit 0\nread action\n[ "$action" = start ] || exit 1\n' +
                          FAKE.get(mode, 'exit 1\n'))
        helper.chmod(0o700)
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 80, 0, 0))
        before = termios.tcgetattr(slave)
        env = dict(os.environ, CFFIXED_USER_HOME=tmp)
        p = subprocess.Popen([str(exe)], stdin=slave, stdout=slave, stderr=slave, env=env)
        buf = b''
        def expect(token):
            nonlocal buf
            token = token.encode() if isinstance(token, str) else token
            deadline = time.monotonic() + 6
            while token not in buf:
                assert time.monotonic() < deadline, (mode, buf[-300:])
                if select.select([master], [], [], .1)[0]:
                    buf += os.read(master, 8192)
            buf = buf.split(token, 1)[1]
        try:
            expect('Touch ID   ·   Experimental')
            os.write(master, b'k' if mode in ('keys', 'signal') else b't')
            if mode == 'unsupported':
                expect('unsupported. Try K')
            elif mode == 'early':
                expect('ended early')
            else:
                expect('45s')
                if mode == 'keys':
                    os.write(master, b' ')
                    expect('Space   Drop the bridge')
                    time.sleep(0.3)
                    os.write(master, b' ')
                    expect('crossed')
                if mode == 'touch':
                    expect('Lift your finger to drop')
                    expect('Hold Touch ID to grow')
            if mode == 'signal':
                p.send_signal(signal.SIGINT)
            else:
                os.write(master, b'q')
            expect(b'\x1b[?1049l')
            assert p.wait(timeout=3) == 0
            assert termios.tcgetattr(slave) == before
            print('PASS', mode)
        finally:
            if p.poll() is None: p.kill(); p.wait()
            os.close(master); os.close(slave)

for mode in ('keys', 'signal', 'touch', 'unsupported', 'early'):
    exercise(mode)
