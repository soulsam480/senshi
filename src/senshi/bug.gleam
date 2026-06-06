import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import pream/vnode

const spawn_count = 5

pub type BugKind {
  // 2
  Imu
  // 3
  Garou
  // 3
  Mazon
  // 4
  Lelouch
  // 5
  Spider
  // 5
  Sambit
}

pub type BugProps {
  BugProps(id: String, kind: BugKind, top: Int, left: Int)
}

pub fn new(props: BugProps) {
  vnode.span()
  |> vnode.class("bug bug--" <> to_str(props.kind))
  |> vnode.prop(
    "style",
    "top: "
      <> int.to_string(props.top)
      <> "%;"
      <> "left: "
      <> int.to_string(props.left)
      <> "%;",
  )
  |> vnode.id(props.id)
  |> vnode.child(
    vnode.img()
    |> vnode.src(asset_path(props.kind))
    |> vnode.prop("height", "90px")
    |> vnode.prop("width", "90px")
    |> vnode.element,
  )
}

/// make a pool of 20 bugs in total
/// then randomise and slice
pub fn spawn() {
  dict.from_list([
    #(Imu, 5),
    #(Garou, 3),
    #(Mazon, 3),
    #(Lelouch, 4),
    #(Spider, 5),
    #(Sambit, 5),
  ])
  |> dict.fold([], fn(parent, kind, count) {
    parent
    |> list.append(
      int.range(0, count, [], fn(acc, _) { list.prepend(acc, kind) }),
    )
  })
  |> list.sample(spawn_count)
  |> list.fold([], fn(acc, kind) {
    let top_random =
      rand(100, 400)
      |> int.to_float
      |> float.multiply(0.1)
      |> float.truncate

    let left_random =
      rand(100, 900)
      |> int.to_float
      |> float.multiply(0.1)
      |> float.truncate

    acc
    |> list.prepend(BugProps(
      id: float.random() |> float.to_string,
      kind:,
      top: top_random,
      left: left_random,
    ))
  })
}

pub fn score_for(kind: BugKind) -> Int {
  case kind {
    Imu -> 20
    Garou -> 15
    Mazon -> 12
    Lelouch -> 10
    Spider -> 5
    Sambit -> 1
  }
}

fn to_str(kind: BugKind) -> String {
  case kind {
    Imu -> "imu"
    Garou -> "garou"
    Mazon -> "mazon"
    Lelouch -> "lelouch"
    Spider -> "spider"
    Sambit -> "sambit"
  }
}

fn asset_path(kind: BugKind) -> String {
  case kind {
    Imu -> "imu.png"
    Garou -> "garou.png"
    Mazon -> "mazon.png"
    Sambit -> "sambit.png"
    Lelouch -> "lelouch.png"
    Spider -> "spider.png"
  }
}

fn rand(min: Int, max: Int) -> Int {
  { float.random() *. int.to_float(max - min + 1) +. int.to_float(min) }
  |> float.truncate
}
