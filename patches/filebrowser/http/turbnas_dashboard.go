package fbhttp

import (
	"encoding/json"
	"io"
	"fmt"
	"net"
	"net/http"
	"os"
	"path/filepath"
	"strconv"
	"strings"
	"sync"
	"time"

	"github.com/shirou/gopsutil/v4/disk"
	"github.com/shirou/gopsutil/v4/mem"
)

var (
	turbNasStartedAt = time.Now()
	turbNasStateMu   sync.Mutex
	turbNasDevices   = map[string]*turbNasDevice{}
	turbNasActive    = map[string]*turbNasTransfer{}
	turbNasHistory   []turbNasTransfer
	turbNasNextID    uint64
	turbNasIOState   struct {
		readBytes  uint64
		writeBytes uint64
		at         time.Time
	}
)

type turbNasDevice struct {
	IP        string    `json:"ip"`
	Username  string    `json:"username"`
	LastSeen  time.Time `json:"lastSeen"`
	LastPath  string    `json:"lastPath"`
	Requests  uint64    `json:"requests"`
	Active    bool      `json:"active"`
}

type turbNasTransfer struct {
	ID          uint64    `json:"id"`
	IP          string    `json:"ip"`
	Username    string    `json:"username"`
	Direction   string    `json:"direction"`
	Path        string    `json:"path"`
	TotalBytes  int64     `json:"totalBytes"`
	Bytes       int64     `json:"bytes"`
	StartedAt   time.Time `json:"startedAt"`
	FinishedAt  time.Time `json:"finishedAt,omitempty"`
	Status      string    `json:"status"`
}

type turbNasDiskStats struct {
	Total       uint64  `json:"total"`
	Used        uint64  `json:"used"`
	Free        uint64  `json:"free"`
	UsedPercent float64 `json:"usedPercent"`
}

type turbNasMemoryStats struct {
	Total       uint64  `json:"total"`
	Used        uint64  `json:"used"`
	Free        uint64  `json:"free"`
	UsedPercent float64 `json:"usedPercent"`
}

type turbNasIOStats struct {
	ReadBytesPerSecond  uint64 `json:"readBytesPerSecond"`
	WriteBytesPerSecond uint64 `json:"writeBytesPerSecond"`
	Available           bool   `json:"available"`
}

type turbNasMetrics struct {
	Status        string             `json:"status"`
	Addresses     []string           `json:"addresses"`
	Address       string             `json:"address"`
	Port          string             `json:"port"`
	Root          string             `json:"root"`
	UptimeSeconds int64              `json:"uptimeSeconds"`
	Storage       *turbNasDiskStats  `json:"storage,omitempty"`
	Memory        *turbNasMemoryStats `json:"memory,omitempty"`
	DiskIO        turbNasIOStats     `json:"diskIO"`
	Warnings      []string           `json:"warnings"`
}

func turbNasClientIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(r.RemoteAddr)
	if err == nil {
		return host
	}
	return r.RemoteAddr
}

func recordTurbNasDevice(r *http.Request, username string) {
	ip := turbNasClientIP(r)
	if ip == "" {
		return
	}
	now := time.Now()
	key := ip + "|" + username
	turbNasStateMu.Lock()
	defer turbNasStateMu.Unlock()
	for id, device := range turbNasDevices {
		if now.Sub(device.LastSeen) > 10*time.Minute {
			delete(turbNasDevices, id)
		}
	}
	device := turbNasDevices[key]
	if device == nil {
		device = &turbNasDevice{IP: ip, Username: username}
		turbNasDevices[key] = device
	}
	device.LastSeen = now
	device.LastPath = r.URL.Path
	device.Requests++
	device.Active = true
}

func isTurbNasTransfer(r *http.Request) string {
	path := strings.ToLower(r.URL.Path + " " + r.RequestURI)
	switch {
	case (r.Method == http.MethodPost || r.Method == http.MethodPatch) && strings.Contains(path, "/tus"):
		return "upload"
	case (r.Method == http.MethodPost || r.Method == http.MethodPut) && strings.Contains(path, "/resources"):
		return "upload"
	case r.Method == http.MethodGet && strings.Contains(path, "/raw"):
		return "download"
	default:
		return ""
	}
}

func beginTurbNasTransfer(r *http.Request, username string) *turbNasTransfer {
	direction := isTurbNasTransfer(r)
	if direction == "" || (direction == "upload" && r.ContentLength == 0) {
		return nil
	}
	turbNasStateMu.Lock()
	defer turbNasStateMu.Unlock()
	turbNasNextID++
	path := r.URL.Path
	if path == "" {
		path = r.RequestURI
	}
	transfer := &turbNasTransfer{
		ID: turbNasNextID, IP: turbNasClientIP(r), Username: username,
		Direction: direction, Path: path, TotalBytes: r.ContentLength,
		StartedAt: time.Now(), Status: "running",
	}
	turbNasActive[transferKey(transfer.ID)] = transfer
	return transfer
}

