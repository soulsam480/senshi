import gleam/int
import pream/vnode

pub fn new(state: #(Int, Int)) {
  vnode.div()
  |> vnode.class("score")
  |> vnode.child(vnode.text("Score: " <> int.to_string(state.1)))
}
