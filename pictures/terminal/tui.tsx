/** @jsxImportSource @opentui/solid */
// Shows the picture at the bottom of the start screen, where the window has room.
import { Plugin } from "@opencode/plugin/tui"
import { NativeImage } from "@opentui/core"
import { useTerminalDimensions } from "@opentui/solid"
import { createMemo, onCleanup, Show } from "solid-js"
import { face } from "./picture.json"

// A character is about twice as tall as it is wide, so this is a square.
const COLUMNS = 22
const LINES = 11
// The name, the prompt and the line at the bottom, with some room around them.
const OTHER_LINES = 22

const cat = await NativeImage.load(face)

// The picture on this color. Behind a transparent one the terminal's own
// background would show, which is not the color OpenCode paints.
function onColor(color) {
  const pixels = new Uint8Array(cat.width * cat.height * 4)
  const dot = color.toInts()
  for (let at = 0; at < pixels.length; at += dot.length) pixels.set(dot, at)
  const plain = NativeImage.fromRgba(pixels, cat.width, cat.height)
  const picture = plain.composite(cat)
  plain.dispose()
  return picture
}

function Picture(props) {
  const terminal = useTerminalDimensions()
  const picture = createMemo(() => {
    const made = onColor(props.theme.background.base)
    onCleanup(() => made.dispose())
    return made
  })
  return (
    <Show when={terminal().height >= LINES + OTHER_LINES}>
      <box width="100%" alignItems="center" flexShrink={0}>
        <image source={picture()} fit="fit" protocol="auto" width={COLUMNS} height={LINES} />
      </box>
    </Show>
  )
}

export default Plugin.define({
  id: "loucoder.look",
  setup: (context) => context.ui.slot({ before: "home.footer", render: () => <Picture theme={context.theme} /> }),
})
