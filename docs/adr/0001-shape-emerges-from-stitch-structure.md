# Product shape emerges from stitch structure

A product's 3D shape is computed by relaxing the stitch graph (each stitch has a rest size from its yarn weight and stitch type, linked to its row neighbours and the stitch below) rather than by painting stitches onto a fixed per-product shape template. We chose this so that shaping is real: decreases close a hat crown on their own, and a deviation (a missed decrease, an extra yarn over) visibly changes the product, which is the core "just like real life" promise.

## Considered Options

- **Shape templates per product**: much simpler and guaranteed to look right, but structure becomes cosmetic, so a wrong decrease changes nothing. Kept as a per-product fallback only if the relaxation tracer bullet (a stockinette tube with crown decreases relaxing into a recognisable beanie) fails.

## Consequences

- The relaxation solver is the highest-risk module and is built first, as a tracer bullet.
- Every new stitch type must declare how it changes stitch count and rest size, or the solver cannot shape it.
