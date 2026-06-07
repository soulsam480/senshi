import pream/signal
import pream/vnode

pub type ControlProps {
  ControlProps(playing: signal.Signal(Bool), on_start: fn() -> Nil)
}

pub fn new(props: ControlProps) {
  vnode.button()
  |> vnode.class("controls")
  |> vnode.type_("button")
  |> vnode.child(
    vnode.map_signal(props.playing, fn(playing) {
      case playing {
        True -> vnode.text("Pause")
        False -> vnode.text("Play")
      }
    }),
  )
  |> vnode.on("click", fn(_) {
    case signal.peek(props.playing) {
      False -> props.on_start()
      _ -> Nil
    }
  })
}
