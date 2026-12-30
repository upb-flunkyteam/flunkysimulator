// Stand-in for com.github.stuhlmeier:kotlin-events, used only when EVENTS_SHIM=1.
package kotlinx.event
class Event<T> {
    private val handlers = LinkedHashSet<(T) -> Unit>()
    operator fun plusAssign(h: (T) -> Unit) { handlers.add(h) }
    operator fun minusAssign(h: (T) -> Unit) { handlers.remove(h) }
    operator fun invoke(e: T) { handlers.forEach { it(e) } }
}
fun <T> event(): Event<T> = Event()
