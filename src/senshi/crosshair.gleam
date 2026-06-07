import gleam/bool
import gleam/dynamic/decode
import gleam/float
import gleam/int
import plinth/browser/document
import pream/hooks
import pream/signal
import pream/vnode
import senshi/scene
import senshi/utils

const crosshair_buffer = 20

pub fn new(scene_rect: signal.Signal(scene.SceneRect)) {
  let position = hooks.use_signal(#(0, 0))

  let position_decoder = {
    use client_x <- decode.field("clientX", decode.int)
    use client_y <- decode.field("clientY", decode.int)

    decode.success(#(client_x, client_y))
  }

  document.add_event_listener("mousemove", fn(ev) {
    case decode.run(utils.raw_event(ev), position_decoder) {
      Ok(pos) -> {
        use <- bool.guard(!is_in_rect(signal.peek(scene_rect), pos), Nil)

        signal.set(position, pos)
        Nil
      }
      _ -> Nil
    }
  })

  vnode.span()
  |> vnode.class("crosshair")
  |> vnode.prop(
    "style",
    signal.map(position, fn(pos) {
      "left: "
      <> int.to_string(int.min(pos.0, pos.0 - 40))
      <> "px;"
      <> "top: "
      <> int.to_string(int.min(pos.1, pos.1 - 40))
      <> "px;"
    }),
  )
  |> vnode.child(
    vnode.img()
    |> vnode.src("/crosshair.png")
    |> vnode.prop("height", "80px")
    |> vnode.prop("width", "80px")
    |> vnode.element,
  )
}

fn is_in_rect(rect: #(Float, Float, Float, Float), pos: #(Int, Int)) {
  let x_end = { rect.0 +. rect.2 } |> float.floor |> float.truncate
  let y_end = { rect.1 +. rect.3 } |> float.floor |> float.truncate

  let pos_x_with_buf = pos.0 + crosshair_buffer
  let pos_y_with_buf = pos.1 + crosshair_buffer

  pos_x_with_buf >= float.truncate(rect.0)
  && pos_x_with_buf <= x_end
  && pos_y_with_buf >= float.truncate(rect.1)
  && pos_y_with_buf <= y_end
}
