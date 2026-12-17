"""Issue #264: push to talk must never answer with the generic bad_event."""

import asyncio

from test_server import HEADER, client, send, until

# Not silence: the brain never transcribes a silent recording.


def voiced(n):
    return b"\x00\x10\x00\xf0" * (n // 4)


def test_quick_tap_without_audio_is_not_a_bad_event():
    async def run():
        async with client() as (ws, s):
            await send(ws, "input.audio.end", pointer=dict(x=1, y=2))
            err = await until(ws, "error")
            assert err["code"] == "audio_empty", err
            # The session still works afterwards.
            await ws.send(HEADER.pack(2, 0, 1) + voiced(160))
            await send(ws, "input.audio.end")
            await until(ws, "task.updated", title="search")

    asyncio.run(run())


def test_talk_while_transcribing_waits_its_turn_and_does_not_leak_audio(monkeypatch):
    # Hands-free listening ends one request while the last is transcribing:
    # it is transcribed after it, with only its own audio, never dropped.
    gate = asyncio.Event()
    calls = []

    class SlowSTT:
        name = "fake:slow"

        async def transcribe(self, pcm, rate):
            calls.append(len(pcm))
            if len(calls) == 1:
                await gate.wait()
            return ""

    monkeypatch.setattr("freefall.server.session.make_stt", lambda *a, **kw: SlowSTT())

    async def run():
        async with client() as (ws, s):
            await ws.send(HEADER.pack(2, 0, 1) + voiced(160))
            await send(ws, "input.audio.end")
            await asyncio.sleep(0.05)
            await ws.send(HEADER.pack(2, 0, 2) + voiced(320))
            await send(ws, "input.audio.end")
            await asyncio.sleep(0.05)
            assert calls == [160], calls  # the second waits for the first
            gate.set()
            await asyncio.sleep(0.05)
            await ws.send(HEADER.pack(2, 0, 3) + voiced(480))
            await send(ws, "input.audio.end")
            await asyncio.sleep(0.05)

    asyncio.run(run())
    assert calls == [160, 320, 480], calls


def test_speech_during_a_task_runs_next_instead_of_busy(monkeypatch):
    heard = iter(["first thing", "second thing"])

    class STT:
        name = "fake:stt"

        async def transcribe(self, pcm, rate):
            return next(heard)

    monkeypatch.setattr("freefall.server.session.make_stt", lambda *a, **kw: STT())

    async def run():
        async with client() as (ws, s):
            started = []
            busy = asyncio.Event()

            async def fake_start(text, **kw):
                started.append(text)
                if len(started) == 1:
                    s.job = asyncio.create_task(busy.wait())  # a task is running

            monkeypatch.setattr(s, "start", fake_start)
            await ws.send(HEADER.pack(2, 0, 1) + voiced(160))
            await send(ws, "input.audio.end")
            await asyncio.sleep(0.1)
            await ws.send(HEADER.pack(2, 0, 2) + voiced(160))
            await send(ws, "input.audio.end")
            await asyncio.sleep(0.2)
            assert started == ["first thing"] and s.queued == ["second thing"]
            busy.set()
            await asyncio.sleep(0.3)
            assert started == ["first thing", "second thing"]

    asyncio.run(run())
