import gleam/dict
import gleam/float
import gleam/int
import gleam/list
import gleam/option.{type Option, None, Some}
import plinth/browser/window
import pream/hooks
import pream/signal
import pream/vnode
import senshi/scene

const spawn_count = 3

const bug_size = 90

const min_distance = 100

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
  BugProps(
    id: String,
    kind: BugKind,
    top: Int,
    left: Int,
    scene_rect: scene.SceneRect,
  )
}

pub fn new(props: BugProps) {
  let bug_pos_state = hooks.use_signal(#(props.left, props.top))

  let last_move_direction = hooks.use_ref(Right)

  let last_loop_ts = hooks.use_ref(0)
  let raf_loop = hooks.use_ref(fn(_ts: Float) { Nil })

  hooks.use_effect(
    fn() {
      let loop = fn(ts: Float) {
        case float.truncate(ts) - last_loop_ts.current >= 33 {
          True -> {
            hooks.set_ref(last_loop_ts, float.truncate(ts))
            Nil
          }

          False -> Nil
        }

        let new_pos =
          linear_move_in(
            signal.value(bug_pos_state),
            last_move_direction.current,
          )

        case
          movement_reached_boundary(
            props.scene_rect,
            last_move_direction.current,
            new_pos,
          )
        {
          True -> {
            alternate_move_from(last_move_direction.current)
            |> hooks.set_ref(last_move_direction, _)

            linear_move_in(
              signal.value(bug_pos_state),
              last_move_direction.current,
            )
            |> signal.set(bug_pos_state, _)

            Nil
          }
          False -> {
            signal.set(bug_pos_state, new_pos)

            Nil
          }
        }

        window.request_animation_frame(raf_loop.current)

        Nil
      }

      hooks.set_ref(raf_loop, loop)

      window.request_animation_frame(raf_loop.current)

      Nil
    },
    [],
  )

  vnode.span()
  |> vnode.class("bug bug--" <> to_str(props.kind))
  |> vnode.prop(
    "style",
    "top: "
      <> int.to_string(signal.value(bug_pos_state).1)
      <> "px; left: "
      <> int.to_string(signal.value(bug_pos_state).0)
      <> "px;",
  )
  |> vnode.id(props.id)
  |> vnode.prop("draggable", "false")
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
pub fn spawn(existing: List(BugProps), scene_rect: scene.SceneRect) {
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
    case try_place(scene_rect, kind, existing, spawn_count) {
      Some(bug) -> list.prepend(acc, bug)
      None -> acc
    }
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

fn does_overlap(new: BugProps, with existing: List(BugProps)) -> Bool {
  list.any(existing, fn(bug) {
    let dx = new.left - bug.left
    let dy = new.top - bug.top
    let dist_squared = dx * dx + dy * dy

    dist_squared < min_distance * min_distance
  })
}

fn try_place(
  scene_rect: scene.SceneRect,
  kind: BugKind,
  existing: List(BugProps),
  attempts: Int,
) -> Option(BugProps) {
  case attempts {
    0 -> None
    _ -> {
      let box_x_unit = scene_rect.2 /. 6.0
      let box_y_unit = scene_rect.3 /. 4.0

      let candidate =
        BugProps(
          id: float.random() |> float.to_string,
          kind:,
          top: rand(
            min_distance / 2,
            float.truncate(scene_rect.3 -. box_y_unit -. int.to_float(bug_size)),
          ),
          left: rand(
            float.truncate(box_x_unit),
            float.truncate(scene_rect.2 -. box_x_unit -. int.to_float(bug_size)),
          ),
          scene_rect:,
        )
      case does_overlap(candidate, existing) {
        True -> try_place(scene_rect, kind, existing, attempts - 1)
        False -> Some(candidate)
      }
    }
  }
}

type BugMoveDirection {
  Left
  Right
  Top
  Bottom
}

fn linear_move_in(pos: #(Int, Int), direction: BugMoveDirection) {
  case direction {
    Left -> #(pos.0 - 1, pos.1)
    Right -> #(pos.0 + 1, pos.1)
    Top -> #(pos.0, pos.1 - 1)
    Bottom -> #(pos.0, pos.1 + 1)
  }
}

fn movement_reached_boundary(
  scene_rect: scene.SceneRect,
  direction: BugMoveDirection,
  pos: #(Int, Int),
) -> Bool {
  let right_limit = float.truncate(scene_rect.2) - bug_size
  let bottom_limit = float.truncate(scene_rect.3) - bug_size
  let left_limit = 0
  let top_limit = 0

  case direction {
    Left -> pos.0 < left_limit
    Right -> pos.0 > right_limit
    Top -> pos.1 < top_limit
    Bottom -> pos.1 > bottom_limit
  }
}

fn alternate_move_from(direction: BugMoveDirection) -> BugMoveDirection {
  case direction {
    Right -> Left
    Left -> Right
    _ -> Right
  }
}
