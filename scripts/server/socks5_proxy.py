#!/usr/bin/env python3
import argparse
import errno
import os
import select
import signal
import socket
import struct
import sys
import threading
import time


BUFFER_SIZE = 65536
MAX_CLIENTS = 128
HANDSHAKE_TIMEOUT = 15
CONNECT_TIMEOUT = 15
RELAY_TIMEOUT = 600
SEND_TIMEOUT = 30

REP_GENERAL = 0x01
REP_NOT_ALLOWED = 0x02
REP_NETWORK_UNREACHABLE = 0x03
REP_HOST_UNREACHABLE = 0x04
REP_CONNECTION_REFUSED = 0x05
REP_TTL_EXPIRED = 0x06
REP_COMMAND_NOT_SUPPORTED = 0x07
REP_ADDRESS_NOT_SUPPORTED = 0x08


def log(message):
    timestamp = time.strftime("%Y-%m-%d %H:%M:%S")
    print(f"[{timestamp}] {message}", file=sys.stderr, flush=True)


def recv_exact(sock, size):
    data = bytearray()
    while len(data) < size:
        chunk = sock.recv(size - len(data))
        if not chunk:
            raise ConnectionError("peer closed the connection")
        data.extend(chunk)
    return bytes(data)


def make_reply(reply_code, sockname=None):
    if sockname is None:
        return bytes((5, reply_code, 0, 1, 0, 0, 0, 0, 0, 0))

    host, port = sockname[0], sockname[1]
    if ":" in host:
        packed_host = socket.inet_pton(socket.AF_INET6, host)
        address_type = 4
    else:
        packed_host = socket.inet_pton(socket.AF_INET, host)
        address_type = 1
    return bytes((5, reply_code, 0, address_type)) + packed_host + struct.pack("!H", port)


def read_target(sock, address_type):
    if address_type == 1:
        host = socket.inet_ntoa(recv_exact(sock, 4))
    elif address_type == 3:
        length = recv_exact(sock, 1)[0]
        if length == 0:
            raise ValueError("empty domain name")
        host = recv_exact(sock, length).decode("utf-8", "strict")
    elif address_type == 4:
        host = socket.inet_ntop(socket.AF_INET6, recv_exact(sock, 16))
    else:
        raise ValueError("unsupported address type")

    port = struct.unpack("!H", recv_exact(sock, 2))[0]
    if port == 0:
        raise ValueError("invalid destination port")
    return host, port


def relay(client, remote):
    readers = {client, remote}
    while readers:
        readable, _, _ = select.select(list(readers), [], [], RELAY_TIMEOUT)
        if not readable:
            break

        for source in readable:
            data = source.recv(BUFFER_SIZE)
            destination = remote if source is client else client
            if data:
                destination.sendall(data)
                continue

            readers.remove(source)
            try:
                destination.shutdown(socket.SHUT_WR)
            except OSError:
                pass


def map_connect_error(exc):
    if isinstance(exc, ConnectionRefusedError):
        return REP_CONNECTION_REFUSED
    if isinstance(exc, socket.gaierror):
        return REP_HOST_UNREACHABLE
    if isinstance(exc, TimeoutError):
        return REP_HOST_UNREACHABLE
    if isinstance(exc, OSError):
        if exc.errno == errno.ENETUNREACH:
            return REP_NETWORK_UNREACHABLE
        if exc.errno == errno.EHOSTUNREACH:
            return REP_HOST_UNREACHABLE
        if exc.errno == errno.ETIMEDOUT:
            return REP_TTL_EXPIRED
        if exc.errno in (errno.EACCES, errno.EPERM):
            return REP_NOT_ALLOWED
    return REP_GENERAL


def handle_client(client, peer, semaphore):
    remote = None
    with semaphore:
        try:
            client.settimeout(HANDSHAKE_TIMEOUT)
            version, method_count = recv_exact(client, 2)
            if version != 5 or method_count == 0:
                return

            methods = recv_exact(client, method_count)
            if 0 not in methods:
                client.sendall(bytes((5, 0xFF)))
                return
            client.sendall(bytes((5, 0)))

            version, command, reserved, address_type = recv_exact(client, 4)
            if version != 5 or reserved != 0:
                return
            if command != 1:
                client.sendall(make_reply(REP_COMMAND_NOT_SUPPORTED))
                return

            host, port = read_target(client, address_type)
            remote = socket.create_connection((host, port), timeout=CONNECT_TIMEOUT)
            remote.settimeout(SEND_TIMEOUT)
            client.settimeout(SEND_TIMEOUT)
            client.sendall(make_reply(0, remote.getsockname()))
            relay(client, remote)
        except (ConnectionError, OSError, ValueError, UnicodeError) as exc:
            try:
                client.sendall(make_reply(map_connect_error(exc)))
            except OSError:
                pass
            log(f"client {peer[0]}:{peer[1]} failed: {exc}")
        finally:
            for sock in (client, remote):
                if sock is None:
                    continue
                try:
                    sock.close()
                except OSError:
                    pass


def write_pidfile(path):
    if not path:
        return
    directory = os.path.dirname(path)
    if directory:
        os.makedirs(directory, exist_ok=True)
    with open(path, "w", encoding="ascii") as handle:
        handle.write(f"{os.getpid()}\n")


def remove_pidfile(path):
    if not path:
        return
    try:
        with open(path, "r", encoding="ascii") as handle:
            saved_pid = handle.read().strip()
        if saved_pid == str(os.getpid()):
            os.unlink(path)
    except FileNotFoundError:
        pass
    except OSError as exc:
        log(f"could not remove pid file: {exc}")


def main():
    parser = argparse.ArgumentParser(description="Loopback-only SOCKS5 CONNECT proxy")
    parser.add_argument("--host", default="127.0.0.1")
    parser.add_argument("--port", type=int, default=1080)
    parser.add_argument("--pid-file", default="")
    args = parser.parse_args()

    if not 1 <= args.port <= 65535:
        parser.error("port must be between 1 and 65535")

    listener = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    listener.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    listener.bind((args.host, args.port))
    listener.listen(128)
    listener.settimeout(1)
    write_pidfile(args.pid_file)

    stopping = threading.Event()

    def request_shutdown(signum, _frame):
        log(f"received signal {signum}, shutting down")
        stopping.set()
        try:
            listener.close()
        except OSError:
            pass

    signal.signal(signal.SIGTERM, request_shutdown)
    signal.signal(signal.SIGINT, request_shutdown)
    if signal.getsignal(signal.SIGHUP) != signal.SIG_IGN:
        signal.signal(signal.SIGHUP, request_shutdown)

    semaphore = threading.BoundedSemaphore(MAX_CLIENTS)
    log(f"listening on {args.host}:{args.port} as pid {os.getpid()}")

    try:
        while not stopping.is_set():
            try:
                client, peer = listener.accept()
            except socket.timeout:
                continue
            except OSError:
                if stopping.is_set():
                    break
                raise

            thread = threading.Thread(
                target=handle_client,
                args=(client, peer, semaphore),
                daemon=True,
            )
            thread.start()
    finally:
        stopping.set()
        try:
            listener.close()
        except OSError:
            pass
        remove_pidfile(args.pid_file)
        log("stopped")


if __name__ == "__main__":
    main()
