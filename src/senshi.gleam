import gleam/bool
import gleam/list
import gleam/result
import plinth/browser/document
import plinth/browser/element
import plinth/browser/event
import pream
import pream/signal
import pream/vnode
import senshi/bug
import senshi/crosshair
import senshi/scene
import senshi/score

const min_bugs_to_trigger = 2

pub fn main() -> pream.PreactComponent {
  let bugs_state = pream.use_signal(bug.spawn())

  let scored_bugs = pream.use_signal([])

  let total_score =
    signal.map(scored_bugs, fn(s) {
      list.fold(s, #(0, 0), fn(acc, bug) {
        let bug.BugProps(kind:, ..) = bug

        #(acc.0 + 1, acc.1 + bug.score_for(kind))
      })
    })

  document.add_event_listener("click", fn(ev) {
    case
      ev
      |> event.target()
      |> element.cast
      |> result.replace_error(Nil)
      |> result.try(element.parent_element)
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
            True -> list.append(changed, bug.spawn())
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
  |> vnode.child(crosshair.new() |> vnode.element)
  |> vnode.child(
    bugs_state
    |> vnode.map_signal(fn(bugs) {
      let to_render =
        bugs |> list.map(fn(bug) { bug |> bug.new |> vnode.element })
      vnode.fragment() |> vnode.children(to_render) |> vnode.element
    }),
  )
  |> pream.to_preact
}
