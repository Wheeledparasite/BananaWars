"""python3 -m unittest server/test_relay.py"""
import asyncio
import json
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).parent))
import relay as r


class Pipe(asyncio.DatagramProtocol):
    def __init__(self):
        self.got = asyncio.Queue()

    def connection_made(self, transport):
        self.out = transport

    def datagram_received(self, data, address):
        self.got.put_nowait(data)


class Line:
    async def dial(self, port):
        self.reader, self.writer = await asyncio.open_connection("127.0.0.1", port)
        return self

    async def ask(self, **message):
        self.writer.write(json.dumps(message).encode() + b"\n")
        return await self.hear()

    async def hear(self):
        return json.loads(await asyncio.wait_for(self.reader.readline(), 2) or b"{}")


async def pipe():
    return (await asyncio.get_running_loop().create_datagram_endpoint(Pipe, local_addr=("127.0.0.1", 0)))[1]


class RelayTest(unittest.IsolatedAsyncioTestCase):
    async def asyncSetUp(self):
        self.relay = r.Relay("127.0.0.1", (41000, 41040))
        self.port = await self.relay.start(0)
        self.lines = []

    async def asyncTearDown(self):
        for line in self.lines:
            line.writer.close()
        await self.relay.stop()

    async def line(self):
        self.lines.append(await Line().dial(self.port))
        return self.lines[-1]

    async def pair(self):
        host, guest = await self.line(), await self.line()
        code = (await host.ask(do="host", v=4))["code"]
        ticket = await guest.ask(do="join", v=4, code=code)
        return host, guest, code, ticket, await host.hear()

    async def test_packets_cross_both_ways(self):
        host, guest, code, ticket, notice = await self.pair()
        self.assertRegex(code, "^[%s]{5}$" % r.LETTERS)
        self.assertEqual(ticket["leg"], notice["guest"])
        self.assertNotEqual(ticket["key"], notice["key"])
        leg = ("127.0.0.1", ticket["leg"])
        a, b, stranger = await pipe(), await pipe(), await pipe()
        b.out.sendto(b"early", leg)
        a.out.sendto(b"BW" + bytes.fromhex(notice["key"]), leg)
        b.out.sendto(b"BW" + bytes.fromhex(ticket["key"]), leg)
        await asyncio.sleep(.05)
        stranger.out.sendto(b"let me in", leg)
        a.out.sendto(b"to guest", leg)
        b.out.sendto(b"to host", leg)
        self.assertEqual(await asyncio.wait_for(b.got.get(), 1), b"to guest")
        self.assertEqual(await asyncio.wait_for(a.got.get(), 1), b"to host")
        await asyncio.sleep(.05)
        self.assertTrue(a.got.empty() and b.got.empty() and stranger.got.empty())

    async def test_refusals(self):
        host, guest, code, _, _ = await self.pair()
        self.assertIn("no", await guest.ask(do="join", v=4, code="ZZZZZ"))
        self.assertIn("no", await guest.ask(do="join", v=4, code=["x"]))
        self.assertIn("VERSION", (await guest.ask(do="join", v=3, code=code))["no"])
        for _ in range(r.SEATS - 1):
            self.assertIn("leg", await guest.ask(do="join", v=4, code=code))
        self.assertEqual((await guest.ask(do="join", v=4, code=code))["no"], "ROOM FULL")
        for _ in range(r.JOINS_PER_MINUTE):
            answer = await guest.ask(do="join", v=4, code="ZZZZZ")
        self.assertIn("TOO MANY", answer["no"])

    async def test_code_is_freed_and_reclaimed(self):
        host, guest, code, _, _ = await self.pair()
        host.writer.close()
        await asyncio.sleep(.1)
        self.assertEqual((await guest.ask(do="join", v=4, code=code))["no"], "NO ROOM WITH THAT CODE")
        self.assertEqual(len(self.relay.legs), 1, "the match in progress keeps its port")
        again, rival = await self.line(), await self.line()
        self.assertEqual((await again.ask(do="host", v=4, want=code))["code"], code)
        self.assertNotEqual((await rival.ask(do="host", v=4, want=code))["code"], code)

    async def test_junk_closes_only_that_line(self):
        host, guest, code, _, _ = await self.pair()
        for junk in [b"\x00\xff\n", b"[1]\n", b"x" * 5000 + b"\n", b'{"do":"dance"}\n']:
            bad = await self.line()
            bad.writer.write(junk)
            self.assertEqual(await asyncio.wait_for(bad.reader.read(), 2), b"")
        self.assertEqual(await host.ask(do="ping"), {"ok": "ping"})

    async def test_idle_ports_return(self):
        await self.pair()
        free = len(self.relay.free)
        next(iter(self.relay.legs)).used -= 60
        await asyncio.sleep(5.2)
        self.assertEqual((len(self.relay.legs), len(self.relay.free)), (0, free + 1))


if __name__ == "__main__":
    unittest.main()
