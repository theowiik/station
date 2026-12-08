# A minimal greetd login screen: a "login:" line with the user name already
# filled in (and editable), then "password:". Nothing else on the screen.
#
# Usage: greeter <default user> <session command...>
#
# It talks to greetd over its socket (GREETD_SOCK). Each message is a 32-bit
# length in native byte order followed by that many bytes of JSON. See
# greetd-ipc(7).
import getpass
import json
import os
import readline
import socket
import struct
import sys


def recv_exact(sock, n):
    buf = b""
    while len(buf) < n:
        chunk = sock.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("greetd closed the connection")
        buf += chunk
    return buf


def send(sock, msg):
    data = json.dumps(msg).encode()
    sock.sendall(struct.pack("=I", len(data)) + data)
    (length,) = struct.unpack("=I", recv_exact(sock, 4))
    return json.loads(recv_exact(sock, length))


def ask(prompt, default):
    # Put the default in the input line so it can be edited or erased.
    readline.set_startup_hook(lambda: readline.insert_text(default))
    try:
        return input(prompt)
    finally:
        readline.set_startup_hook()


def login(sock, user, cmd):
    """Log in and start the session. Returns None on success, else an error."""
    reply = send(sock, {"type": "create_session", "username": user})
    while reply["type"] == "auth_message":
        kind = reply["auth_message_type"]
        if kind == "secret":
            answer = getpass.getpass("password: ")
        elif kind == "visible":
            answer = input(reply["auth_message"])
        else:
            print(reply["auth_message"])
            answer = None
        reply = send(
            sock, {"type": "post_auth_message_response", "response": answer}
        )

    if reply["type"] == "success":
        reply = send(sock, {"type": "start_session", "cmd": cmd, "env": []})
        if reply["type"] == "success":
            return None

    send(sock, {"type": "cancel_session"})
    if reply.get("error_type") == "auth_error":
        return "wrong password"
    return reply.get("description", "login failed")


def main():
    user, cmd = sys.argv[1], sys.argv[2:]
    sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    sock.connect(os.environ["GREETD_SOCK"])

    print("\033[H\033[2J", end="")  # clear the screen
    while True:
        user = ask("login: ", user).strip() or user
        error = login(sock, user, cmd)
        if error is None:
            return
        print(error + "\n")


main()
