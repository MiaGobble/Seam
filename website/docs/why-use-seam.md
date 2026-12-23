---
sidebar_position: 1
---

# What is Seam?
Seam is here to help you write your UI/UX and gameplay in a declarative way. This means you write things as how they *should be*, not as *how we get there*.

```luau
-- Don't write
OnEventA:Connect(function()
    DoThing(Object)
end)

OnEventB:Connect(function()
    DoThing(Object)
end)

-- Instead write
Scope:New(Object, {
    Property = Target
})
```

For example, what if you wanted to animate a button in Roblox? Natively, you would need to use `TweenService` and re-call the `Tween` action every time you do something. You also have to manage all of the in-between steps, such as transitions between hover and press.

In this example, Seam can do all of this for you with just two things: a value to say what your button is doing ("idle", "hover", or "press"), and a Tween state to react to it. You can then just say "this buttons property is equal to this tween", and it will update as your state updates.

## Why is Seam better than others?
Seam is one of the many declarative and reactive state libraries out there. Asking why this is better is a fair question!

In short: **Seam is more performant, feature-rich, and easy-to-use than other declarative + reactive state libraries.**

Specifically, Seam is build for animations. In gameplay and UI, this is arguably one of the most important features in the user experience. You shouldn't be putting so much work into how you animate everything, and that is why Seam is build for animation first.

**Don't understand what all of this means?** That's okay! You can scroll through the tutorials to get started.

## Performance benchmarks
Seam is incredibly performant, making it a competitive option for your UI and gameplay work.

You can view the benchmarks on the GitHub page: https://github.com/MiaGobble/Seam
