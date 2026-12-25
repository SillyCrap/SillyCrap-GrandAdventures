#!/usr/bin/env python3
"""Experimental scheduler contract, NOT a live Godot world loader.

Use exact authored/baked IDs, world-space bounding boxes and dependencies.
This executable reference has no scene-tree/physics side effects. A runtime
adapter must certify and attach real geometry/collision before reporting ready.
No eviction in stage one: preserve roaming NPC, encounter and save semantics.
"""
from dataclasses import dataclass
from enum import Enum, auto
from math import isfinite

Point = tuple[float, float]


@dataclass(frozen=True)
class Chunk:
    key: str
    bounds: tuple[float, float, float, float]  # x0,z0,x1,z1
    dependencies: tuple[str, ...] = ()

    def within(self, p: Point, radius: float) -> bool:
        x, z = p
        x0, z0, x1, z1 = self.bounds
        return max(x0-x, 0, x-x1)**2 + max(z0-z, 0, z-z1)**2 <= radius**2


@dataclass(frozen=True)
class Seat:
    # An authoritative host seat, local or remote. Use world positions, not
    # client-supplied coordinates. Non-mountain modes reserve return destination.
    slot: int
    position: Point
    velocity: Point = (0, 0)
    camera: Point | None = None


class State(Enum):
    MISSING = auto()
    BUILDING = auto()
    BUILT = auto()      # detached only; not safe to enter
    ATTACHED = auto()   # scene entered; not yet verified collision
    READY = auto()      # real physics and content certification passed
    FAILED = auto()


class StreamScheduler:
    def __init__(self, chunks, near_radius=64.0, prediction_seconds=4.0):
        chunks = tuple(chunks)
        self.chunks = {c.key: c for c in chunks}
        if len(chunks) != len(self.chunks):
            raise ValueError("duplicate chunk ID")
        if not isfinite(near_radius) or near_radius < 1 or not isfinite(prediction_seconds) or prediction_seconds < 0:
            raise ValueError("invalid prefetch policy")
        for c in chunks:
            x0, z0, x1, z1 = c.bounds
            if not c.key or not all(map(isfinite, c.bounds)) or x0 > x1 or z0 > z1:
                raise ValueError("invalid chunk bounds")
            if any(d not in self.chunks for d in c.dependencies):
                raise ValueError("unknown dependency")
        self.state = {k: State.MISSING for k in self.chunks}
        self.radius = near_radius
        self.horizon = prediction_seconds
        self.priority = {}
        self.reservations = {}  # named route/checkpoint/cinematic/transport pins
        for k in self.chunks:
            self._closure(k, set(), set())

    def _closure(self, key, active, done):
        if key in active:
            raise ValueError("dependency cycle")
        if key in done:
            return done
        active.add(key)
        for d in self.chunks[key].dependencies:
            self._closure(d, active, done)
        active.remove(key)
        done.add(key)
        return done

    def _request(self, key, rank):
        for d in self._closure(key, set(), set()):
            self.priority[d] = min(rank, self.priority.get(d, rank))

    def _near(self, p, radius):
        if not all(map(isfinite, p)):
            raise ValueError("invalid world position")
        return sorted(c.key for c in self.chunks.values() if c.within(p, radius))

    def reserve(self, owner: str, keys):
        keys = tuple(keys)
        if any(k not in self.chunks for k in keys):
            raise ValueError("unknown reserved chunk")
        self.reservations[owner] = keys

    def release(self, owner):
        self.reservations.pop(owner, None)

    def update(self, seats):
        """Recompute pending work, keeping all existing resident chunks."""
        self.priority.clear()
        for keys in self.reservations.values():
            for key in keys:
                self._request(key, 0)
        seen = set()
        for s in seats:
            if s.slot in seen:
                raise ValueError("duplicate authoritative seat")
            seen.add(s.slot)
            x, z = s.position
            vx, vz = s.velocity
            if not all(map(isfinite, (x, z, vx, vz))):
                raise ValueError("invalid world position or velocity")
            for key in self._near(s.position, self.radius):
                self._request(key, 0)
            # Sweep samples along velocity; no gap between sample circles.
            # An actual game adapter must use route graph/destination pins too:
            # directional prediction alone cannot anticipate ferries/teleports.
            dx, dz = vx*self.horizon, vz*self.horizon
            distance = (dx*dx+dz*dz)**0.5
            steps = max(1, int(distance / max(1.0, self.radius/2))+1)
            if steps > 4096:
                raise ValueError("implausible authoritative speed")
            for i in range(1, steps+1):
                p = (x+dx*i/steps, z+dz*i/steps)
                for key in self._near(p, self.radius):
                    self._request(key, 1)
            if s.camera is not None:
                for key in self._near(s.camera, self.radius):
                    self._request(key, 2)

    def next_build(self):
        """Single detached worker; build once, attach later on engine thread."""
        if any(s in (State.BUILDING, State.BUILT, State.ATTACHED) for s in self.state.values()):
            return None
        eligible = [key for key in self.priority if self.state[key] == State.MISSING
                    and all(self.state[d] == State.READY for d in self.chunks[key].dependencies)]
        if not eligible:
            return None
        key = min(eligible, key=lambda k: (self.priority[k], k))
        self.state[key] = State.BUILDING
        return key

    def mark_built(self, key):
        self._advance(key, State.BUILDING, State.BUILT)

    def mark_attached(self, key):
        self._advance(key, State.BUILT, State.ATTACHED)

    def certify_ready(self, key, collision_ok, content_ok):
        if not collision_ok or not content_ok:
            self._advance(key, State.ATTACHED, State.FAILED)
        else:
            self._advance(key, State.ATTACHED, State.READY)

    def fail(self, key):
        if self.state[key] not in (State.BUILDING, State.BUILT, State.ATTACHED):
            raise ValueError("cannot fail an inactive build")
        self.state[key] = State.FAILED

    def _advance(self, key, before, after):
        if self.state[key] != before:
            raise ValueError("invalid state transition")
        self.state[key] = after

    def can_arrive(self, destination: Point, required=()):
        """Require all overlapping chunks and explicit portal/route dependencies."""
        keys = set(self._near(destination, 0.0))
        if not keys:   # unknown floor is never safe
            return False
        keys.update(required)
        if any(k not in self.chunks for k in keys):
            return False
        return all(self.state[d] == State.READY
                   for k in keys for d in self._closure(k, set(), set()))

