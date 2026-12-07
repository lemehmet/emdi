---
title: A sample
tags: [fixture]
---

# A Heading

Some *text* with `inline code`, a [web link](https://example.com), a
[link to another document](other.md) and a [link to a place](#second-part).

- [x] a finished task
- [ ] an open task

> [!WARNING]
> Mind the gap.

```swift
struct Greeting {
    let name: String
    func text() -> String { return "Hello, \(name)" }
}
```

```mermaid
graph TD
    A[Open a file] --> B{Is it markdown?}
    B -->|yes| C[Show it]
    B -->|no| D[Show it anyway]
```

```mermaid
this is not a diagram
```

![a blue square](img/square.png)

![a remote badge](https://example.com/badge.svg)

| Left | Right |
|:-----|------:|
| a    |     1 |

<details><summary>Raw HTML is kept</summary>but scripts are not</details>

<script>window.pwned = "script tag";</script>
<img src="img/missing.png" onerror="window.pwned = 'event handler'">
<a href="javascript:window.pwned = 'javascript link'" id="bad-link">bad link</a>
<input type="text" value="not a checkbox">
<style>h1 { display: none }</style>

## Second Part

A footnote[^1].

[^1]: The footnote's text.
