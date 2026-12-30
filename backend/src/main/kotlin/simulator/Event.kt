package simulator

import java.util.concurrent.CopyOnWriteArraySet

/** Minimal event: handlers can be added and removed, even while the event is being fired. */
class Event<T> {
    private val handlers = CopyOnWriteArraySet<(T) -> Unit>()

    operator fun plusAssign(handler: (T) -> Unit) {
        handlers.add(handler)
    }

    operator fun minusAssign(handler: (T) -> Unit) {
        handlers.remove(handler)
    }

    operator fun invoke(value: T) = handlers.forEach { it(value) }
}
