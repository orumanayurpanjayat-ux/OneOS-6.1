// oneos_vold_launcher supplies the Android init control-socket descriptor that
// Samsung's One UI 6.1.1 vold expects, without exposing the host's frigate
// socket to the guest. It then replaces itself with the guest's own vold.
package main

import (
	"fmt"
	"os"
	"strings"
	"syscall"
)

const voldPath = "/system/bin/vold"

func fail(format string, args ...any) {
	fmt.Fprintf(os.Stderr, "oneos_vold_launcher: "+format+"\n", args...)
	os.Exit(126)
}

func main() {
	fd, err := syscall.Socket(syscall.AF_UNIX, syscall.SOCK_STREAM|syscall.SOCK_CLOEXEC, 0)
	if err != nil {
		fail("create private frigate socket: %v", err)
	}
	// Android init uses a listening AF_UNIX/SOCK_STREAM descriptor and hands
	// it to the service as ANDROID_SOCKET_<name>. An abstract address keeps
	// this guest-only endpoint out of the shared /dev/socket filesystem.
	addr := &syscall.SockaddrUnix{Name: fmt.Sprintf("\x00oneos_frigate_%d", os.Getpid())}
	if err := syscall.Bind(fd, addr); err != nil {
		fail("bind private frigate socket: %v", err)
	}
	if err := syscall.Listen(fd, 16); err != nil {
		fail("listen on private frigate socket: %v", err)
	}
	flags, _, errno := syscall.Syscall(syscall.SYS_FCNTL, uintptr(fd), uintptr(syscall.F_GETFD), 0)
	if errno != 0 {
		fail("read socket descriptor flags: %v", errno)
	}
	if _, _, errno = syscall.Syscall(syscall.SYS_FCNTL, uintptr(fd), uintptr(syscall.F_SETFD), flags &^ uintptr(syscall.FD_CLOEXEC)); errno != 0 {
		fail("inherit private frigate socket: %v", errno)
	}

	key := "ANDROID_SOCKET_frigate="
	env := make([]string, 0, len(os.Environ())+1)
	for _, item := range os.Environ() {
		if !strings.HasPrefix(item, key) {
			env = append(env, item)
		}
	}
	env = append(env, fmt.Sprintf("ANDROID_SOCKET_frigate=%d", fd))
	argv := append([]string{voldPath}, os.Args[1:]...)
	if err := syscall.Exec(voldPath, argv, env); err != nil {
		fail("exec guest vold: %v", err)
	}
}