import unittest


class ContractTests(unittest.TestCase):
    def setUp(self):
        # Synthetic boxes intentionally overlap along boundary. These are not
        # production route coordinates or a real-world manifest.
        self.chunks = [Chunk("base", (-20,-20,20,20)),
                       Chunk("hut", (0,0,80,80), ("base",)),
                       Chunk("bog", (80,0,120,80), ("hut",)),
                       Chunk("town", (120,0,180,80), ("bog",)),
                       Chunk("peak", (500,500,560,560), ("base",))]
        self.s = StreamScheduler(self.chunks, near_radius=8, prediction_seconds=4)

    def ready(self, key):
        self.assertEqual(self.s.next_build(), key)
        self.s.mark_built(key)
        self.s.mark_attached(key)
        self.s.certify_ready(key, True, True)

    def test_startup_does_not_construct_far_world(self):
        self.s.update([Seat(1, (40,40))])
        self.ready("base")
        self.ready("hut")
        self.assertIsNone(self.s.next_build())
        self.assertEqual(self.s.state["town"], State.MISSING)
        self.assertEqual(self.s.state["peak"], State.MISSING)

    def test_no_partial_arrival_or_second_worker(self):
        self.s.update([Seat(1, (40,40))])
        self.assertEqual(self.s.next_build(), "base")
        self.assertIsNone(self.s.next_build())
        self.s.mark_built("base")
        self.assertFalse(self.s.can_arrive((40,40)))
        self.assertIsNone(self.s.next_build())
        self.s.mark_attached("base")
        self.assertIsNone(self.s.next_build())
        self.s.certify_ready("base", True, True)
        self.ready("hut")
        self.assertTrue(self.s.can_arrive((40,40)))

    def test_prediction_crosses_intermediate_cells(self):
        self.s.update([Seat(1, (40,40), (30,0))])
        for key in ("base","hut","bog","town"):
            self.ready(key)
        self.assertEqual(self.s.state["peak"], State.MISSING)

    def test_union_and_disconnect_without_eviction(self):
        self.s.update([Seat(1,(40,40)),Seat(5,(525,525))])
        self.ready("base")
        self.ready("hut")
        self.ready("peak")
        self.assertTrue(self.s.can_arrive((525,525)))
        self.s.update([Seat(1,(40,40))])
        self.assertEqual(self.s.state["peak"],State.READY)
        self.assertIsNone(self.s.next_build())

    def test_destination_reserve_and_camera_not_player(self):
        self.s.reserve("ferry:seat1",["town"])
        self.s.update([Seat(1,(40,40),camera=(525,525))])
        for key in ("base","hut","bog","town","peak"):
            self.ready(key)
        self.assertTrue(self.s.can_arrive((160,40)))
        self.s.release("ferry:seat1")
        self.assertEqual(self.s.state["town"],State.READY)

    def test_border_and_outside(self):
        self.s.update([Seat(1,(40,40))])
        self.ready("base")
        self.ready("hut")
        self.assertFalse(self.s.can_arrive((80,40)))
        self.assertFalse(self.s.can_arrive((999,999)))
        self.assertFalse(self.s.can_arrive((40,40),["missing"]))
        self.s.update([Seat(1,(80,40))])
        self.ready("bog")
        self.assertTrue(self.s.can_arrive((80,40)))

    def test_failure_blocks_dependents_not_unrelated(self):
        self.s.update([Seat(1,(40,40)),Seat(3,(525,525))])
        self.ready("base")
        self.assertEqual(self.s.next_build(),"hut")
        self.s.mark_built("hut")
        self.s.mark_attached("hut")
        self.s.certify_ready("hut",False,True)
        self.ready("peak")
        self.s.reserve("job",["town"])
        self.s.update([])
        self.assertIsNone(self.s.next_build())
        self.assertFalse(self.s.can_arrive((160,40)))
        self.assertEqual(self.s.state["hut"],State.FAILED)

    def test_recomputed_queue_drops_old_camera(self):
        self.s.update([Seat(1,(40,40),camera=(525,525))])
        self.ready("base")
        self.ready("hut")
        self.s.update([Seat(1,(40,40))])
        self.assertIsNone(self.s.next_build())

    def test_manifest_rejects_bad_graph(self):
        for chunks in ([Chunk("x",(0,0,1,1),("y",))],
                       [Chunk("x",(0,0,1,1),("x",))],
                       [Chunk("x",(0,0,1,1)),Chunk("x",(0,0,1,1))],
                       [Chunk("x",(0,0,-1,1))]):
            with self.assertRaises(ValueError):
                StreamScheduler(chunks)

    def test_invalid_transitions_and_authoritative_seats(self):
        with self.assertRaises(ValueError):
            self.s.mark_attached("hut")
        with self.assertRaises(ValueError):
            self.s.update([Seat(1,(40,40)),Seat(1,(40,40))])
        with self.assertRaises(ValueError):
            self.s.update([Seat(2,(float("nan"),0))])
        with self.assertRaises(ValueError):
            self.s.reserve("bad",["does_not_exist"])


if __name__ == "__main__":
    unittest.main(verbosity=2)
