//go:build windows

// Лаунчер OneBox для Windows.
//
// Запускает десктопное JVM-приложение из соседних каталогов:
//   OneBox.exe
//   runtime\bin\javaw.exe   (встроенный JRE)
//   lib\*.jar               (приложение и зависимости)
//   dist\xray\...           (ядро xray и wintun.dll)
//
// Сборка (кросс-компиляция с Linux):
//   GOOS=windows GOARCH=amd64 go build -trimpath \
//     -ldflags "-s -w -H windowsgui" -o OneBox.exe main.go
package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"syscall"
	"unsafe"
)

const mainClass = "com.strela.onebox.desktop.MainKt"

func messageBox(title, text string) {
	user32 := syscall.NewLazyDLL("user32.dll")
	proc := user32.NewProc("MessageBoxW")
	t, _ := syscall.UTF16PtrFromString(title)
	m, _ := syscall.UTF16PtrFromString(text)
	_, _, _ = proc.Call(0, uintptr(unsafe.Pointer(m)), uintptr(unsafe.Pointer(t)), 0x10)
}

func isAdmin() bool {
	shell32 := syscall.NewLazyDLL("shell32.dll")
	proc := shell32.NewProc("IsUserAnAdmin")
	ret, _, _ := proc.Call()
	return ret != 0
}

// VPN-туннелю на Windows нужны права администратора (Wintun, маршруты, firewall),
// поэтому при обычном запуске перезапускаем себя через UAC.
func relaunchElevated() bool {
	exe, err := os.Executable()
	if err != nil {
		return false
	}
	shell32 := syscall.NewLazyDLL("shell32.dll")
	proc := shell32.NewProc("ShellExecuteW")
	verb, _ := syscall.UTF16PtrFromString("runas")
	file, _ := syscall.UTF16PtrFromString(exe)
	dir, _ := syscall.UTF16PtrFromString(filepath.Dir(exe))
	ret, _, _ := proc.Call(
		0,
		uintptr(unsafe.Pointer(verb)),
		uintptr(unsafe.Pointer(file)),
		0,
		uintptr(unsafe.Pointer(dir)),
		1, // SW_SHOWNORMAL
	)
	return ret > 32
}

func main() {
	if !isAdmin() {
		if relaunchElevated() {
			return
		}
		messageBox("OneBox", "Для работы VPN нужны права администратора.")
		return
	}

	exe, err := os.Executable()
	if err != nil {
		messageBox("OneBox", "Не удалось определить путь к OneBox.exe:\n"+err.Error())
		return
	}
	exe, _ = filepath.EvalSymlinks(exe)
	home := filepath.Dir(exe)

	java := filepath.Join(home, "runtime", "bin", "javaw.exe")
	if _, statErr := os.Stat(java); statErr != nil {
		if path, lookErr := exec.LookPath("javaw.exe"); lookErr == nil {
			java = path
		} else if path, lookErr := exec.LookPath("java.exe"); lookErr == nil {
			java = path
		} else {
			messageBox(
				"OneBox",
				"Не найдена Java.\n\n"+
					"Распакуйте архив целиком: рядом с OneBox.exe должны быть\n"+
					"каталоги runtime\\ и lib\\. Либо установите Java 11+.",
			)
			return
		}
	}

	jars, _ := filepath.Glob(filepath.Join(home, "lib", "*.jar"))
	if len(jars) == 0 {
		messageBox("OneBox", "Не найден каталог lib с файлами приложения.\nРаспакуйте архив целиком.")
		return
	}

	args := make([]string, 0, 4+len(jars))
	args = append(args, "-Donebox.home="+home, "-cp", strings.Join(jars, ";"), mainClass)
	args = append(args, os.Args[1:]...)

	cmd := exec.Command(java, args...)
	cmd.Dir = home
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	if startErr := cmd.Start(); startErr != nil {
		messageBox("OneBox", "Не удалось запустить приложение:\n"+startErr.Error())
	}
}
