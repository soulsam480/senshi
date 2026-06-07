import gleam/bool
import gleam/list
import gleam/result
import plinth/browser/document
import plinth/browser/element
import plinth/browser/event
import plinth/browser/window
import plinth/javascript/global
import pream
import pream/hooks
import pream/signal
import pream/vnode
import senshi/bug
import senshi/controls
import senshi/crosshair
import senshi/scene
import senshi/score

const min_bugs_to_trigger = 1

pub fn main() -> pream.PreactComponent {
  let is_playing = hooks.use_signal(False)
  let scene_rect = hooks.use_signal(#(0.0, 0.0, 0.0, 0.0))
  // TODO: this will be filled after game has started
  let bugs_state = hooks.use_signal([])
  let scored_bugs = hooks.use_signal([])

  let total_score =
    signal.map(scored_bugs, fn(s) {
      list.fold(s, #(0, 0), fn(acc, bug) {
        let bug.BugProps(kind:, ..) = bug

        #(acc.0 + 1, acc.1 + bug.score_for(kind))
      })
    })

  let sync_scene_rect = fn() {
    case scene.collect_scene_rect() {
      Ok(rect) -> {
        signal.set(scene_rect, rect)

        Nil
      }
      _ -> Nil
    }
  }

  let start_game = fn() {
    sync_scene_rect()
    bugs_state |> signal.set(bug.spawn([], signal.peek(scene_rect)))

    signal.set(is_playing, True)

    Nil
  }

  global.set_timeout(0, sync_scene_rect)

  window.add_event_listener("resize", fn(_) { sync_scene_rect() })

  document.add_event_listener("click", fn(ev) {
    case
      ev
      |> event.target()
      |> element.cast
      |> result.replace_error(Nil)
      |> result.try(fn(element) {
        element
        |> element.get_attribute("id")
      })
    {
      Ok(id) -> {
        let bugs = signal.peek(bugs_state)

        let #(changed, scored) =
          bugs
          |> list.fold(#([], signal.peek(scored_bugs)), fn(acc, bug) {
            case bug.id == id {
              True -> #(acc.0, acc.1 |> list.prepend(bug))
              _ -> #(acc.0 |> list.prepend(bug), acc.1)
            }
          })

        use <- bool.guard(list.length(changed) == list.length(bugs), Nil)

        signal.set(scored_bugs, scored)

        signal.set(
          bugs_state,
          case list.length(changed) == min_bugs_to_trigger {
            True ->
              list.append(changed, bug.spawn(changed, signal.peek(scene_rect)))
            False -> changed
          },
        )

        Nil
      }

      _ -> Nil
    }
  })

  scene.new()
  |> vnode.child(
    total_score
    |> vnode.map_signal(fn(score) { score.new(score) |> vnode.element }),
  )
  |> vnode.child(
    controls.new(controls.ControlProps(is_playing, start_game)) |> vnode.element,
  )
  |> vnode.child(crosshair.new(scene_rect) |> vnode.element)
  |> vnode.children(
    bugs_state
    |> signal.value
    |> list.map(fn(bug) {
      vnode.fragment()
      |> vnode.prop("key", bug.id)
      |> vnode.child(bug.new(bug) |> vnode.element)
      |> vnode.element
    }),
  )
  |> pream.to_preact
}
