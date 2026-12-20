"""Drive the Terminal edition in a pseudo-terminal with a fake contact helper. No sensor activation."""
import fcntl, os, pty, select, shutil, signal, struct, subprocess, tempfile, termios, time
from pathlib import Path

SESSION = '''case "$1" in
--play) echo up; sleep 0.3; echo tap; sleep 0.4; echo up ;;
--swipes) echo ready; sleep 0.15; echo left; sleep 0.15; echo ready ;;
esac
cat >/dev/null
'''
HELPERS = {'unsupported': 'exit 3\n', 'early': 'echo up\necho ready\nsleep 0.3\nexit 4\n'}

def exercise(mode):
    with tempfile.TemporaryDirectory() as tmp:
        exe = Path(tmp)/'notrackpad'
        shutil.copy('.build/NoTrackpad-Terminal/notrackpad', exe)
        helper = Path(tmp)/'contact'
        helper.write_text('#!/bin/sh\n[ "$1" = --check ] && exit 0\nread action\n[ "$action" = start ] || exit 1\n'
                          + HELPERS.get(mode, SESSION))
        helper.chmod(0o700)
        master, slave = pty.openpty()
        fcntl.ioctl(slave, termios.TIOCSWINSZ, struct.pack('HHHH', 24, 80, 0, 0))
        before = termios.tcgetattr(slave)
        p = subprocess.Popen([str(exe)], stdin=slave, stdout=slave, stderr=slave, env=dict(os.environ, CFFIXED_USER_HOME=tmp))
        buf = b''
        def expect(token):
            nonlocal buf
            token = token.encode() if isinstance(token, str) else token
            deadline = time.monotonic() + 8
            while token not in buf:
                assert time.monotonic() < deadline, (mode, token, buf[-400:])
                if select.select([master], [], [], .1)[0]:
                    buf += os.read(master, 65536)
            buf = buf.split(token, 1)[1]
        send = lambda b: os.write(master, b)
        try:
            expect('Touch ID (experimental)')
            if mode in ('orbit-keys', 'signal', 'flow'):
                send(b't'); expect('Controls      Keyboard')
            if mode == 'orbit-keys':
                send(b'1'); expect('Starting in'); send(b' ')
                expect('Space   Tap inside gold'); send(b' ')
                send(b'n'); expect('Orbit   ')
            elif mode == 'signal':
                send(b'2'); send(b' '); expect('0/19 gates')
                p.send_signal(signal.SIGINT)
            elif mode == 'flow':
                send(b'f')
                for step in (1, 2, 3):
                    expect(f'F L O W   ·   {step} / 3'); send(b' ')
                    expect(f'Flow {step}/3'); send(b'n')
                expect('F L O W   C O M P L E T E'); expect('Total  ')
                expect('Press any key'); send(b'x'); expect('Last Flow')
            elif mode == 'orbit-touch':
                send(b'1'); send(b' ')
                expect('Tap Touch ID inside gold'); expect('Lift your finger'); expect('Tap Touch ID inside gold')
                send(b'n'); expect('Controls')
            elif mode == 'dodge-touch':
                send(b'2'); send(b' ')
                expect('Lift and wait for READY'); expect('READY   Swipe')
                send(b'n'); expect('Controls')
            elif mode == 'span-touch':
                send(b'3'); send(b' ')
                expect('Lift your finger to drop'); expect('Hold Touch ID to grow')
                send(b'n'); expect('Controls')
            elif mode == 'unsupported':
                send(b'3'); send(b' ')
                expect('unsupported on this Mac'); expect('Keyboard (Touch ID unavailable)')
            elif mode == 'early':
                send(b'1'); send(b' '); expect('ended early')
            if mode != 'signal':
                send(b'q')
            expect(b'\x1b[?1049l')
            assert p.wait(timeout=3) == 0
            assert termios.tcgetattr(slave) == before
            print('PASS', mode)
        finally:
            if p.poll() is None: p.kill(); p.wait()
            os.close(master); os.close(slave)

for mode in ('orbit-keys', 'signal', 'flow', 'orbit-touch', 'dodge-touch', 'span-touch', 'unsupported', 'early'):
    exercise(mode)
