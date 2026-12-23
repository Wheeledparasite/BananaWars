#!/usr/bin/env python3
"""Room server for Banana Wars.

Hosts ask for a room and get a five letter code. Guests hand the code back and
both sides then talk through one UDP port on this machine, so nobody has to open
a port at home and nobody sees anyone else's address. The game itself still runs
on the host's computer. This only passes packets along.

    python3 relay.py                      # TCP 27890, UDP 27900-28411
    python3 relay.py --port 5000 --legs 5001-5200

Needs Python 3.8 or newer and nothing else.
"""
import argparse
import asyncio
import json
import random
import re
import secrets
import time

LETTERS = "BCDFGHJKMNPQRSTVWXYZ"
CODE = re.compile("[%s]{5}" % LETTERS)
SEATS = 7               # guests per room
ROOMS_PER_ADDRESS = 16  # students in one dorm share an address
JOINS_PER_MINUTE = 30   # keeps strangers from guessing codes
QUIET = 45.0            # seconds before a silent control line is dropped
IDLE = 20.0             # seconds before an unused leg is closed
BYTES_PER_SECOND = 600_000


class Leg(asyncio.DatagramProtocol):
    """One UDP port shared by a host and one guest."""

    def __init__(self, server, port):
        self.server = server
        self.port = port
        self.keys = {"host": secrets.token_bytes(16), "guest": secrets.token_bytes(16)}
        self.hello = {b"BW" + key: side for side, key in self.keys.items()}
        self.host = self.guest = None
        self.used = time.monotonic()
        self.budget = BYTES_PER_SECOND
        self.filled = self.used
        self.socket = None

    def connection_made(self, transport):
        self.socket = transport

    def datagram_received(self, data, address):
        # Each side proves who it is with its key. That also tells this server
        # which address its router picked for this port.
        side = self.hello.get(data) if len(data) == 18 else None
        if side:
            setattr(self, side, address)
            self.used = time.monotonic()
            return
        if address == self.host:
            other = self.guest
        elif address == self.guest:
            other = self.host
        else:
            return
        if other is None:
            return
        now = time.monotonic()
        self.budget = min(BYTES_PER_SECOND, self.budget + (now - self.filled) * BYTES_PER_SECOND)
        self.filled = self.used = now
        if self.budget < len(data):
            return
        self.budget -= len(data)
        self.server.packets += 1
        self.server.bytes += len(data)
        self.socket.sendto(data, other)

    def error_received(self, problem):
        pass


class Room:
    def __init__(self, code, version, writer, address):
        self.code = code
        self.version = version
        self.writer = writer
        self.address = address
        self.legs = []


