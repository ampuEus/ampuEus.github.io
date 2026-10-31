---
title: How to set minimum height on CodeMirror 6 editor system window
description: Tutorial to set the desired minimum height and last-line focus on CodeMirror 6 via CSS.
# author:
# authors:
date: 2026-10-31 22:09:12 +0100
# last_modified_at: 2026-10-31 22:09:12 +0100
categories: [Programming]
tags: [how to, codemirror]  # TAG names should always be lowercase
toc: true  # (Table of Contents) The default value is on _config.yml
pin: false
math: false
mermaid: false
comments: false
image:
  path: /assets/img/programming/codemirror/codemirror6-height-tutorial.png
  # lqip:
  alt: CodeMirror 6 layout
---

## Objetive

On this tutorial you will learn two thing:

1. Set a minimum height on code editor
2. Set focus on the last line on the editor clicking abode last line

<iframe
  src="/assets/sandbox/codemirror6-minimum-height/index.html"
  width="100%"
  height="350"
  style="border:1px solid #a5a5a5;border-radius:8px;"
></iframe>
_The final result is on the left, and the default configuration is on the right._

## Solution / Workaround

>I don't find an official solution so I implement this **workaround**.
{: .prompt-warning }

First you need to know two CSS classes of CodeMirror:

- `.cm-gutters` → Used to make the [gutter](https://codemirror.net/docs/ref/#view.gutter) extend all the way down.
- `.cm-content` → Used to clicking at the bottom focuses the last line.

So the solution is to override CodeMirror default stile with this:

```css
.cm-gutters, .cm-content {
  min-height: 200px !important; /* Set minimum height */
  max-height: 700px; /* [Optional] To limit editor window on long codes */
}
```

>The `!important` is necessary to override the default styling of CodeMirror's basic theme.
{: .prompt-info }

## Test playground

A simple test playground (on JSFiddle) to see the minimum height in action:

<iframe
  width="100%"
  height="500"
  src="https://jsfiddle.net/dtfk0o1j/embedded/result,html,css,js/"
  frameborder="0"
  allowfullscreen
></iframe>
