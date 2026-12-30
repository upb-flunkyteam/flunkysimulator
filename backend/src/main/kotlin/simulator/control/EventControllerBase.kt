package simulator.control

import simulator.DeactiveableHandler
import simulator.Event
import java.util.concurrent.locks.ReentrantLock
import kotlin.concurrent.withLock

open class EventControllerBase<E> {
    protected val handlerLock = ReentrantLock()
    protected val onEvent = Event<E>()

    fun addEventHandler(handler: (E) -> Unit) {
        handlerLock.withLock { onEvent += handler }
    }

    fun addEventHandler(handler:DeactiveableHandler<E>){
        handlerLock.withLock { onEvent += handler::doAction }
    }

    fun removeEventHandler(handler: (E) -> Unit) {
        handlerLock.withLock { onEvent -= handler }
    }

    fun triggerWithLock(e: E){
        handlerLock.withLock { onEvent(e) }
    }
}