func transferKey(id uint64) string { return strconv.FormatUint(id, 10) }

func updateTurbNasTransferBytes(transfer *turbNasTransfer, count int64) {
	if count <= 0 {
		return
	}
	turbNasStateMu.Lock()
	transfer.Bytes += count
	turbNasStateMu.Unlock()
}

func setTurbNasTransferTotal(transfer *turbNasTransfer, total int64) {
	if transfer == nil || total < 0 {
		return
	}
	turbNasStateMu.Lock()
	transfer.TotalBytes = total
	turbNasStateMu.Unlock()
}

func finishTurbNasTransfer(transfer *turbNasTransfer, status int, err error) {
	if transfer == nil {
		return
	}
	turbNasStateMu.Lock()
	defer turbNasStateMu.Unlock()
	if status >= http.StatusBadRequest || err != nil {
		transfer.Status = "failed"
	} else {
		transfer.Status = "completed"
	}
	transfer.FinishedAt = time.Now()
	delete(turbNasActive, transferKey(transfer.ID))
	turbNasHistory = append(turbNasHistory, *transfer)
	if len(turbNasHistory) > 50 {
		turbNasHistory = append([]turbNasTransfer(nil), turbNasHistory[len(turbNasHistory)-50:]...)
	}
}

type turbNasCountingBody struct {
	body     interface{ Read([]byte) (int, error); Close() error }
	transfer *turbNasTransfer
}

func (b *turbNasCountingBody) Read(p []byte) (int, error) {
	n, err := b.body.Read(p)
	updateTurbNasTransferBytes(b.transfer, int64(n))
	return n, err
}
func (b *turbNasCountingBody) Close() error { return b.body.Close() }

type turbNasResponseWriter struct {
	http.ResponseWriter
	transfer *turbNasTransfer
	status   int
}

func (w *turbNasResponseWriter) WriteHeader(code int) {
	if w.status != 0 {
		return
	}
	w.status = code
	if w.transfer != nil {
		if length := w.Header().Get("Content-Length"); length != "" {
			if parsed, err := strconv.ParseInt(length, 10, 64); err == nil {
				setTurbNasTransferTotal(w.transfer, parsed)
			}
		}
	}
	w.ResponseWriter.WriteHeader(code)
}

func (w *turbNasResponseWriter) Write(p []byte) (int, error) {
	if w.status == 0 {
		w.WriteHeader(http.StatusOK)
	}
	n, err := w.ResponseWriter.Write(p)
	if w.transfer != nil {
		updateTurbNasTransferBytes(w.transfer, int64(n))
	}
	return n, err
}

func (w *turbNasResponseWriter) ReadFrom(r io.Reader) (int64, error) {
	if w.status == 0 {
		w.WriteHeader(http.StatusOK)
	}
	if readerFrom, ok := w.ResponseWriter.(io.ReaderFrom); ok {
		n, err := readerFrom.ReadFrom(r)
		if w.transfer != nil {
			updateTurbNasTransferBytes(w.transfer, n)
		}
		return n, err
	}
	return io.Copy(turbNasWriterOnly{Writer: w}, r)
}

type turbNasWriterOnly struct { io.Writer }

func (w *turbNasResponseWriter) Unwrap() http.ResponseWriter { return w.ResponseWriter }
func (w *turbNasResponseWriter) Flush() {
	if w.status == 0 {
		w.WriteHeader(http.StatusOK)
	}
	if flusher, ok := w.ResponseWriter.(http.Flusher); ok {
		flusher.Flush()
	}
}

func turbNasMetricsHandler(w http.ResponseWriter, r *http.Request, d *data) (int, error) {
	warnings := []string{}
	metrics := turbNasMetrics{
		Status: "online", Addresses: turbNasAddresses(), Address: d.server.Address,
		Port: d.server.Port, Root: d.server.Root,
		UptimeSeconds: int64(time.Since(turbNasStartedAt).Seconds()),
		Warnings: warnings,
	}

	usage, err := disk.Usage(d.server.Root)
	if err != nil {
		metrics.Warnings = append(metrics.Warnings, "Não foi possível consultar o armazenamento: "+err.Error())
	} else {
		metrics.Storage = &turbNasDiskStats{
			Total: usage.Total, Used: usage.Used, Free: usage.Free,
			UsedPercent: usage.UsedPercent,
		}
	}

	memory, err := mem.VirtualMemory()
	if err != nil {
		metrics.Warnings = append(metrics.Warnings, "Não foi possível consultar a memória RAM: "+err.Error())
	} else {
		metrics.Memory = &turbNasMemoryStats{
			Total: memory.Total, Used: memory.Used, Free: memory.Available,
			UsedPercent: memory.UsedPercent,
		}
	}

	counters, err := disk.IOCounters()
	if err != nil || len(counters) == 0 {
		if err != nil {
			metrics.Warnings = append(metrics.Warnings, "A leitura de atividade do disco não está disponível neste Android.")
		}
	} else {
		var readBytes, writeBytes uint64
		for _, counter := range counters {
			readBytes += counter.ReadBytes
			writeBytes += counter.WriteBytes
		}
		now := time.Now()
		turbNasStateMu.Lock()
		if !turbNasIOState.at.IsZero() {
			elapsed := now.Sub(turbNasIOState.at).Seconds()
			if elapsed > 0 && readBytes >= turbNasIOState.readBytes && writeBytes >= turbNasIOState.writeBytes {
				metrics.DiskIO.ReadBytesPerSecond = uint64(float64(readBytes-turbNasIOState.readBytes) / elapsed)
				metrics.DiskIO.WriteBytesPerSecond = uint64(float64(writeBytes-turbNasIOState.writeBytes) / elapsed)
			}
		}
		turbNasIOState.readBytes, turbNasIOState.writeBytes, turbNasIOState.at = readBytes, writeBytes, now
		turbNasStateMu.Unlock()
		metrics.DiskIO.Available = true
	}

	return renderJSON(w, r, metrics)
}

