import gleam/dynamic/decode.{type Dynamic}
import plinth/browser/event

@external(javascript, "../dom_ffi.mjs", "event_raw")
pub fn raw_event(ev: event.Event(a)) -> Dynamic

@external(javascript, "../preact_ffi.mjs", "use_unmount")
pub fn use_unmount(callback: fn() -> Nil) -> Nil

@external(javascript, "preact/compat", "useEffect")
pub fn use_effect(callback: fn() -> Nil, deps: List(a)) -> Nil
