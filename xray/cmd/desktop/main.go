// Command xray-desktop — xray-core для десктопных ядер OneBox.
//
// Отличается от официального `xray` тем, что явно регистрирует tun-инбаунд
// (`proxy/tun`), которого нет в `main/distro/all`. Поддерживает ровно две
// команды, нужные OneBox: `run -c config.json` и `version`.
package main

import (
	"flag"
	"fmt"
	"os"
	"os/signal"
	"syscall"

	"github.com/xtls/xray-core/common/cmdarg"
	"github.com/xtls/xray-core/core"

	_ "github.com/xtls/xray-core/main/confloader/external"
	_ "github.com/xtls/xray-core/main/distro/all"
	_ "github.com/xtls/xray-core/main/json"
	_ "github.com/xtls/xray-core/proxy/tun"
)

func main() {
	if len(os.Args) > 1 && os.Args[1] == "version" {
		for _, line := range core.VersionStatement() {
			fmt.Println(line)
		}
		return
	}

	args := os.Args[1:]
	if len(args) > 0 && args[0] == "run" {
		args = args[1:]
	}

	fs := flag.NewFlagSet("run", flag.ContinueOnError)
	var files cmdarg.Arg
	fs.Var(&files, "c", "config file")
	fs.Var(&files, "config", "config file")
	if err := fs.Parse(args); err != nil {
		fmt.Fprintln(os.Stderr, "не удалось разобрать аргументы:", err)
		os.Exit(2)
	}
	if len(files) == 0 {
		fmt.Fprintln(os.Stderr, "не задан конфиг: используйте -c config.json")
		os.Exit(2)
	}

	config, err := core.LoadConfig("auto", files)
	if err != nil {
		fmt.Fprintln(os.Stderr, "не удалось загрузить конфиг:", err)
		os.Exit(23)
	}
	server, err := core.New(config)
	if err != nil {
		fmt.Fprintln(os.Stderr, "не удалось создать ядро:", err)
		os.Exit(23)
	}
	if err := server.Start(); err != nil {
		fmt.Fprintln(os.Stderr, "не удалось запустить ядро:", err)
		os.Exit(1)
	}
	defer server.Close()

	signals := make(chan os.Signal, 1)
	signal.Notify(signals, os.Interrupt, syscall.SIGTERM)
	<-signals
}