func turbNasAddresses() []string {
	addresses := []string{}
	interfaces, err := net.Interfaces()
	if err != nil {
		return addresses
	}
	for _, iface := range interfaces {
		if iface.Flags&net.FlagUp == 0 || iface.Flags&net.FlagLoopback != 0 {
			continue
		}
		addrs, err := iface.Addrs()
		if err != nil {
			continue
		}
		for _, address := range addrs {
			ip, _, err := net.ParseCIDR(address.String())
			if err == nil && ip.To4() != nil && !ip.IsLoopback() {
				addresses = append(addresses, ip.String())
			}
		}
	}
	return addresses
}

func turbNasDevicesHandler(w http.ResponseWriter, r *http.Request, _ *data) (int, error) {
	now := time.Now()
	turbNasStateMu.Lock()
	devices := make([]turbNasDevice, 0, len(turbNasDevices))
	for _, device := range turbNasDevices {
		copy := *device
		copy.Active = now.Sub(copy.LastSeen) <= 60*time.Second
		devices = append(devices, copy)
	}
	turbNasStateMu.Unlock()
	return renderJSON(w, r, devices)
}

func turbNasTransfersHandler(w http.ResponseWriter, r *http.Request, _ *data) (int, error) {
	turbNasStateMu.Lock()
	transfers := make([]turbNasTransfer, 0, len(turbNasActive)+len(turbNasHistory))
	for _, transfer := range turbNasActive {
		transfers = append(transfers, *transfer)
	}
	for i := len(turbNasHistory) - 1; i >= 0; i-- {
		transfers = append(transfers, turbNasHistory[i])
	}
	turbNasStateMu.Unlock()
	return renderJSON(w, r, transfers)
}

type turbNasConfigRequest struct {
	Port string `json:"port"`
	Root string `json:"root"`
}

type turbNasConfigResponse struct {
	Port            string `json:"port"`
	Root            string `json:"root"`
	RequiresRestart bool   `json:"requiresRestart"`
}

func turbNasConfigGetHandler(w http.ResponseWriter, r *http.Request, d *data) (int, error) {
	return renderJSON(w, r, turbNasConfigResponse{Port: d.server.Port, Root: d.server.Root})
}

func turbNasConfigPutHandler(w http.ResponseWriter, r *http.Request, d *data) (int, error) {
	r.Body = http.MaxBytesReader(w, r.Body, 4096)
	request := turbNasConfigRequest{}
	if err := json.NewDecoder(r.Body).Decode(&request); err != nil {
		return http.StatusBadRequest, err
	}
	port, err := strconv.Atoi(request.Port)
	if err != nil || port < 1024 || port > 65535 {
		return http.StatusBadRequest, fmt.Errorf("a porta deve estar entre 1024 e 65535")
	}
	root := filepath.Clean(strings.TrimSpace(request.Root))
	if !filepath.IsAbs(root) {
		return http.StatusBadRequest, fmt.Errorf("o diretório raiz precisa ser um caminho absoluto")
	}
	info, err := os.Stat(root)
	if err != nil || !info.IsDir() {
		return http.StatusBadRequest, fmt.Errorf("o diretório raiz não existe ou não é uma pasta acessível")
	}

	next := *d.server
	next.Port = strconv.Itoa(port)
	next.Root = root
	if err := d.store.Settings.SaveServer(&next); err != nil {
		return http.StatusInternalServerError, err
	}

	if home, err := os.UserHomeDir(); err == nil {
		appHome := filepath.Join(home, ".turbnas")
		if os.MkdirAll(appHome, 0700) == nil {
			_ = os.WriteFile(filepath.Join(appHome, "port"), []byte(next.Port+"\n"), 0600)
		}
	}

	return renderJSON(w, r, turbNasConfigResponse{
		Port: next.Port, Root: next.Root, RequiresRestart: true,
	})
}
