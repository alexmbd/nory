package session

import "core:strings"
import "core:sync"

@(private = "file")
g_exit_requested: bool

@(private = "file")
g_error_mutex: sync.Mutex

@(private = "file")
g_last_error: string

request_exit :: proc(error_message: string) {
	{
		sync.mutex_guard(&g_error_mutex)
		if len(g_last_error) == 0 {
			str, err := strings.clone(error_message)
			g_last_error = str if err == nil else ""
		}
	}
	sync.atomic_store(&g_exit_requested, true)
}

@(require_results)
should_exit :: proc() -> bool {
	return sync.atomic_load(&g_exit_requested)
}

// Frees its internal string. Caller owns the returned string
@(require_results)
get_last_error :: proc(allocator := context.allocator) -> string {
	sync.mutex_guard(&g_error_mutex)
	str := strings.clone(g_last_error, allocator)
	delete(g_last_error)
	g_last_error = ""
	return str
}