class Relay:
    def __init__(self, bind="0.0.0.0", legs=(27900, 28411), most=500):
        self.bind = bind
        self.free = list(range(legs[0], legs[1] + 1))
        random.shuffle(self.free)
        self.most = most
        self.rooms = {}
        self.legs = set()
        self.joins = {}
        self.packets = self.bytes = 0

    async def start(self, port):
        self.door = await asyncio.start_server(self.greet, self.bind, port, limit=1024)
        self.chores = asyncio.ensure_future(self.sweep())
        return self.door.sockets[0].getsockname()[1]

    async def stop(self):
        self.chores.cancel()
        self.door.close()
        for leg in list(self.legs):
            self.drop(leg)
        for room in list(self.rooms.values()):
            room.writer.close()

    async def greet(self, reader, writer):
        address = writer.get_extra_info("peername")[0]
        room = None
        try:
            while True:
                line = await asyncio.wait_for(reader.readline(), QUIET)
                if not line:
                    return
                ask = json.loads(line)
                if not isinstance(ask, dict):
                    return
                do = ask.get("do")
                if do == "ping":
                    say(writer, ok="ping")
                elif do == "host" and room is None:
                    room = self.open(ask, writer, address)
                    if room is None:
                        return
                elif do == "join":
                    await self.join(ask, writer, address)
                else:
                    return
                await writer.drain()
        except (asyncio.TimeoutError, ConnectionError, ValueError):
            # ValueError covers bad JSON and lines that are too long.
            pass
        finally:
            # A match in progress keeps its legs. Only new guests need the room.
            if room and self.rooms.get(room.code) is room:
                del self.rooms[room.code]
            writer.close()

    def open(self, ask, writer, address):
        mine = sum(room.address == address for room in self.rooms.values())
        if len(self.rooms) >= self.most or mine >= ROOMS_PER_ADDRESS:
            say(writer, no="ROOM SERVER IS FULL")
            return None
        code = ask.get("want")
        if not isinstance(code, str) or not CODE.fullmatch(code) or code in self.rooms:
            code = None
        while code is None or code in self.rooms:
            code = "".join(secrets.choice(LETTERS) for _ in range(5))
        room = Room(code, ask.get("v"), writer, address)
        self.rooms[code] = room
        say(writer, ok="host", code=code)
        return room

    async def join(self, ask, writer, address):
        now = time.monotonic()
        tries = [at for at in self.joins.get(address, []) if now - at < 60]
        self.joins[address] = tries + [now]
        if len(tries) >= JOINS_PER_MINUTE:
            return say(writer, no="TOO MANY TRIES / WAIT A MINUTE")
        code = ask.get("code")
        room = self.rooms.get(code) if isinstance(code, str) else None
        if room is None:
            return say(writer, no="NO ROOM WITH THAT CODE")
        if room.version != ask.get("v"):
            return say(writer, no="THAT ROOM RUNS ANOTHER VERSION")
        room.legs = [leg for leg in room.legs if leg in self.legs]
        if len(room.legs) >= SEATS:
            return say(writer, no="ROOM FULL")
        leg = await self.wire()
        if leg is None:
            return say(writer, no="ROOM SERVER IS FULL")
        room.legs.append(leg)
        say(room.writer, guest=leg.port, key=leg.keys["host"].hex())
        say(writer, ok="join", leg=leg.port, key=leg.keys["guest"].hex())

    async def wire(self):
        loop = asyncio.get_running_loop()
        for _ in range(min(8, len(self.free))):
            port = self.free.pop(0)
            leg = Leg(self, port)
            try:
                await loop.create_datagram_endpoint(lambda: leg, local_addr=(self.bind, port))
            except OSError:
                self.free.append(port)
                continue
            self.legs.add(leg)
            return leg
        return None

    def drop(self, leg):
        self.legs.discard(leg)
        leg.socket.close()
        self.free.append(leg.port)

    async def sweep(self):
        while True:
            await asyncio.sleep(5)
            now = time.monotonic()
            for leg in [leg for leg in self.legs if now - leg.used > IDLE]:
                self.drop(leg)
            self.joins = {who: at for who, at in self.joins.items() if now - at[-1] < 60}


def say(writer, **message):
    if not writer.is_closing():
        writer.write(json.dumps(message).encode() + b"\n")


async def main():
    parser = argparse.ArgumentParser(description="Room server for Banana Wars")
    parser.add_argument("--port", type=int, default=27890, help="TCP port for room codes")
    parser.add_argument("--legs", default="27900-28411", help="UDP ports, one per guest")
    parser.add_argument("--bind", default="0.0.0.0")
    parser.add_argument("--rooms", type=int, default=500)
    args = parser.parse_args()
    first, last = (int(n) for n in args.legs.split("-"))
    relay = Relay(args.bind, (first, last), args.rooms)
    port = await relay.start(args.port)
    print("Rooms on TCP %d, games on UDP %d-%d" % (port, first, last), flush=True)
    while True:
        packets, moved = relay.packets, relay.bytes
        await asyncio.sleep(60)
        if relay.rooms or relay.legs:
            print("%d rooms, %d guests, %d packets/s, %.1f KB/s" % (
                len(relay.rooms), len(relay.legs), (relay.packets - packets) / 60,
                (relay.bytes - moved) / 60000), flush=True)


if __name__ == "__main__":
    try:
        asyncio.run(main())
    except KeyboardInterrupt:
        pass
