// Package logx implements the application log file with rotation and retention.
package logx

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"sync"
	"time"
)

const (
	fileName    = "logs.log"
	maxBytes    = 2 * 1024 * 1024
	purgeEvery  = 60 * 60 * 1000
	entryLayout = "2006-01-02 15:04:05.000"
)

// Entry is one parsed log line.
type Entry struct {
	Severity string `json:"severity,omitempty"`
	Text     string `json:"text"`
}

// Logger writes application events to <dataDir>/logs.log.
type Logger struct {
	mu           sync.Mutex
	file         *os.File
	path         string
	retentionDay int
	lastPurge    int64
	timeFormat   string
	entryRe      *regexp.Regexp
}

var entryRegex = regexp.MustCompile(`^(\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\.\d{3}) ([EIWD])/([A-Za-z0-9_]+):(?: (.*))?$`)

// Open initializes the log file in dir.
func Open(dir string) (*Logger, error) {
	if err := os.MkdirAll(dir, 0o755); err != nil {
		return nil, err
	}
	path := filepath.Join(dir, fileName)
	f, err := os.OpenFile(path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o644)
	if err != nil {
		return nil, err
	}
	l := &Logger{file: f, path: path, timeFormat: entryLayout, entryRe: entryRegex}
	l.appendRaw("── session started ──")
	return l, nil
}

// SetRetention sets the retention period in days (0 = forever).
func (l *Logger) SetRetention(days int) {
	if days < 0 {
		days = 0
	}
	l.mu.Lock()
	l.retentionDay = days
	l.lastPurge = 0
	l.mu.Unlock()
	l.purge(true)
}

func (l *Logger) write(sev byte, msg string) {
	if l == nil {
		return
	}
	line := fmt.Sprintf("%s %c/OneBox: %s", time.Now().Format(l.timeFormat), sev, msg)
	l.purge(false)
	l.appendRaw(line)
}

func (l *Logger) appendRaw(line string) {
	l.mu.Lock()
	defer l.mu.Unlock()
	if l.file == nil {
		return
	}
	_ = l.rotateIfNeeded()
	_, _ = l.file.WriteString(line + "\n")
}

func (l *Logger) D(format string, args ...any) { l.write('D', fmt.Sprintf(format, args...)) }
func (l *Logger) I(format string, args ...any) { l.write('I', fmt.Sprintf(format, args...)) }
func (l *Logger) W(format string, args ...any) { l.write('W', fmt.Sprintf(format, args...)) }
func (l *Logger) E(format string, args ...any) { l.write('E', fmt.Sprintf(format, args...)) }

// Clear truncates the log file.
func (l *Logger) Clear() {
	if l == nil {
		return
	}
	l.mu.Lock()
	if l.file != nil {
		_ = l.file.Close()
		_ = os.WriteFile(l.path, nil, 0o644)
		f, err := os.OpenFile(l.path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o644)
		if err == nil {
			l.file = f
		} else {
			l.file = nil
		}
	}
	l.mu.Unlock()
	l.appendRaw("── log cleared by user ──")
}

// Tail returns the last limitBytes of the log file.
func (l *Logger) Tail(limitBytes int64) string {
	if l == nil {
		return ""
	}
	if limitBytes <= 0 {
		limitBytes = 256 * 1024
	}
	l.mu.Lock()
	defer l.mu.Unlock()
	f, err := os.Open(l.path)
	if err != nil {
		return ""
	}
	defer f.Close()
	st, err := f.Stat()
	if err != nil {
		return ""
	}
	size := st.Size()
	if size <= limitBytes {
		b, _ := os.ReadFile(l.path)
		return string(b)
	}
	buf := make([]byte, limitBytes)
	if _, err := f.ReadAt(buf, size-limitBytes); err != nil {
		return ""
	}
	s := string(buf)
	if i := strings.IndexByte(s, '\n'); i >= 0 {
		return s[i+1:]
	}
	return s
}

// TailEntries returns parsed entries.
func (l *Logger) TailEntries(limitBytes int64) []Entry {
	raw := l.Tail(limitBytes)
	if strings.TrimSpace(raw) == "" {
		return []Entry{}
	}
	entries := []Entry{}
	for _, line := range strings.Split(raw, "\n") {
		if strings.TrimSpace(line) == "" {
			continue
		}
		if m := entryRegex.FindStringSubmatch(line); m != nil {
			entries = append(entries, Entry{Severity: m[2], Text: line})
		} else if len(entries) > 0 && entries[len(entries)-1].Severity != "" {
			entries[len(entries)-1].Text += "\n" + line
		} else {
			entries = append(entries, Entry{Text: line})
		}
	}
	return entries
}

func (l *Logger) rotateIfNeeded() error {
	if l.file == nil {
		return nil
	}
	st, err := l.file.Stat()
	if err != nil || st.Size() <= maxBytes {
		return nil
	}
	_ = l.file.Close()
	backup := l.path + ".1"
	_ = os.Remove(backup)
	_ = os.Rename(l.path, backup)
	f, err := os.OpenFile(l.path, os.O_CREATE|os.O_APPEND|os.O_WRONLY, 0o644)
	if err != nil {
		l.file = nil
		return err
	}
	l.file = f
	return nil
}

func (l *Logger) purge(force bool) {
	if l == nil {
		return
	}
	l.mu.Lock()
	days := l.retentionDay
	now := time.Now().UnixMilli()
	if days <= 0 || (!force && now-l.lastPurge < purgeEvery) {
		l.mu.Unlock()
		return
	}
	l.lastPurge = now
	l.mu.Unlock()

	cutoff := time.Now().AddDate(0, 0, -days)
	purgeFile(l.path, cutoff, l.timeFormat)
	purgeFile(l.path+".1", cutoff, l.timeFormat)
}

func purgeFile(path string, cutoff time.Time, layout string) {
	b, err := os.ReadFile(path)
	if err != nil || len(b) == 0 {
		return
	}
	var kept []string
	keepCont := false
	removed := false
	for _, line := range strings.Split(strings.TrimRight(string(b), "\n"), "\n") {
		m := entryRegex.FindStringSubmatch(line)
		if m != nil {
			ts, err := time.ParseInLocation(layout, m[1], time.Local)
			if err == nil && !ts.Before(cutoff) {
				kept = append(kept, line)
				keepCont = true
			} else {
				removed = true
				keepCont = false
			}
		} else if keepCont {
			kept = append(kept, line)
		} else if line != "" {
			// Keep session markers only if relatively recent is unknown; drop.
			removed = true
		}
	}
	if removed {
		out := ""
		if len(kept) > 0 {
			out = strings.Join(kept, "\n") + "\n"
		}
		_ = os.WriteFile(path, []byte(out), 0o644)
	}
}
