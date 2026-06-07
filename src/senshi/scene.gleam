import gleam/result
import plinth/browser/document
import plinth/browser/dom_rect
import plinth/browser/element
import pream/vnode

pub type SceneRect =
  #(Float, Float, Float, Float)

pub fn new() {
  vnode.div()
  |> vnode.class("scene")
}

pub fn collect_scene_rect() {
  use el <- result.try(document.query_selector(".scene"))

  let rect = el |> element.get_bounding_client_rect

  #(
    dom_rect.x(rect),
    dom_rect.y(rect),
    dom_rect.width(rect),
    dom_rect.height(rect),
  )
  |> Ok
}
