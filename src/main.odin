package main

import "app"
import "session"

import "core:fmt"

main :: proc() {
	app.run()

	str := session.get_last_error()
	if len(str) != 0 {
		fmt.printf("[Nory Error] %s \n", str)
	}
	delete(str)
}
