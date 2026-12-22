# What is Seam?
Seam is here to help you write your UI/UX and gameplay in a declarative way. This means you write things as how they *should be*, not as *how we get there*.

For example, what if you wanted to animate a button in Roblox? Natively, you would need to use `TweenService` and re-call the `Tween` action every time you do something. You also have to manage all of the in-between steps, such as transitions between hover and press.

In this example, Seam can do all of this for you with just two things: a value to say what your button is doing ("idle", "hover", or "press"), and a Tween state to react to it. You can then just say "this buttons property is equal to this tween", and it will update as your state updates.

## Why is Seam better than others?
Seam is one of the many declarative and reactive state libraries out there. Asking why this is better is a fair question!

In short: **Seam is more performant, feature-rich, and easy-to-use than other declarative + reactive state libraries.**

To begin, it has all of the stuff you would expect out of it, including:
* Source states ("Value") and reaction states (e.g. "Computed" or "Effect")
* Core animation states (Spring and Tween)
* Creation and hydration via `Seam.New` to make your states give objects life
* Extra declarative tools, like `Attribute`, `Tags`, `Children`, and more
* Scopes for memory management (scopes in Seam are optional too)

But you can expect more with this library!

With Seam, you're also getting some cool stuff, including:
* Bezier states, which is handy for curved animation
* Event sequences, making it easy to create a series of events that can be looped and replayed
* Style sheets, for making your interface consistent
* Resource states, which is great for handling async behavior
* Tons of utilities, such as inspecting, locking, safe setting and getting, etc
* Timed cleanup with "lifetime" declaration
* And much more!

**Don't understand what all of this means?** That's okay! You can scroll through the tutorials to get started.

## Performance benchmarks
Seam is incredibly performant, making it a competitive option for your UI and gameplay work.

Below are some reactivity benchmarks compared to other libraries, including bleeding-edge ones. It also includes an old version of Seam (v1.1.0) to compare performance gains in Seam v2.0.

Seam sits just around the performance of bleeding-edge libraries, and crushes established giants. It's leagues faster than Fusion and React-luau, and hovers near the performance of Vide and Charm.

![](./img/chart.svg)

## SCDS Rating
<img src="./img/fie-rating.png" alt="SCDS: FIE" width="88" height="84">

*AI has been used primarily for repetitive and complex tasks, unit testing, and the demo. All technical decisions are still made by myself and the community, and I still have a major hand in Seam's development. AI does not have free reign on the codebase.*