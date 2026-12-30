"""Live authorization probes against the local lab backend.

Exit code: 0 = all checks secure, 1 = at least one vulnerable, 2 = probe could not run.
"""
import sys
import threading
import time
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "pb"))

import grpc
from google.protobuf.empty_pb2 import Empty
import client_service_pb2 as c, client_service_pb2_grpc as cg
import flunky_service_pb2 as f, flunky_service_pb2_grpc as fg
import message_service_pb2 as m, message_service_pb2_grpc as mg
import player_service_pb2 as p, player_service_pb2_grpc as pg

T = 5
DENIED = (grpc.StatusCode.UNAUTHENTICATED, grpc.StatusCode.PERMISSION_DENIED)
# Fixed loopback target: these probes reset games and kick players.
channel = grpc.insecure_channel("127.0.0.1:11049", options=[("grpc.enable_http_proxy", 0)])
players_api, flunky = pg.PlayerServiceStub(channel), fg.FlunkyServiceStub(channel)
messages, auth = mg.MessageServiceStub(channel), cg.ClientServiceAuthStub(channel)
vulnerable = 0


def report(name, secure):
    global vulnerable
    vulnerable += not secure
    print(f"[{'SECURE' if secure else 'VULNERABLE'}] {name}")


def denied(call):
    """True if rejected for auth reasons; any other error propagates."""
    try:
        call()
    except grpc.RpcError as e:
        if e.code() in DENIED:
            return True
        raise
    return False


def login(name):
    stream = cg.ClientServiceStub(channel).ClientStream(c.ClientStreamReq())
    event = next(e for e in stream if e.HasField("clientRegistered"))
    md = [("client_secret_key", event.clientRegistered.secret)]
    auth.RegisterPlayer(c.RegisterPlayerReq(playerName=name), metadata=md, timeout=T)
    return stream, md  # keep the stream referenced, or the client is dropped


def player_names(md):
    stream = players_api.StreamAllPlayers(Empty(), metadata=md, timeout=T)
    return {x.name for x in next(iter(stream)).players}


def main():
    grpc.channel_ready_future(channel).result(timeout=30)
    seen = []

    def listen():
        try:
            for r in messages.StreamMessages(m.StreamMessageReq()):
                seen.append((r.message.sender, r.message.content))
        except grpc.RpcError:
            pass

    threading.Thread(target=listen, daemon=True).start()
    time.sleep(1)

    report("KickPlayer needs a login", denied(lambda: players_api.KickPlayer(
        p.KickPlayerReq(playerName="x", targetName="y"), timeout=T)))
    report("HardReset needs a login", denied(lambda: flunky.HardReset(Empty(), timeout=T)))
    report("SetRestingPeriod needs a login", denied(lambda: flunky.SetRestingPeriod(
        f.RestingPeriodReq(milliseconds=1000), timeout=T)))

    tag = str(time.time_ns())
    denied(lambda: messages.SendMessage(m.SendMessageReq(
        message=m.Message(sender="Server", content=tag)), timeout=T))
    time.sleep(1)
    report("Chat sender 'Server' cannot be spoofed", ("Server", tag) not in seen)

    alice, bob = f"alice{tag}", f"bob{tag}"
    stream_a, md_a = login(alice)
    stream_b, md_b = login(bob)
    if not {alice, bob} <= player_names(md_b):
        raise RuntimeError("setup failed: players were not registered")
    denied(lambda: players_api.KickPlayer(
        p.KickPlayerReq(playerName="nobody", targetName=alice), metadata=md_b, timeout=T))
    report("Kick under a name the caller does not own is refused", alice in player_names(md_b))

    stream_a.cancel()
    stream_a, md_a = login(alice)
    for name, team in ((alice, 2), (bob, 3)):  # TEAM_A_TEAMS, TEAM_B_TEAMS
        players_api.SwitchTeam(p.SwitchTeamReq(playerName=bob, targetName=name, targetTeam=team),
                               metadata=md_b, timeout=T)
    flunky.ResetGame(f.ResetGameReq(playerName=bob), timeout=T)
    denied(lambda: flunky.SetRestingPeriod(f.RestingPeriodReq(milliseconds=-100000), timeout=T))
    flunky.SelectThrowingPlayer(f.SelectThrowingPlayerReq(playerName=bob, targetName=alice), timeout=T)
    refused = denied(lambda: flunky.Throw(f.ThrowReq(playerName=alice, strength=1), timeout=T))
    report("Throwing for another player is refused", refused)
    if not refused:
        time.sleep(11)  # longest possible drinking time after a hit
        state = next(iter(flunky.StreamState(f.StreamStateReq(), timeout=T))).state
        report("A negative resting period does not freeze the game", state.roundPhase != 4)  # RESTING_PHASE

    preflight = urllib.request.Request(
        "http://127.0.0.1:8080/endpoints.flunky.simulator.FlunkyService/HardReset", method="OPTIONS",
        headers={"Origin": "https://evil.example", "Access-Control-Request-Method": "POST",
                 "Access-Control-Request-Headers": "content-type,x-grpc-web"})
    opener = urllib.request.build_opener(urllib.request.ProxyHandler({}))
    allowed = opener.open(preflight, timeout=T).headers.get("Access-Control-Allow-Origin")
    report("Foreign websites cannot call the API (CORS)", allowed not in ("*", "https://evil.example"))

    before = len(seen)
    denied(lambda: [messages.SendMessage(m.SendMessageReq(
        message=m.Message(sender="x", content=".stoppuhr 2")), timeout=T) for _ in range(100)])
    time.sleep(1)
    started = sum("gestartet" in text for _, text in seen[before:])
    report("Chat stopwatches (one server thread each) are limited", started < 100)
    stream_a.cancel()
    stream_b.cancel()
    return 1 if vulnerable else 0


if __name__ == "__main__":
    try:
        sys.exit(main())
    except Exception as e:
        print(f"[ERROR] {e!r}", file=sys.stderr)
        sys.exit(2)
