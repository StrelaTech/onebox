//go:build windows

// Установщик OneBox для Windows.
//
// Один файл содержит установщик и полезную нагрузку: к собранному exe
// добавляется zip-архив приложения и 16-байтовый футер (магия + размер).
// Установка — в %LOCALAPPDATA%\Programs\OneBox, без прав администратора.
// Ярлыки создаются в меню «Пуск» и на рабочем столе, запись добавляется в
// «Приложения и возможности». Копия этого же exe без полезной нагрузки
// кладётся как Uninstall.exe и вызывается с флагом --uninstall.
package main

import (
	"archive/zip"
	"encoding/binary"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"strings"
	"syscall"
	"unsafe"
)

const (
	appName    = "OneBox"
	publisher  = "Strela"
	footerSize = 16
	uninstall  = "--uninstall"
)

var appVersion = "26.1.1"

var payloadMagic = [8]byte{'O', 'N', 'E', 'B', 'O', 'X', 'S', '1'}

func messageBox(title, text string, flags uintptr) int {
	user32 := syscall.NewLazyDLL("user32.dll")
	proc := user32.NewProc("MessageBoxW")
	t, _ := syscall.UTF16PtrFromString(title)
	m, _ := syscall.UTF16PtrFromString(text)
	ret, _, _ := proc.Call(0, uintptr(unsafe.Pointer(m)), uintptr(unsafe.Pointer(t)), flags)
	return int(ret)
}

func installDir() string {
	base := os.Getenv("LOCALAPPDATA")
	if base == "" {
		base = os.Getenv("USERPROFILE")
	}
	return filepath.Join(base, "Programs", appName)
}

// selfPayload открывает zip, добавленный в конец исполняемого файла.
func selfPayload() (*os.File, *zip.Reader, int64, error) {
	exe, err := os.Executable()
	if err != nil {
		return nil, nil, 0, err
	}
	f, err := os.Open(exe)
	if err != nil {
		return nil, nil, 0, err
	}
	stat, err := f.Stat()
	if err != nil {
		f.Close()
		return nil, nil, 0, err
	}
	if stat.Size() < footerSize {
		f.Close()
		return nil, nil, 0, fmt.Errorf("файл установщика повреждён")
	}
	footer := make([]byte, footerSize)
	if _, err := f.ReadAt(footer, stat.Size()-footerSize); err != nil {
		f.Close()
		return nil, nil, 0, err
	}
	if string(footer[:8]) != string(payloadMagic[:]) {
		f.Close()
		return nil, nil, 0, fmt.Errorf("полезная нагрузка не найдена — запустите установщик целиком")
	}
	size := int64(binary.LittleEndian.Uint64(footer[8:]))
	offset := stat.Size() - footerSize - size
	if offset < 0 {
		f.Close()
		return nil, nil, 0, fmt.Errorf("полезная нагрузка повреждена")
	}
	reader := io.NewSectionReader(f, offset, size)
	zr, err := zip.NewReader(reader, size)
	if err != nil {
		f.Close()
		return nil, nil, 0, err
	}
	return f, zr, offset, nil
}

func extract(zr *zip.Reader, dest string) error {
	cleanDest := filepath.Clean(dest)
	for _, entry := range zr.File {
		name := strings.TrimPrefix(entry.Name, appName+"/")
		name = strings.TrimPrefix(name, "OneBox/")
		if name == "" {
			continue
		}
		target := filepath.Join(cleanDest, filepath.FromSlash(name))
		if !strings.HasPrefix(target, cleanDest+string(os.PathSeparator)) {
			return fmt.Errorf("недопустимый путь в архиве: %s", entry.Name)
		}
		if entry.FileInfo().IsDir() {
			if err := os.MkdirAll(target, 0o755); err != nil {
				return err
			}
			continue
		}
		if err := os.MkdirAll(filepath.Dir(target), 0o755); err != nil {
			return err
		}
		src, err := entry.Open()
		if err != nil {
			return err
		}
		dst, err := os.Create(target)
		if err != nil {
			src.Close()
			return err
		}
		_, copyErr := io.Copy(dst, src)
		dst.Close()
		src.Close()
		if copyErr != nil {
			return copyErr
		}
	}
	return nil
}

func writeUninstaller(stubSize int64, dest string) error {
	exe, err := os.Executable()
	if err != nil {
		return err
	}
	src, err := os.Open(exe)
	if err != nil {
		return err
	}
	defer src.Close()
	dst, err := os.Create(dest)
	if err != nil {
		return err
	}
	defer dst.Close()
	_, err = io.CopyN(dst, src, stubSize)
	return err
}

func run(name string, args ...string) {
	cmd := exec.Command(name, args...)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	_ = cmd.Run()
}

func createShortcuts(dir string) {
	exe := filepath.Join(dir, appName+".exe")
	script := fmt.Sprintf(`
$ws = New-Object -ComObject WScript.Shell
$desktop = [Environment]::GetFolderPath('Desktop')
$s = $ws.CreateShortcut((Join-Path $desktop '%[1]s.lnk'))
$s.TargetPath = '%[2]s'
$s.WorkingDirectory = '%[3]s'
$s.IconLocation = '%[2]s,0'
$s.Save()
$start = [Environment]::GetFolderPath('Programs')
$s = $ws.CreateShortcut((Join-Path $start '%[1]s.lnk'))
$s.TargetPath = '%[2]s'
$s.WorkingDirectory = '%[3]s'
$s.IconLocation = '%[2]s,0'
$s.Save()
`, appName, strings.ReplaceAll(exe, "'", "''"), strings.ReplaceAll(dir, "'", "''"))
	run("powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", script)
}

