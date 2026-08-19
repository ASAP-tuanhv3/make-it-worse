# Systems Index

Every system GDD in `design/gdd/`, in design order (Foundation → Core → Feature
→ Presentation → Polish). Update this file whenever a GDD is added.

| System | Document | Tier | Status |
|---|---|---|---|
| Prototype brief (source concept) | [build-a-monster-prototype-brief.md](build-a-monster-prototype-brief.md) | Foundation | Superseded in part by the chamber pivot |
| Procedural chamber | [procedural-chamber.md](procedural-chamber.md) | Foundation | Implemented (ADR-003) |
| Monster in chamber (hunt loop) | [monster-in-chamber.md](monster-in-chamber.md) | Core | Implemented (ADR-004) |
| Monster mutations (vote pool) | [monster-mutations.md](monster-mutations.md) | Feature | Implemented (9 mutations) |
| Chamber lockers (hiding) | [chamber-lockers.md](chamber-lockers.md) | Feature | Implemented (ADR-006) |

## Dependency direction

```
procedural-chamber  ->  monster-in-chamber  ->  monster-mutations
   (the space)            (the occupant)          (what it becomes)
                               |
                               v
                         chamber-lockers
                        (getting away from it)
```

`chamber-lockers` depends on both `procedural-chamber` (it places lockers in the
planner and carves their cells out of the walkable raster) and
`monster-in-chamber` (concealment is defined entirely in terms of that
document's alert modes and last known position).

`monster-mutations` depends on both documents above it: passive mutations modify
the hunt described in `monster-in-chamber`, and Relay Hunger modifies the relay
objective (and Iron Lung the doors) described in `procedural-chamber`.
