# ADR-0004: Applying a zone rect to a window

Status: accepted

**Decision.** Set `kAXPositionAttribute`, then `kAXSizeAttribute`, then `kAXPositionAttribute` again. A size change on the old monitor can be clamped by the window server; the second position call fixes cross-monitor moves. Afterwards read the frame back and log any deviation (an app minimum size, for example). Run on the next main run loop turn after mouse-up so the window server has finished the user drag. Rects are computed from rounded edges (no gaps between adjacent zones).