func removeShortcuts() {
	script := `
$desktop = [Environment]::GetFolderPath('Desktop')
Remove-Item (Join-Path $desktop 'OneBox.lnk') -Force -ErrorAction SilentlyContinue
$start = [Environment]::GetFolderPath('Programs')
Remove-Item (Join-Path $start 'OneBox.lnk') -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path $start 'OneBox') -Recurse -Force -ErrorAction SilentlyContinue
`
	run("powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", script)
}

func registerUninstall(dir string) {
	key := `HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\OneBox`
	uninstaller := filepath.Join(dir, "Uninstall.exe")
	values := [][2]string{
		{"DisplayName", appName},
		{"DisplayVersion", appVersion},
		{"Publisher", publisher},
		{"InstallLocation", dir},
		{"DisplayIcon", filepath.Join(dir, appName+".exe")},
		{"UninstallString", fmt.Sprintf(`"%s" %s`, uninstaller, uninstall)},
		{"QuietUninstallString", fmt.Sprintf(`"%s" %s`, uninstaller, uninstall)},
	}
	for _, v := range values {
		run("reg", "add", key, "/v", v[0], "/t", "REG_SZ", "/d", v[1], "/f")
	}
	run("reg", "add", key, "/v", "NoModify", "/t", "REG_DWORD", "/d", "1", "/f")
	run("reg", "add", key, "/v", "NoRepair", "/t", "REG_DWORD", "/d", "1", "/f")
}

func unregister() {
	run("reg", "delete", `HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\OneBox`, "/f")
}

func killRunning() {
	script := `Get-CimInstance Win32_Process | Where-Object { $_.Name -eq 'onebox-core.exe' -or $_.Name -eq 'OneBox.exe' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }`
	run("powershell", "-NoProfile", "-NonInteractive", "-ExecutionPolicy", "Bypass", "-Command", script)
	run("taskkill", "/IM", "onebox-core.exe", "/F")
	run("taskkill", "/IM", "OneBox.exe", "/F")
}

func install() {
	dir := installDir()
	if messageBox(
		appName,
		fmt.Sprintf("Установить %s %s?\n\nПапка: %s\n\nЯдро и другие компоненты уже включены.", appName, appVersion, dir),
		0x24, // MB_YESNO | MB_ICONQUESTION
	) != 6 { // IDYES
		return
	}

	f, zr, _, err := selfPayload()
	if err != nil {
		messageBox(appName, "Ошибка установки:\n"+err.Error(), 0x10)
		return
	}
	defer f.Close()

	killRunning()
	if err := os.MkdirAll(dir, 0o755); err != nil {
		messageBox(appName, "Не удалось создать папку:\n"+err.Error(), 0x10)
		return
	}
	if err := extract(zr, dir); err != nil {
		messageBox(appName, "Не удалось распаковать файлы:\n"+err.Error(), 0x10)
		return
	}

	// Uninstall.exe — только заголовок без полезной нагрузки.
	exe, _ := os.Executable()
	if stat, statErr := os.Stat(exe); statErr == nil {
		footer, readErr := readFooter(exe, stat.Size())
		if readErr == nil {
			stub := stat.Size() - footerSize - int64(binary.LittleEndian.Uint64(footer[8:]))
			if err := writeUninstaller(stub, filepath.Join(dir, "Uninstall.exe")); err != nil {
				messageBox(appName, "Не удалось создать деинсталлятор:\n"+err.Error(), 0x10)
			}
		}
	}

	createShortcuts(dir)
	registerUninstall(dir)

	if messageBox(
		appName,
		fmt.Sprintf("%s %s установлен.\n\nЗапустить приложение сейчас?", appName, appVersion),
		0x24,
	) == 6 {
		cmd := exec.Command(filepath.Join(dir, appName+".exe"))
		cmd.Dir = dir
		_ = cmd.Start()
	}
}

func readFooter(exe string, size int64) ([]byte, error) {
	f, err := os.Open(exe)
	if err != nil {
		return nil, err
	}
	defer f.Close()
	footer := make([]byte, footerSize)
	if _, err := f.ReadAt(footer, size-footerSize); err != nil {
		return nil, err
	}
	if string(footer[:8]) != string(payloadMagic[:]) {
		return nil, fmt.Errorf("нет полезной нагрузки")
	}
	return footer, nil
}

func uninstallApp() {
	dir := installDir()
	if messageBox(
		appName,
		fmt.Sprintf("Удалить %s из %s?\n\nНастройки профилей сохранятся.", appName, dir),
		0x34, // MB_YESNO | MB_ICONWARNING
	) != 6 {
		return
	}
	killRunning()
	removeShortcuts()
	unregister()

	// Удаляем всё, кроме запущенного Uninstall.exe, затем дочищаем каталог
	// отдельным процессом после выхода.
	entries, _ := os.ReadDir(dir)
	for _, entry := range entries {
		if strings.EqualFold(entry.Name(), "Uninstall.exe") {
			continue
		}
		_ = os.RemoveAll(filepath.Join(dir, entry.Name()))
	}

	cmdLine := fmt.Sprintf(`ping -n 3 127.0.0.1 >nul & rmdir /s /q "%s"`, dir)
	cmd := exec.Command("cmd", "/c", cmdLine)
	cmd.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	_ = cmd.Start()

	messageBox(appName, "OneBox удалён.", 0x40)
}

func main() {
	if len(os.Args) > 1 && os.Args[1] == uninstall {
		uninstallApp()
		return
	}
	install()
}
