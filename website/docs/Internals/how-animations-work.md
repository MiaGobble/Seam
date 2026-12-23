---
sidebar_position: 7
---

# How animations work
Springs and tweens are states, so anything that can read a `Value` can read an animation. What makes them different is that their value changes every frame until they settle.

## One loop for everything
Seam has a single list of moving animations and one connection to `PreRender` (`Heartbeat` on the server). Each frame, it opens a batch, moves every animation in the list, and then flushes once. If ten springs feed one computed, that computed runs once per frame, not ten times.

An animation that reaches its target leaves the list. When the list is empty, Seam disconnects from the frame signal. A thousand springs at rest cost nothing per frame.

## What happens when the target changes
An animation listens to the state you give it. When that state changes, the animation stores the new target and joins the list. The flush that delivered the target doesn't move it there. That happens on the next frames (unless it's a tween with a time of 0), and each one is a new change in [the graph](/docs/Internals/the-graph#sources-and-nodes).

If the target changes halfway through:

* A **spring** keeps its position and velocity, and bends toward the new target.
* A **tween** starts over from where it is now, and takes its full time to reach the new target.

## Springs use the clock, not steps
Many spring libraries add a little velocity and move a little each frame. Their motion depends on your frame rate, and a long frame can make them shoot off.

Seam solves the spring's equation instead. It keeps the position, velocity, and time the motion started with, and works out exactly where the spring should be *now*. A spring at 30 FPS follows the same path as one at 240 FPS, just with fewer points on it. This is also why [`MaxAnimationFPS`](/docs/API/utilities/Configure#maxanimationfps-number) makes animations choppier but not slower.

If you change the speed or dampening while a spring is moving, Seam works out where it is and how fast it's going, and starts a new motion from there. Without that step, the new speed would apply to the whole motion, including the part that already happened, and the spring would jump.

A spring settles once its distance from the target and its velocity are both within 0.001. Then it snaps to the exact target.

## Animating more than numbers
The math only works on numbers, so Seam splits other types up. A `UDim2` becomes four numbers, a `Vector3` becomes three, and each number gets its own motion. They're put back together at the end of each step.

Some types get special treatment:

* **Colors** are converted to [Oklab](https://bottosson.github.io/posts/oklab/), which is designed around how people see color. Animating red to green in RGB goes through a muddy brown. In Oklab, the colors in between stay brighter.
* **CFrames** become a position, a rotation axis, and an angle.

Types that can't be split into numbers, like strings, booleans, and enums, jump straight to the new target.
